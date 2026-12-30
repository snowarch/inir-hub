#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Low-latency LAN HTTP cast server for iNiR Cast (H.264 VA-API fMP4 + MJPEG + MPEG-TS + 6-digit PIN)."""

from __future__ import annotations

import argparse
import hmac
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
import urllib.parse

from lan_auth import PIN_PAGE_HTML, PinGate, write_qr_code
from lan_capture import StreamHub, mp4_worker, spawn_mpegts_pipeline
from probe_displays import detect_lan_ip

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
VIEWER_PATH = os.path.join(SCRIPT_DIR, "viewer.html")
FALLBACK_HTML = b"<!DOCTYPE html><html><body style='margin:0;background:#000'><img src='stream.mjpg' style='width:100vw;height:100vh;object-fit:contain'></body></html>"


def load_viewer_bytes() -> bytes:
    try:
        with open(VIEWER_PATH, "rb") as fh:
            return fh.read()
    except OSError:
        return FALLBACK_HTML


def emit_status(payload: dict[str, object]) -> None:
    sys.stdout.write("STATUS|" + json.dumps(payload, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def make_handler(
    hub: StreamHub,
    base_status: dict[str, object],
    viewer_bytes: bytes,
    pin_gate: PinGate | None = None,
) -> type[BaseHTTPRequestHandler]:
    session = "/" + secrets.token_urlsafe(24) + "/"
    gate = pin_gate or PinGate()

    class CastHandler(BaseHTTPRequestHandler):
        prefix = session
        pin = gate.pin
        protocol_version = "HTTP/1.1"

        def end_headers(self) -> None:
            self.send_header("Referrer-Policy", "no-referrer")
            self.send_header("X-Frame-Options", "DENY")
            super().end_headers()

        def setup(self) -> None:
            super().setup()
            try:
                self.connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            except OSError:
                pass

        def log_message(self, fmt: str, *args: object) -> None:
            return

        def _send_bytes(self, status: HTTPStatus, ctype: str, body: bytes) -> None:
            self.send_response(status)
            self.send_header("Content-Type", ctype)
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_POST(self) -> None:
            raw_path = self.path.split("?", 1)[0]
            if hub.stopping or raw_path != "/pair":
                self.send_error(HTTPStatus.FORBIDDEN)
                return
            try:
                length = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                length = 0
            if length < 0 or length > 512:
                self.send_error(HTTPStatus.BAD_REQUEST)
                return
            body = self.rfile.read(length).decode("utf-8", errors="ignore")
            form = urllib.parse.parse_qs(body, keep_blank_values=False)
            candidate = (form.get("pin") or [""])[0]
            verdict = gate.verify(self.client_address[0], candidate)
            if verdict == "rate_limited":
                self._send_bytes(HTTPStatus.TOO_MANY_REQUESTS, "text/plain; charset=utf-8", b"Too many attempts. Try again later.")
                return
            if verdict != "ok":
                self._send_bytes(HTTPStatus.FORBIDDEN, "text/plain; charset=utf-8", b"Invalid PIN.")
                return
            self.send_response(HTTPStatus.SEE_OTHER)
            self.send_header("Location", session)
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", "0")
            self.end_headers()

        def do_GET(self) -> None:
            if hub.stopping:
                self.send_error(HTTPStatus.FORBIDDEN)
                return
            raw_path = self.path.split("?", 1)[0]
            if raw_path == "/":
                self._send_bytes(HTTPStatus.OK, "text/html; charset=utf-8", PIN_PAGE_HTML)
                return
            if len(self.path) < len(session) or not hmac.compare_digest(self.path[: len(session)], session):
                self.send_error(HTTPStatus.FORBIDDEN)
                return
            path = "/" + self.path[len(session) :].split("?", 1)[0]
            if path in ("/", "/index.html"):
                self._send_bytes(HTTPStatus.OK, "text/html; charset=utf-8", viewer_bytes)
                return
            if path == "/stream.mp4":
                self._serve_mp4()
                return
            if path == "/stream.mjpg":
                self._serve_mjpg()
                return
            if path == "/stream.ts":
                self._serve_mpegts()
                return
            self.send_error(HTTPStatus.NOT_FOUND)

        def _serve_mp4(self) -> None:
            with hub.mp4_cond:
                deadline = time.monotonic() + 3.5
                while not hub.init_segment and not hub.mp4_failed and not hub.stopping and time.monotonic() < deadline:
                    hub.mp4_cond.wait(timeout=max(0.05, deadline - time.monotonic()))
                init_seg, failed = hub.init_segment, hub.mp4_failed or not hub.init_segment
            if failed or hub.stopping:
                self.send_error(HTTPStatus.SERVICE_UNAVAILABLE, "H.264 stream unavailable")
                return
            self.send_response(HTTPStatus.OK)
            self.send_header("Content-Type", "video/mp4")
            self.send_header("X-Codec", hub.codec)
            self.send_header("Cache-Control", "no-store, no-cache, must-revalidate")
            self.send_header("Connection", "close")
            self.end_headers()
            cq, count = hub.subscribe_mp4()
            emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": count})
            try:
                self.wfile.write(init_seg)
                self.wfile.flush()
                while not hub.stopping:
                    frag = cq.pop(timeout=2.0)
                    if frag is None:
                        if hub.stopping or cq.closed:
                            break
                        continue
                    self.wfile.write(frag)
                    self.wfile.flush()
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                left = hub.unsubscribe_mp4(cq)
                if not hub.stopping:
                    emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": left})

        def _serve_mjpg(self) -> None:
            self.send_response(HTTPStatus.OK)
            self.send_header("Content-Type", "multipart/x-mixed-replace; boundary=inirframe")
            self.send_header("Cache-Control", "no-store, no-cache, must-revalidate")
            self.send_header("Connection", "close")
            self.end_headers()
            count = hub.join_mjpg()
            emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": count})
            last_seq = -1
            try:
                while not hub.stopping:
                    with hub.mjpg_cond:
                        if hub.jpeg_seq == last_seq or not hub.latest_jpeg:
                            hub.mjpg_cond.wait(timeout=1.5)
                        if hub.stopping:
                            break
                        frame, last_seq = hub.latest_jpeg, hub.jpeg_seq
                    if frame:
                        self.wfile.write(
                            b"--inirframe\r\nContent-Type: image/jpeg\r\n"
                            + f"Content-Length: {len(frame)}\r\n\r\n".encode("ascii")
                            + frame
                            + b"\r\n"
                        )
                        self.wfile.flush()
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                left = hub.leave_mjpg()
                if not hub.stopping:
                    emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": left})

        def _serve_mpegts(self) -> None:
            pipe = spawn_mpegts_pipeline(hub)
            if pipe is None:
                self.send_error(HTTPStatus.SERVICE_UNAVAILABLE, "MPEG-TS stream unavailable")
                return
            procs, stream = pipe
            read_fn = getattr(stream, "read", None)
            self.send_response(HTTPStatus.OK)
            self.send_header("Content-Type", "video/mp2t")
            self.send_header("transferMode.dlna.org", "Streaming")
            self.send_header("contentFeatures.dlna.org", "DLNA.ORG_OP=01;DLNA.ORG_FLAGS=01700000000000000000000000000000")
            self.send_header("Cache-Control", "no-store, no-cache, must-revalidate")
            self.send_header("Connection", "close")
            self.end_headers()
            count = hub.bump_clients(1)
            emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": count})
            try:
                while read_fn and not hub.stopping:
                    chunk = read_fn(188 * 64)
                    if not chunk:
                        break
                    self.wfile.write(chunk)
                    self.wfile.flush()
            except (BrokenPipeError, ConnectionResetError, OSError):
                pass
            finally:
                hub.unregister_ts_procs(procs)
                left = hub.bump_clients(-1)
                if not hub.stopping:
                    emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": left})

    return CastHandler


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def bind_server(address: str, preferred_port: int, handler_cls: type[BaseHTTPRequestHandler], strict_port: bool = False) -> ReusableThreadingHTTPServer:
    ports = [preferred_port] if (strict_port and preferred_port > 0) else (([preferred_port] if preferred_port > 0 else []) + [8765, 8766, 8767, 0])
    last_err: OSError = OSError("Unable to bind LAN cast port")
    for port in ports:
        try:
            return ReusableThreadingHTTPServer((address, port), handler_cls)
        except OSError as exc:
            last_err = exc
    raise RuntimeError(str(last_err))


def main() -> int:
    parser = argparse.ArgumentParser(description="iNiR Cast low-latency LAN server")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--strict-port", action="store_true")
    parser.add_argument("--output", type=str, default="")
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--fps", type=int, default=30)
    parser.add_argument("--quality", type=int, default=78)
    parser.add_argument("--vaapi-device", type=str, default="")
    args = parser.parse_args()

    hub = StreamHub(args.output.strip(), args.width, args.fps, args.quality, args.vaapi_device)
    base_status: dict[str, object] = {"url": "", "port": 0, "qrPath": "", "pin": "", "encoder": "starting", "output": args.output.strip(), "clients": 0}
    address = detect_lan_ip()
    if not address:
        emit_status({"state": "error", "error": "No private LAN address"})
        return 1
    if not (shutil.which("wf-recorder") or shutil.which("grim")):
        emit_status({"state": "error", "error": "Install wf-recorder or grim"})
        return 1
    pin_gate = PinGate()
    handler = make_handler(hub, base_status, load_viewer_bytes(), pin_gate=pin_gate)
    try:
        server = bind_server(address, args.port, handler, strict_port=args.strict_port)
    except RuntimeError as exc:
        hub.stop()
        emit_status({"state": "error", "error": str(exc)})
        return 1

    done = threading.Event()
    def handle_signal(_signum: int, _frame: object) -> None:
        done.set()

    def capture() -> None:
        try:
            mp4_worker(hub, base_status, emit_status)
        except (OSError, subprocess.SubprocessError):
            hub.failed.set()

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)
    qr_path = ""
    try:
        port = server.server_port
        url = f"http://{address}:{port}{handler.prefix}"
        qr_path = write_qr_code(url)
        base_status.update({"url": url, "port": port, "qrPath": qr_path, "pin": pin_gate.pin})
        threading.Thread(target=capture, daemon=True).start()
        server.timeout = 0.15
        while not done.is_set() and not hub.failed.is_set():
            server.handle_request()
    finally:
        server.server_close()
        hub.stop()
        if qr_path and os.path.exists(qr_path):
            try:
                os.remove(qr_path)
            except OSError:
                pass
    if hub.failed.is_set():
        emit_status({"state": "error", "error": "Capture failed"})
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
