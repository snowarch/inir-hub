#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Low-latency LAN HTTP cast server for iNiR Cast (H.264 VA-API fMP4 + MJPEG fallback)."""

from __future__ import annotations

import argparse
from collections import deque
import glob
import hmac
import secrets
import tempfile
from probe_displays import detect_lan_ip
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import shutil
import signal
import socket
import struct
import subprocess
import sys
import threading
import time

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


def write_qr_code(url: str) -> str:
    if not shutil.which("qrencode"):
        return ""
    base = os.environ.get("XDG_CACHE_HOME", "").strip() or os.path.join(os.path.expanduser("~"), ".cache")
    cache_dir = os.path.join(base, "inir", "inir-cast")
    os.makedirs(cache_dir, mode=0o700, exist_ok=True)
    fd, qr_path = tempfile.mkstemp(dir=cache_dir, suffix=".png")
    os.close(fd)
    try:
        res = subprocess.run(["qrencode", "-o", qr_path, "-s", "8", "-m", "2"], input=url.encode(), capture_output=True, timeout=2.0, check=False)
        if res.returncode == 0 and os.path.getsize(qr_path):
            return qr_path
    except (OSError, subprocess.TimeoutExpired):
        pass
    os.unlink(qr_path)
    return ""


def _find_vaapi_node(requested: str) -> str:
    if requested == "none":
        return ""
    if requested and os.access(requested, os.R_OK | os.W_OK):
        return requested
    for node in sorted(glob.glob("/dev/dri/renderD*")):
        if os.access(node, os.R_OK | os.W_OK):
            return node
    return ""


def _preset_bitrate(width: int, fps: int) -> str:
    if width == 0:
        return "8M"
    if width >= 1920:
        return "6M"
    return "2M" if fps <= 18 else "4M"


def _kill_procs(procs: list[subprocess.Popen[bytes]]) -> None:
    for proc in procs:
        if proc.poll() is None:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except OSError:
                proc.terminate()
    deadline = time.monotonic() + 0.7
    for proc in procs:
        try:
            proc.wait(timeout=max(0.05, deadline - time.monotonic()))
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                proc.kill()


def _mdat_has_idr(mdat_box: bytes) -> bool:
    pos, limit = 8, len(mdat_box)
    while pos + 5 <= limit:
        nal_len = struct.unpack(">I", mdat_box[pos : pos + 4])[0]
        if nal_len <= 0 or pos + 4 + nal_len > limit:
            break
        if (mdat_box[pos + 4] & 0x1F) == 5:
            return True
        pos += 4 + nal_len
    return False


class _ClientQueue:
    def __init__(self, maxlen: int = 8) -> None:
        self.cond = threading.Condition()
        self.queue: deque[bytes] = deque()
        self.maxlen = maxlen
        self.need_keyframe = True
        self.closed = False

    def push(self, fragment: bytes, is_key: bool) -> None:
        with self.cond:
            if self.closed:
                return
            if self.need_keyframe:
                if not is_key:
                    return
                self.need_keyframe = False
            elif len(self.queue) >= self.maxlen:
                self.queue.clear()
                if not is_key:
                    self.need_keyframe = True
                    return
            self.queue.append(fragment)
            self.cond.notify()

    def pop(self, timeout: float = 2.0) -> bytes | None:
        with self.cond:
            if not self.queue and not self.closed:
                self.cond.wait(timeout=timeout)
            return None if (self.closed or not self.queue) else self.queue.popleft()

    def close(self) -> None:
        with self.cond:
            self.closed = True
            self.queue.clear()
            self.cond.notify_all()


class StreamHub:
    def __init__(self, output: str, width: int, fps: int, quality: int, vaapi_arg: str) -> None:
        self.output = output
        self.width = width
        self.fps = max(5, min(60, fps))
        self.quality = quality
        self.vaapi_arg = vaapi_arg
        self.stopping = False
        self.encoder_label = "starting"

        self.mp4_cond = threading.Condition()
        self.init_segment = b""
        self.mp4_failed = False
        self.mp4_clients: set[_ClientQueue] = set()

        self.mjpg_cond = threading.Condition()
        self.latest_jpeg = b""
        self.jpeg_seq = 0
        self.mjpg_clients = 0
        self._mjpg_thread: threading.Thread | None = None
        self.failed = threading.Event()
        self._mjpg_stop = threading.Event()

        self._lock = threading.Lock()
        self._mp4_procs: list[subprocess.Popen[bytes]] = []
        self._mjpg_procs: list[subprocess.Popen[bytes]] = []
        self._total_clients = 0

    def set_procs(self, is_mp4: bool, procs: list[subprocess.Popen[bytes]]) -> None:
        with self._lock:
            if self.stopping:
                _kill_procs(procs)
            elif is_mp4:
                self._mp4_procs = list(procs)
            else:
                self._mjpg_procs = list(procs)

    def stop_procs(self, is_mp4: bool) -> None:
        with self._lock:
            procs = list(self._mp4_procs if is_mp4 else self._mjpg_procs)
            if is_mp4:
                self._mp4_procs = []
            else:
                self._mjpg_procs = []
        _kill_procs(procs)

    def set_init_segment(self, init_bytes: bytes) -> None:
        with self.mp4_cond:
            self.init_segment = init_bytes
            self.mp4_cond.notify_all()

    def publish_fragment(self, fragment: bytes, is_key: bool) -> None:
        with self.mp4_cond:
            clients = list(self.mp4_clients)
        for cq in clients:
            cq.push(fragment, is_key)

    def subscribe_mp4(self) -> tuple[_ClientQueue, int]:
        cq = _ClientQueue(maxlen=8)
        with self.mp4_cond:
            self.mp4_clients.add(cq)
            self._total_clients += 1
            return cq, self._total_clients

    def unsubscribe_mp4(self, cq: _ClientQueue) -> int:
        cq.close()
        with self.mp4_cond:
            self.mp4_clients.discard(cq)
            self._total_clients = max(0, self._total_clients - 1)
            return self._total_clients

    def publish_jpeg(self, jpeg_bytes: bytes) -> None:
        if jpeg_bytes:
            with self.mjpg_cond:
                self.latest_jpeg = jpeg_bytes
                self.jpeg_seq += 1
                self.mjpg_cond.notify_all()

    def join_mjpg(self) -> int:
        with self.mjpg_cond:
            self.mjpg_clients += 1
            self._total_clients += 1
            if self._mjpg_thread is None or not self._mjpg_thread.is_alive():
                self._mjpg_stop.clear()
                self._mjpg_thread = threading.Thread(target=self._mjpg_worker, daemon=True)
                self._mjpg_thread.start()
            return self._total_clients

    def leave_mjpg(self) -> int:
        with self.mjpg_cond:
            self.mjpg_clients = max(0, self.mjpg_clients - 1)
            self._total_clients = max(0, self._total_clients - 1)
            if self.mjpg_clients == 0:
                self._mjpg_stop.set()
                self.stop_procs(False)
            return self._total_clients

    def stop(self) -> None:
        self.stopping = True
        self._mjpg_stop.set()
        with self.mp4_cond:
            for cq in list(self.mp4_clients):
                cq.close()
            self.mp4_clients.clear()
            self.mp4_cond.notify_all()
        with self.mjpg_cond:
            self.mjpg_cond.notify_all()
        self.stop_procs(True)
        self.stop_procs(False)

    def _mjpg_worker(self) -> None:
        try:
            self._capture_mjpg()
        except (OSError, subprocess.SubprocessError):
            pass
        finally:
            if not self.stopping and not self._mjpg_stop.is_set():
                self.failed.set()

    def _capture_mjpg(self) -> None:
        vaapi_node = _find_vaapi_node(self.vaapi_arg)
        q = min(75, max(55, self.quality))
        if shutil.which("wf-recorder") and not (self.mp4_failed and shutil.which("grim")):
            cmd = ["wf-recorder", "-D"] + (["-o", self.output] if self.output else [])
            if vaapi_node:
                filt = f"scale_vaapi=w={self.width}:h=-2:format=nv12" if self.width > 0 else "scale_vaapi=format=nv12"
                cmd.extend(["-d", vaapi_node, "-c", "mjpeg_vaapi", "-F", filt, "-p", f"global_quality={q}"])
            else:
                cmd.extend(["-c", "mjpeg", "-x", "yuvj420p", "-p", "qscale=7"])
                if self.width > 0:
                    cmd.extend(["-F", f"scale={self.width}:-2"])
            cmd.extend(["-r", str(min(25, self.fps)), "-m", "mjpeg", "-f", "pipe:1"])
            proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
            self.set_procs(False, [proc])
            try:
                _pump_mjpeg(proc.stdout, self)
            finally:
                self.stop_procs(False)
        elif shutil.which("grim"):
            interval = 1.0 / max(1, min(10, self.fps))
            cmd = ["grim", "-t", "jpeg", "-q", str(q)] + (["-o", self.output] if self.output else []) + ["-"]
            while not self.stopping and not self._mjpg_stop.is_set():
                t0 = time.monotonic()
                res = subprocess.run(cmd, capture_output=True, timeout=2.0, check=False)
                if res.returncode == 0 and res.stdout.startswith(b"\xff\xd8"):
                    self.publish_jpeg(res.stdout)
                else:
                    return
                rem = interval - (time.monotonic() - t0)
                if rem > 0 and not self.stopping and not self._mjpg_stop.is_set():
                    time.sleep(rem)


def _pump_mjpeg(stream: object, hub: StreamHub) -> None:
    buf = bytearray()
    read_fn = getattr(stream, "read", None)
    while read_fn and not hub.stopping and not hub._mjpg_stop.is_set():
        chunk = read_fn(65536)
        if not chunk:
            break
        buf.extend(chunk)
        latest: bytes | None = None
        while True:
            soi = buf.find(b"\xff\xd8")
            if soi < 0:
                if len(buf) > 2:
                    del buf[:-2]
                break
            if soi > 0:
                del buf[:soi]
            eoi = buf.find(b"\xff\xd9", 2)
            if eoi < 0:
                if len(buf) > 4 * 1024 * 1024:
                    buf.clear()
                break
            latest = bytes(buf[: eoi + 2])
            del buf[: eoi + 2]
        if latest:
            hub.publish_jpeg(latest)


def _pump_fmp4(stream: object, hub: StreamHub) -> int:
    buf, ftyp_box, pending_moof, fragments = bytearray(), b"", b"", 0
    read_fn = getattr(stream, "read", None)
    while read_fn and not hub.stopping:
        chunk = read_fn(65536)
        if not chunk:
            break
        buf.extend(chunk)
        while len(buf) >= 8:
            size = struct.unpack(">I", buf[0:4])[0]
            if size < 8:
                buf.clear()
                break
            if len(buf) < size:
                break
            box_type, box = bytes(buf[4:8]), bytes(buf[:size])
            del buf[:size]
            if box_type == b"ftyp":
                ftyp_box = box
            elif box_type == b"moov" and ftyp_box:
                hub.set_init_segment(ftyp_box + box)
            elif box_type == b"moof":
                pending_moof = box
            elif box_type == b"mdat" and pending_moof:
                hub.publish_fragment(pending_moof + box, _mdat_has_idr(box))
                pending_moof = b""
                fragments += 1
    return fragments


def _run_h264_pipeline(hub: StreamHub, use_vaapi: bool, vaapi_node: str) -> int:
    bitrate = _preset_bitrate(hub.width, hub.fps)
    gop = str(min(15, hub.fps))
    wf_cmd = ["wf-recorder", "-D"] + (["-o", hub.output] if hub.output else [])
    if use_vaapi and vaapi_node:
        filt = f"scale_vaapi=w={hub.width}:h=-2:format=nv12" if hub.width > 0 else "scale_vaapi=format=nv12"
        wf_cmd.extend(["-d", vaapi_node, "-c", "h264_vaapi", "-F", filt, "-b", "0", "-r", str(hub.fps), "-p", f"g={gop}", "-p", "profile=constrained_baseline", "-p", f"b={bitrate}", "-m", "matroska", "-f", "pipe:1"])
    else:
        wf_cmd.extend(["-c", "libx264", "-x", "yuv420p", "-b", "0", "-r", str(hub.fps), "-p", "preset=ultrafast", "-p", "tune=zerolatency", "-p", "profile=baseline", "-p", f"g={gop}", "-p", f"b={bitrate}", "-m", "matroska", "-f", "pipe:1"])
        if hub.width > 0:
            wf_cmd.extend(["-F", f"scale={hub.width}:-2"])

    ff_cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-fflags", "+nobuffer", "-flags", "low_delay", "-f", "matroska", "-i", "pipe:0", "-c:v", "copy", "-f", "mp4", "-movflags", "+frag_keyframe+empty_moov+default_base_moof+frag_every_frame", "-flush_packets", "1", "pipe:1"]
    p_wf = subprocess.Popen(wf_cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    hub.set_procs(True, [p_wf])
    p_ff = subprocess.Popen(ff_cmd, stdin=p_wf.stdout, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    if p_wf.stdout:
        p_wf.stdout.close()
    hub.set_procs(True, [p_wf, p_ff])
    try:
        return _pump_fmp4(p_ff.stdout, hub)
    finally:
        hub.stop_procs(True)


def mp4_worker(hub: StreamHub, base_status: dict[str, object]) -> None:
    vaapi_node = _find_vaapi_node(hub.vaapi_arg)
    tiers: list[tuple[str, bool]] = []
    if shutil.which("wf-recorder") and shutil.which("ffmpeg"):
        if vaapi_node:
            tiers.append(("vaapi", True))
        tiers.append(("h264-cpu", False))
    for label, use_vaapi in tiers:
        if hub.stopping:
            return
        hub.encoder_label = label
        emit_status({**base_status, "state": "running", "encoder": label, "clients": hub._total_clients})
        if _run_h264_pipeline(hub, use_vaapi, vaapi_node) > 0 and not hub.stopping:
            time.sleep(0.2)
    if not hub.stopping:
        if not shutil.which("grim") and tiers:
            raise OSError("No working video encoder")
        hub.encoder_label = "mjpeg"
        with hub.mp4_cond:
            hub.mp4_failed = True
            hub.mp4_cond.notify_all()
        emit_status({**base_status, "state": "running", "encoder": "mjpeg", "clients": hub._total_clients})


def make_handler(hub: StreamHub, base_status: dict[str, object], viewer_bytes: bytes) -> type[BaseHTTPRequestHandler]:
    session = "/" + secrets.token_urlsafe(24) + "/"

    class CastHandler(BaseHTTPRequestHandler):
        prefix = session

        def end_headers(self) -> None:
            self.send_header("Referrer-Policy", "no-referrer")
            self.send_header("X-Frame-Options", "DENY")
            super().end_headers()

        protocol_version = "HTTP/1.1"

        def setup(self) -> None:
            super().setup()
            try:
                self.connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            except OSError:
                pass

        def log_message(self, fmt: str, *args: object) -> None:
            return

        def do_GET(self) -> None:
            if hub.stopping or len(self.path) < len(session) or not hmac.compare_digest(self.path[:len(session)], session):
                self.send_error(HTTPStatus.NOT_FOUND)
                return
            path = "/" + self.path[len(session):].split("?", 1)[0]
            if path in ("/", "/index.html"):
                self.send_response(HTTPStatus.OK)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Cache-Control", "no-store")
                self.send_header("Content-Length", str(len(viewer_bytes)))
                self.end_headers()
                self.wfile.write(viewer_bytes)
                return

            if path == "/stream.mp4":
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
                return

            if path == "/stream.mjpg":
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
                            self.wfile.write(b"--inirframe\r\nContent-Type: image/jpeg\r\n" + f"Content-Length: {len(frame)}\r\n\r\n".encode("ascii") + frame + b"\r\n")
                            self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError, OSError):
                    pass
                finally:
                    left = hub.leave_mjpg()
                    if not hub.stopping:
                        emit_status({**base_status, "state": "running", "encoder": hub.encoder_label, "clients": left})
                return

            self.send_error(HTTPStatus.NOT_FOUND)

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
    base_status: dict[str, object] = {"url": "", "port": 0, "qrPath": "", "encoder": "starting", "output": args.output.strip(), "clients": 0}
    address = detect_lan_ip()
    if not address:
        emit_status({"state": "error", "error": "No private LAN address"})
        return 1
    if not (shutil.which("wf-recorder") or shutil.which("grim")):
        emit_status({"state": "error", "error": "Install wf-recorder or grim"})
        return 1
    handler = make_handler(hub, base_status, load_viewer_bytes())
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
            mp4_worker(hub, base_status)
        except (OSError, subprocess.SubprocessError):
            hub.failed.set()

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)
    qr_path = ""
    try:
        port = server.server_port
        url = f"http://{address}:{port}{handler.prefix}"
        qr_path = write_qr_code(url)
        base_status.update({"url": url, "port": port, "qrPath": qr_path})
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
