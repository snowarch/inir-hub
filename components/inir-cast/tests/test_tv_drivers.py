#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Unit & local-mock tests for Smart TV drivers (webOS, Tizen, DLNA) and discovery."""

from __future__ import annotations

from http.server import BaseHTTPRequestHandler, HTTPServer
import os
import stat
import subprocess
import sys
import tempfile
import threading
import unittest

TESTS_DIR = os.path.dirname(os.path.abspath(__file__))
SCRIPTS_DIR = os.path.abspath(os.path.join(TESTS_DIR, "..", "scripts"))
TV_PUSH_SCRIPT = os.path.join(SCRIPTS_DIR, "tv_push.py")
sys.path.insert(0, SCRIPTS_DIR)

import discover_devices  # noqa: E402
import tv_drivers  # noqa: E402
from tv_drivers import dlna  # noqa: E402

SAMPLE_DLNA_XML = b"""<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
  <device>
    <friendlyName>Living Room Sony</friendlyName>
    <manufacturer>Sony Corporation</manufacturer>
    <serviceList>
      <service>
        <serviceType>urn:schemas-upnp-org:service:AVTransport:1</serviceType>
        <controlURL>/upnp/control/AVTransport1</controlURL>
      </service>
    </serviceList>
  </device>
</root>"""


class TvDriversTests(unittest.TestCase):
    def test_tv_push_rejects_non_private_ips(self) -> None:
        res = subprocess.run(
            [sys.executable, "-B", TV_PUSH_SCRIPT, "--protocol", "webos", "--ip", "8.8.8.8", "--url", "http://192.168.1.50:8765/tok/"],
            capture_output=True,
            text=True,
            timeout=5.0,
            check=False,
        )
        self.assertEqual(res.returncode, 2)
        self.assertIn("Refusing non-LAN", res.stderr)

        res2 = subprocess.run(
            [sys.executable, "-B", TV_PUSH_SCRIPT, "--protocol", "webos", "--ip", "192.168.1.36", "--url", "https://example.com/"],
            capture_output=True,
            text=True,
            timeout=5.0,
            check=False,
        )
        self.assertEqual(res2.returncode, 2)

    def test_key_store_0600_and_legacy_fallback(self) -> None:
        with tempfile.TemporaryDirectory() as tmpdir:
            prev = os.environ.get("XDG_CONFIG_HOME")
            os.environ["XDG_CONFIG_HOME"] = tmpdir
            try:
                legacy_dir = os.path.join(tmpdir, "inir-cast")
                os.makedirs(legacy_dir, exist_ok=True)
                with open(os.path.join(legacy_dir, "webos-192.168.1.36.key"), "w", encoding="utf-8") as fh:
                    fh.write("legacy-key-123")
                self.assertEqual(tv_drivers.read_key("webos", "192.168.1.36"), "legacy-key-123")

                saved = tv_drivers.save_key("webos", "192.168.1.36", "new-key-456")
                self.assertIn("inir/plugins/inir-cast", str(saved))
                self.assertEqual(stat.S_IMODE(os.stat(saved).st_mode), 0o600)
                self.assertEqual(tv_drivers.read_key("webos", "192.168.1.36"), "new-key-456")

                tv_drivers.save_key("tizen", "192.168.1.40", "tizen-tok")
                keys = tv_drivers.list_paired_keys()
                self.assertIn(("webos", "192.168.1.36"), keys)
                self.assertIn(("tizen", "192.168.1.40"), keys)
            finally:
                if prev is None:
                    os.environ.pop("XDG_CONFIG_HOME", None)
                else:
                    os.environ["XDG_CONFIG_HOME"] = prev

    def test_dlna_xml_parse_and_soap_push_mock(self) -> None:
        ctrl = dlna.extract_avtransport_control_url(SAMPLE_DLNA_XML, "http://127.0.0.1:9999/desc.xml")
        self.assertEqual(ctrl, "http://127.0.0.1:9999/upnp/control/AVTransport1")

        actions: list[tuple[str, str]] = []

        class MockDlnaHandler(BaseHTTPRequestHandler):
            def log_message(self, fmt: str, *args: object) -> None:
                return

            def do_GET(self) -> None:
                self.send_response(200)
                self.send_header("Content-Type", "text/xml")
                self.send_header("Content-Length", str(len(SAMPLE_DLNA_XML)))
                self.end_headers()
                self.wfile.write(SAMPLE_DLNA_XML)

            def do_POST(self) -> None:
                length = int(self.headers.get("Content-Length", "0"))
                body = self.rfile.read(length).decode("utf-8", errors="ignore")
                actions.append((self.headers.get("SOAPACTION", ""), body))
                self.send_response(200)
                self.send_header("Content-Length", "2")
                self.end_headers()
                self.wfile.write(b"OK")

        srv = HTTPServer(("127.0.0.1", 0), MockDlnaHandler)
        port = srv.server_port
        th = threading.Thread(target=srv.serve_forever, kwargs={"poll_interval": 0.05}, daemon=True)
        th.start()
        try:
            dlna.push("127.0.0.1", "http://192.168.1.50:8765/tok/stream.ts", f"http://127.0.0.1:{port}/desc.xml")
        finally:
            srv.shutdown()
            srv.server_close()
            th.join(timeout=2.0)

        self.assertEqual(len(actions), 2)
        self.assertIn("SetAVTransportURI", actions[0][0])
        self.assertIn("stream.ts", actions[0][1])
        self.assertIn("Play", actions[1][0])

    def test_discovery_classification_and_merge(self) -> None:
        _, brand_lg, proto_lg, _ = discover_devices.classify_ssdp("LG webOS TV", "LG Electronics", "", "", "", True)
        self.assertEqual((brand_lg, proto_lg), ("LG", "webos"))

        _, brand_sam, proto_sam, _ = discover_devices.classify_ssdp("Samsung QLED", "Samsung", "", "", "", True)
        self.assertEqual((brand_sam, proto_sam), ("Samsung", "tizen"))

        _, brand_sony, proto_sony, _ = discover_devices.classify_ssdp("BRAVIA", "Sony", "", "", "", True)
        self.assertEqual((brand_sony, proto_sony), ("Sony", "dlna"))

        merged = discover_devices.merge_devices(
            [{"ip": "192.168.1.36", "name": "LG TV", "brand": "LG", "protocol": "webos", "location": "", "kind": "tv", "protocols": ["webOS"]}],
            paired_keys={("webos", "192.168.1.36")},
        )
        self.assertEqual(len(merged), 1)
        self.assertTrue(merged[0]["paired"])


if __name__ == "__main__":
    unittest.main()
