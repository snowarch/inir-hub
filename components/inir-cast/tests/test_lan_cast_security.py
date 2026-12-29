#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Headless security and socket lifecycle tests for iNiR Cast LAN server (/<token>/ scheme)."""

from __future__ import annotations

import http.client
import json
import os
import signal
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import urllib.parse

TESTS_DIR = os.path.dirname(os.path.abspath(__file__))
SCRIPTS_DIR = os.path.abspath(os.path.join(TESTS_DIR, "..", "scripts"))
LAN_SCRIPT = os.path.join(SCRIPTS_DIR, "lan_cast.py")
sys.path.insert(0, SCRIPTS_DIR)

import lan_cast  # noqa: E402


def _free_port(host: str = "127.0.0.1") -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind((host, 0))
        return int(s.getsockname()[1])


def _http_get(host: str, port: int, path: str, read_limit: int = 4096) -> tuple[int, dict[str, str], bytes]:
    conn = http.client.HTTPConnection(host, port, timeout=3.0)
    try:
        conn.request("GET", path)
        resp = conn.getresponse()
        headers = {k.lower(): v for k, v in resp.getheaders()}
        data = resp.read(read_limit)
        return resp.status, headers, data
    finally:
        conn.close()


def _http_post(host: str, port: int, path: str, body: str) -> tuple[int, dict[str, str], bytes]:
    conn = http.client.HTTPConnection(host, port, timeout=3.0)
    try:
        conn.request("POST", path, body=body.encode("utf-8"), headers={"Content-Type": "application/x-www-form-urlencoded"})
        resp = conn.getresponse()
        headers = {k.lower(): v for k, v in resp.getheaders()}
        data = resp.read(4096)
        return resp.status, headers, data
    finally:
        conn.close()


def _assert_port_closed(host: str, port: int) -> None:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as probe:
        probe.settimeout(0.5)
        try:
            probe.connect((host, port))
        except (ConnectionRefusedError, OSError):
            pass
        else:
            raise AssertionError(f"Expected {host}:{port} to be closed, but connection succeeded")
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as bind_check:
        bind_check.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        bind_check.bind((host, port))


class _TestSession:
    def __init__(self) -> None:
        self.hub = lan_cast.StreamHub("", 1280, 30, 75, "none")
        self.hub.set_init_segment(b"\x00\x00\x00\x08ftyp\x00\x00\x00\x08moov")
        self.hub.publish_jpeg(b"\xff\xd8\xff\xe0TESTJPEG\xff\xd9")
        status = {"url": "", "port": 0, "qrPath": "", "encoder": "vaapi", "output": "", "clients": 0}
        handler_cls = lan_cast.make_handler(self.hub, status, lan_cast.load_viewer_bytes())
        self.prefix = str(handler_cls.prefix)
        self.pin = str(handler_cls.pin)
        self.server = lan_cast.ReusableThreadingHTTPServer(("127.0.0.1", 0), handler_cls)
        self.port = int(self.server.server_address[1])
        self.thread = threading.Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.05}, daemon=True)
        self.thread.start()

    def stop(self) -> None:
        self.hub.stop()
        self.server.shutdown()
        self.server.server_close()
        self.thread.join(timeout=2.0)


class LanCastSecurityTests(unittest.TestCase):
    def test_case_a_unauthorized_clients_rejected_on_all_endpoints(self) -> None:
        sess = _TestSession()
        try:
            self.assertRegex(sess.prefix, r"^/[A-Za-z0-9_-]{32,}/$")
            self.assertRegex(sess.pin, r"^\d{6}$")

            # Root / serves only static PIN form with zero desktop/stream/token leak
            st_pin, hdr_pin, body_pin = _http_get("127.0.0.1", sess.port, "/")
            self.assertEqual(st_pin, 200)
            self.assertEqual(hdr_pin.get("referrer-policy"), "no-referrer")
            self.assertEqual(hdr_pin.get("x-frame-options"), "DENY")
            self.assertIn(b"action='/pair'", body_pin)
            self.assertNotIn(b"<video", body_pin)
            self.assertNotIn(sess.prefix.encode(), body_pin)
            self.assertNotIn(sess.pin.encode(), body_pin)

            for bad_path in ("/index.html", "/stream.mp4", "/stream.mjpg", "/stream.ts", "/wrong-token/", "/wrong-token/stream.mp4", "/wrong-token/stream.ts"):
                status, headers, body = _http_get("127.0.0.1", sess.port, bad_path)
                self.assertEqual(status, 403, f"{bad_path} without valid session prefix must return 403")
                self.assertEqual(headers.get("referrer-policy"), "no-referrer")
                self.assertEqual(headers.get("x-frame-options"), "DENY")
                self.assertNotIn(b"<video", body)
                self.assertNotIn(b"ftyp", body)
                self.assertNotIn(b"TESTJPEG", body)

            # Valid 6-digit PIN redirects to /<token>/
            st_ok, hdr_ok, _ = _http_post("127.0.0.1", sess.port, "/pair", f"pin={sess.pin}")
            self.assertEqual(st_ok, 303)
            self.assertEqual(hdr_ok.get("location"), sess.prefix)

            # Invalid PIN rejected and rate-limited after 5 failures -> 429
            wrong_pin = "000000" if sess.pin != "000000" else "999999"
            for _ in range(5):
                st_bad, _, _ = _http_post("127.0.0.1", sess.port, "/pair", f"pin={wrong_pin}")
                self.assertEqual(st_bad, 403)
            st_rl, _, _ = _http_post("127.0.0.1", sess.port, "/pair", f"pin={sess.pin}")
            self.assertEqual(st_rl, 429)

            status_root, headers_root, body_root = _http_get("127.0.0.1", sess.port, sess.prefix, read_limit=16384)
            self.assertEqual(status_root, 200)
            self.assertEqual(headers_root.get("referrer-policy"), "no-referrer")
            self.assertIn(b"iNiR Cast", body_root)

            def _stop_soon() -> None:
                time.sleep(0.12)
                sess.hub.stop()

            stopper = threading.Thread(target=_stop_soon, daemon=True)
            stopper.start()
            status_mp4, headers_mp4, body_mp4 = _http_get("127.0.0.1", sess.port, sess.prefix + "stream.mp4", read_limit=64)
            stopper.join(timeout=1.0)
            self.assertEqual(status_mp4, 200)
            self.assertTrue(headers_mp4.get("x-codec", "").startswith("avc1."))
            self.assertIn(b"ftyp", body_mp4)
        finally:
            sess.stop()

    def test_case_b_token_invalidated_on_stop_and_restart(self) -> None:
        sess1 = _TestSession()
        old_prefix, old_pin = sess1.prefix, sess1.pin
        sess1.stop()
        _assert_port_closed("127.0.0.1", sess1.port)

        sess2 = _TestSession()
        try:
            self.assertNotEqual(sess2.prefix, old_prefix)
            for suffix in ("", "stream.mp4", "stream.mjpg", "stream.ts"):
                status, _, body = _http_get("127.0.0.1", sess2.port, old_prefix + suffix)
                self.assertEqual(status, 403, f"Old prefix must fail on {suffix or '/'} after restart")
                self.assertNotIn(b"<video", body)
            if old_pin != sess2.pin:
                st_old_pin, _, _ = _http_post("127.0.0.1", sess2.port, "/pair", f"pin={old_pin}")
                self.assertEqual(st_old_pin, 403)

            status_ok, _, _ = _http_get("127.0.0.1", sess2.port, sess2.prefix, read_limit=2048)
            self.assertEqual(status_ok, 200)
        finally:
            sess2.stop()

    def test_case_c_no_residual_listener_on_sigterm_stop(self) -> None:
        lan_ip = lan_cast.detect_lan_ip()
        if not lan_ip:
            self.skipTest("No private LAN interface available for subprocess bind test")
        port = _free_port(lan_ip)
        with tempfile.TemporaryDirectory() as tmpdir:
            fake_grim = os.path.join(tmpdir, "grim")
            with open(fake_grim, "w", encoding="utf-8") as fh:
                fh.write("#!/bin/sh\nexit 1\n")
            os.chmod(fake_grim, stat.S_IRWXU)

            env = dict(os.environ, PATH=tmpdir, XDG_CACHE_HOME=tmpdir)
            proc = subprocess.Popen(
                [sys.executable, "-B", LAN_SCRIPT, "--port", str(port), "--strict-port", "--vaapi-device", "none"],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                env=env,
            )
            try:
                status_payload: dict[str, object] = {}
                assert proc.stdout is not None
                deadline = time.monotonic() + 5.0
                while time.monotonic() < deadline:
                    line = proc.stdout.readline()
                    if not line:
                        break
                    if line.startswith("STATUS|"):
                        status_payload = json.loads(line[7:])
                        if status_payload.get("state") == "running":
                            break
                self.assertEqual(status_payload.get("state"), "running")
                self.assertEqual(status_payload.get("port"), port)
                url = str(status_payload.get("url", ""))
                parsed = urllib.parse.urlsplit(url)
                self.assertRegex(parsed.path, r"^/[A-Za-z0-9_-]{32,}/$")

                st_unauth, _, _ = _http_get(lan_ip, port, "/stream.mp4")
                self.assertEqual(st_unauth, 403)
                st_pin, _, _ = _http_get(lan_ip, port, "/")
                self.assertEqual(st_pin, 200)
                st_auth, _, _ = _http_get(lan_ip, port, parsed.path, read_limit=1024)
                self.assertEqual(st_auth, 200)

                proc.send_signal(signal.SIGTERM)
                ret = proc.wait(timeout=4.0)
                self.assertEqual(ret, 0)
            finally:
                if proc.poll() is None:
                    proc.kill()
                    proc.wait(timeout=2.0)
                if proc.stdout:
                    proc.stdout.close()
                if proc.stderr:
                    proc.stderr.close()

            _assert_port_closed(lan_ip, port)

    def test_case_c_no_residual_listener_on_startup_failures(self) -> None:
        lan_ip = lan_cast.detect_lan_ip()
        # 1) Port busy failure with --strict-port (when LAN IP is present)
        if lan_ip:
            holder = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            holder.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            holder.bind((lan_ip, 0))
            holder.listen(1)
            busy_port = int(holder.getsockname()[1])
            try:
                with tempfile.TemporaryDirectory() as tmpdir:
                    fake_grim = os.path.join(tmpdir, "grim")
                    with open(fake_grim, "w", encoding="utf-8") as fh:
                        fh.write("#!/bin/sh\nexit 1\n")
                    os.chmod(fake_grim, stat.S_IRWXU)
                    env = dict(os.environ, PATH=tmpdir, XDG_CACHE_HOME=tmpdir)
                    res = subprocess.run(
                        [sys.executable, "-B", LAN_SCRIPT, "--port", str(busy_port), "--strict-port"],
                        capture_output=True,
                        text=True,
                        env=env,
                        timeout=5.0,
                        check=False,
                    )
                    self.assertNotEqual(res.returncode, 0)
                    self.assertIn('"state":"error"', res.stdout)
            finally:
                holder.close()
            _assert_port_closed(lan_ip, busy_port)

        # 2) Missing capture backend failure
        free_p = _free_port(lan_ip or "127.0.0.1")
        with tempfile.TemporaryDirectory() as empty_path:
            env = dict(os.environ, PATH=empty_path, XDG_CACHE_HOME=empty_path)
            res2 = subprocess.run(
                [sys.executable, "-B", LAN_SCRIPT, "--port", str(free_p), "--strict-port"],
                capture_output=True,
                text=True,
                env=env,
                timeout=5.0,
                check=False,
            )
            self.assertNotEqual(res2.returncode, 0)
            self.assertIn('"state":"error"', res2.stdout)
        _assert_port_closed(lan_ip or "127.0.0.1", free_p)


if __name__ == "__main__":
    unittest.main()
