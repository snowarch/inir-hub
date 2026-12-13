#!/usr/bin/env python3
"""Unit tests for cups_backend and ipp_client parsers (no CUPS or network required)."""

import struct
import unittest
from connectivity import check_printer_connected, check_usb_connected, parse_lpinfo_devices
from cups_backend import _connection_kind, _parse_busctl_devices, parse_lpoptions_output
from pk_admin import parse_cupsctl_output
from driver_advisor import detect_brand_name, optional_tools_hints, recommend_drivers
from ipp_client import build_ipp_request, parse_ipp_response
from network_ink import _decode_oid, _encode_oid, _encode_snmp_getnext, decode_hr_error_bits, parse_epson_bdc_ink
from print_helpers import parse_scanimage_list
from printer_alerts import build_printer_alerts, is_benign_state_message
from scan_ink_helpers import build_pdf_from_jpegs, jpegs_to_pdf, parse_scanimage_caps, parse_usb_ink_output
from test_pdf import render_diagnostic_pdf
from usb_ink import color_for_supply, supply_kind_for_name


class TestCupsBackendParsers(unittest.TestCase):
    def test_parse_ipp_response_printer_group(self):
        payload = bytearray(struct.pack(">BBHI", 2, 0, 0x0000, 1))
        payload.append(0x04)  # printer-attributes-tag
        for tag, name, val in [
            (0x42, b"printer-name", b"L3150-Series"),
            (0x23, b"printer-state", struct.pack(">i", 5)),
            (0x22, b"printer-is-accepting-jobs", b"\x01"),
            (0x44, b"printer-state-reasons", b"paused"),
            (0x44, b"", b"offline-report"),
            (0x21, b"marker-levels", struct.pack(">i", 75)),
            (0x21, b"", struct.pack(">i", 30)),
        ]:
            payload.append(tag)
            payload += struct.pack(">H", len(name)) + name
            payload += struct.pack(">H", len(val)) + val
        payload.append(0x03)

        status, groups = parse_ipp_response(bytes(payload))
        self.assertEqual(status, 0)
        self.assertEqual(len(groups), 1)
        g = groups[0]
        self.assertEqual(g["printer-name"], "L3150-Series")
        self.assertEqual(g["printer-state"], 5)
        self.assertTrue(g["printer-is-accepting-jobs"])
        self.assertEqual(g["printer-state-reasons"], ["paused", "offline-report"])
        self.assertEqual(g["marker-levels"], [75, 30])

    def test_parse_lpoptions_output(self):
        sample = (
            "Ink/Grayscale: *COLOR MONO\n"
            "PageSize/Media Size: A4 *Letter Legal\n"
            "MediaType/Print Quality: PLAIN_HIGH *PLAIN_NORMAL\n"
        )
        opts = parse_lpoptions_output(sample)
        self.assertEqual([o["key"] for o in opts], ["PageSize", "MediaType", "Ink"])
        self.assertEqual(opts[0]["current"], "Letter")
        self.assertEqual(opts[2]["values"], ["COLOR", "MONO"])

    def test_parse_busctl_devices(self):
        raw = (
            's "" a{ss} 6 '
            '"device-uri:0" "usb://EPSON/L3150%20Series" '
            '"device-make-and-model:0" "EPSON L3150 Series" '
            '"device-info:0" "EPSON L3150 Series" '
            '"device-class:0" "direct" '
            '"device-uri:1" "socket" '
            '"device-info:1" "AppSocket/HP JetDirect"'
        )
        devs = _parse_busctl_devices(raw)
        self.assertEqual(len(devs), 1)
        self.assertEqual(devs[0]["uri"], "usb://EPSON/L3150%20Series")
        self.assertEqual(devs[0]["connectionKind"], "usb")

    def test_connection_kind(self):
        self.assertEqual(_connection_kind("usb://EPSON/L3150"), "usb")
        self.assertEqual(_connection_kind("ipp://192.168.1.50/ipp/print"), "network")
        self.assertEqual(_connection_kind("cups-pdf:/"), "virtual")

    def test_build_ipp_request_header(self):
        req = build_ipp_request(0x4002, [(0x47, "attributes-charset", b"utf-8")], req_id=7)
        self.assertEqual(struct.unpack(">BBHI", req[:8]), (2, 0, 0x4002, 7))
        self.assertEqual(req[-1], 0x03)

    def test_render_diagnostic_pdf(self):
        pdf = render_diagnostic_pdf({"name": "L3150-Series", "info": "EPSON L3150 Series", "state": "idle"})
        self.assertTrue(pdf.startswith(b"%PDF-1.4\n"))
        self.assertTrue(pdf.endswith(b"%%EOF\n"))
        self.assertGreater(len(pdf), 2500)

    def test_driver_advisor_ranking(self):
        self.assertEqual(detect_brand_name("EPSON EcoTank L3150"), "Epson")
        self.assertEqual(detect_brand_name("HP LaserJet M110w"), "HP")
        ppds = [
            {"ppd": "epson/Epson-L3150-escpr.ppd", "makeModel": "EPSON L3150 Series ESC/P-R", "make": "Epson"},
            {"ppd": "gutenprint/epson-generic.ppd", "makeModel": "Epson Generic", "make": "Epson"},
        ]
        res = recommend_drivers("EPSON L3150 Series", "usb://EPSON/L3150", ppds)
        self.assertTrue(res["installedExact"])
        self.assertEqual(res["matches"][0]["ppd"], "epson/Epson-L3150-escpr.ppd")
        self.assertEqual(res["matches"][0]["matchKind"], "recommended")

    def test_parse_usb_ink_output(self):
        sample = "Ink color    Percent remaining\nBlack                 82%\nCyan                  45%\nMagenta               12%\nYellow                90%\n"
        markers = parse_usb_ink_output(sample)
        self.assertEqual(len(markers), 4)
        self.assertEqual(markers[0]["name"], "Black")
        self.assertEqual(markers[0]["level"], 82)
        self.assertEqual(markers[1]["color"], "#00AEEF")

    def test_jpegs_to_multipage_pdf(self):
        import os, tempfile
        # Minimal valid JPEG with SOF0 header (100x200 RGB)
        fake_jpg = bytes([0xFF, 0xD8, 0xFF, 0xC0, 0, 11, 8, 0, 200, 0, 100, 3, 1, 17, 0, 0xFF, 0xD9])
        with tempfile.TemporaryDirectory() as td:
            p1, p2 = os.path.join(td, "1.jpg"), os.path.join(td, "2.jpg")
            out = os.path.join(td, "out.pdf")
            with open(p1, "wb") as f:
                f.write(fake_jpg)
            with open(p2, "wb") as f:
                f.write(fake_jpg)
            jpegs_to_pdf([p1, p2], out, paper="letter")
            with open(out, "rb") as f:
                raw = f.read()
            self.assertTrue(raw.startswith(b"%PDF-1.4\n"))
            self.assertIn(b"/Count 2", raw)
            self.assertIn(b"/Filter /DCTDecode", raw)

    def test_parse_scanimage_caps(self):
        sample = """
All options specific to device `airscan:e0:EPSON L3150':
  Scan mode:
    --mode Color|Gray|Lineart [Color]
    --resolution 75|150|300|600dpi [150]
    --source Flatbed|ADF|ADF Duplex [Flatbed]
  Enhancement:
    --brightness -100..100 [0]
    --contrast -50..50 [0]
  Geometry:
    -x 0..215.9mm [215.9]
    -y 0..297.18mm [297.18]
"""
        caps = parse_scanimage_caps(sample)
        self.assertEqual(caps["resolutions"], ["75", "150", "300", "600"])
        self.assertEqual(caps["modes"], ["Color", "Gray", "Lineart"])
        self.assertEqual(caps["sources"], ["Flatbed", "ADF", "ADF Duplex"])
        self.assertTrue(caps["brightness"]["supported"])
        self.assertEqual(caps["contrast"]["max"], 50)
        self.assertAlmostEqual(caps["maxWidthMm"], 215.9)

    def test_optional_tools_hints_cross_distro(self):
        for fam in ("arch", "debian", "fedora", "nixos", "opensuse"):
            hints = optional_tools_hints(fam)
            self.assertIn("ocr", hints)
            self.assertIn("usbInk", hints)
            self.assertIn("pdfCompress", hints)
            self.assertIn("notify", hints)

    def test_build_pdf_fallback_when_ocr_disabled(self):
        import os, tempfile
        fake_jpg = bytes([0xFF, 0xD8, 0xFF, 0xC0, 0, 11, 8, 0, 200, 0, 100, 3, 1, 17, 0, 0xFF, 0xD9])
        with tempfile.TemporaryDirectory() as td:
            p1 = os.path.join(td, "1.jpg")
            out = os.path.join(td, "out.pdf")
            with open(p1, "wb") as f:
                f.write(fake_jpg)
            _, ocr_ok, comp_ok = build_pdf_from_jpegs([p1], out, paper="a4", ocr=False, compact=False)
            self.assertFalse(ocr_ok)
            self.assertFalse(comp_ok)
            self.assertTrue(os.path.isfile(out))


    def test_parse_scanimage_list_filters_webcams_and_ranks(self):
        sample = """
device `v4l:/dev/video0' is a Noname Integrated Camera: Integrated C virtual device
device `epsonds:net:192.168.0.13' is a Epson L3150 Series ESC/I-2
device `airscan:w1:EPSON L3150 Series' is a WSD EPSON L3150 Series ip=192.168.0.13
device `epsonscan2:L3150 Series:583545383136353822:esci2:usb:ES016E:4419' is a EPSON L3150 Series flatbed scanner
"""
        found = parse_scanimage_list(sample)
        self.assertEqual(len(found), 3)
        self.assertTrue(found[0]["device"].startswith("airscan:"))
        self.assertFalse(any(s["device"].startswith("v4l:") for s in found))

    def test_parse_scanimage_caps_range_and_percent(self):
        sample = """
    --mode Color|Grayscale|Monochrome [Color]
    --resolution 50..1200dpi (in steps of 1) [200]
    --brightness -100..100% (in steps of 1) [0]
    --contrast -100..100% (in steps of 1) [0]
"""
        caps = parse_scanimage_caps(sample)
        self.assertEqual(caps["resolutions"], ["75", "150", "300", "600"])
        self.assertTrue(caps["brightness"]["supported"])
        self.assertTrue(caps["contrast"]["supported"])

    def test_universal_brand_detection_and_hp_ink(self):
        self.assertEqual(detect_brand_name("HP Smart Tank 515"), "HP")
        self.assertEqual(detect_brand_name("Brother HL-L2350DW"), "Brother")
        self.assertEqual(detect_brand_name("Canon PIXMA G3110"), "Canon")
        self.assertEqual(detect_brand_name("Xerox Phaser 3020"), "Xerox")
        self.assertEqual(detect_brand_name("Kyocera ECOSYS M2040dn"), "Kyocera")
        self.assertEqual(detect_brand_name("Pantum P2500W"), "Pantum")
        self.assertEqual(detect_brand_name("DYMO LabelWriter 450"), "DYMO")
        self.assertEqual(_connection_kind("hp:/net/HP_LaserJet?ip=192.168.1.5"), "network")
        self.assertEqual(_connection_kind("bjnp://192.168.1.20:8611"), "network")
        self.assertEqual(_connection_kind("cnijbe2://Canon/?port=usb"), "usb")

        hp_out = "Black cartridge    [========  ] 78%\nTri-color          [====      ] 40%\n"
        markers = parse_usb_ink_output(hp_out)
        self.assertEqual(len(markers), 2)
        self.assertEqual(markers[0]["level"], 78)
        self.assertEqual(markers[1]["level"], 40)

    def test_multibrand_ppd_options_ipp_everywhere_and_brother(self):
        sample = (
            "sides/2-Sided Printing: *one-sided two-sided-long-edge two-sided-short-edge\n"
            "print-color-mode/Color Mode: *color monochrome\n"
            "BRResolution/Resolution: 300dpi *600dpi\n"
        )
        opts = parse_lpoptions_output(sample)
        by_key = {o["key"]: o for o in opts}
        self.assertEqual(by_key["sides"]["category"], "paper")
        self.assertEqual(by_key["sides"]["currentLabel"], "1-Sided")
        self.assertEqual(by_key["print-color-mode"]["category"], "quality")
        self.assertEqual(by_key["BRResolution"]["category"], "quality")

    def test_network_ink_snmp_ber(self):
        oid = (1, 3, 6, 1, 2, 1, 43, 11, 1, 1, 6)
        encoded = _encode_oid(oid)
        self.assertEqual(encoded[0], 0x06)
        self.assertEqual(_decode_oid(encoded[2:]), oid)
        pkt = _encode_snmp_getnext(oid, 1)
        self.assertEqual(pkt[0], 0x30)
        # Epson @BDC ST2: chipped cartridge 0..100% parsed, EcoTank 0x69 (105) skipped
        chipped = b"@BDC ST2\r\n" + bytes([18, 0, 15, 7, 3, 1, 0, 80, 2, 1, 40])
        self.assertEqual([m["level"] for m in parse_epson_bdc_ink(chipped)], [80, 40])
        ecotank = b"@BDC ST2\r\n" + bytes([18, 0, 15, 7, 3, 1, 0, 105, 2, 1, 105])
        self.assertEqual(parse_epson_bdc_ink(ecotank), [])

    def test_printer_alerts_ink_paper_jam_door(self):
        markers = [
            {"name": "Black", "level": 3, "lowLevel": 15},
            {"name": "Cyan", "level": 12, "lowLevel": 15},
            {"name": "Yellow", "level": 80, "lowLevel": 15},
        ]
        reasons = ["media-empty-error", "media-jam-error", "door-open-warning", "toner-low-report"]
        alerts = build_printer_alerts("stopped", reasons, markers, "")
        by_code = {a["code"]: a for a in alerts}
        self.assertIn("paper_empty", by_code)
        self.assertEqual(by_code["paper_empty"]["severity"], "critical")
        self.assertIn("paper_jam", by_code)
        self.assertIn("door_open", by_code)
        self.assertEqual(by_code["ink_empty"]["detail"], "Black (3%)")
        self.assertEqual(by_code["ink_low"]["detail"], "Cyan (12%)")
        self.assertIn("media-empty-error", decode_hr_error_bits(b"\x42"))
        self.assertIn("door-open-error", decode_hr_error_bits(b"\x08"))
        self.assertTrue(is_benign_state_message("cfFilterChain: ghostscript (PID 245424) exited with no errors."))
        self.assertFalse(is_benign_state_message("Paper jam in tray 1"))

    def test_universal_supply_colors_and_kinds(self):
        self.assertEqual(color_for_supply("TN-2320", "black"), "#1E2026")
        self.assertEqual(color_for_supply("Tóner Amarillo", ""), "#F5D000")
        self.assertEqual(color_for_supply("Drum Unit DR-2300", ""), "#6366F1")
        self.assertEqual(supply_kind_for_name("Waste Toner Box", 4), "waste")
        self.assertEqual(supply_kind_for_name("Imaging Unit", 9), "maintenance")
        self.assertEqual(supply_kind_for_name("Black Toner", 21), "toner")

    def test_connectivity_and_unprivileged_parsers(self):
        usb_uri = "usb://EPSON/L3150%20Series?serial=583545383136353822&interface=1"
        attached = [{"vid": "04b8", "pid": "1142", "manufacturer": "EPSON", "product": "L3150 Series", "serial": "583545383136353822", "isPrinter": True}]
        other_usb = [{"vid": "1234", "pid": "5678", "manufacturer": "Generic", "product": "Keyboard", "serial": "ABC", "isPrinter": False}]
        self.assertTrue(check_usb_connected(usb_uri, "EPSON L3150", sysfs_devices=attached))
        self.assertFalse(check_usb_connected(usb_uri, "EPSON L3150", sysfs_devices=other_usb))
        self.assertFalse(check_printer_connected(usb_uri, "usb", [], "", "EPSON L3150", sysfs_devices=other_usb))
        self.assertFalse(check_printer_connected(usb_uri, "usb", ["paused"], "Unplugged or turned off", "EPSON L3150", sysfs_devices=attached))
        self.assertTrue(check_printer_connected("cups-pdf:/", "virtual", [], "", "PDF", sysfs_devices=other_usb))

        alerts = build_printer_alerts("stopped", ["paused"], [], "Unplugged or turned off", connected=False)
        codes = [a["code"] for a in alerts]
        self.assertIn("offline", codes)
        self.assertNotIn("paused", codes)

        lpinfo_out = "network lpd\ndirect usb://EPSON/L3150%20Series?serial=123\nnetwork ipp://192.168.0.13:631/ipp/print\n"
        devs = parse_lpinfo_devices(lpinfo_out, _connection_kind)
        self.assertEqual(len(devs), 2)
        self.assertEqual(devs[0]["connectionKind"], "usb")
        self.assertEqual(devs[1]["connectionKind"], "network")

        ctl = parse_cupsctl_output("_debug_logging=0\n_share_printers=1\nWebInterface=Yes\n")
        self.assertEqual(ctl["_share_printers"], "1")
        self.assertEqual(ctl["WebInterface"], "Yes")

    def test_remote_cups_server_env_propagation(self):
        import io
        import os
        import sys
        from unittest import mock
        import cups_backend

        with mock.patch.dict(os.environ, {}, clear=False):
            os.environ.pop("CUPS_SERVER", None)
            with mock.patch.object(sys, "argv", ["cups_backend.py", "--host", "192.168.1.50", "--port", "6310", "options", "TestPrinter"]), \
                 mock.patch.object(cups_backend, "cmd_options", return_value={"ok": True, "options": []}), \
                 mock.patch("sys.stdout", new_callable=io.StringIO):
                rc = cups_backend.main()
            self.assertEqual(rc, 0)
            self.assertEqual(os.environ.get("CUPS_SERVER"), "192.168.1.50:6310")


if __name__ == "__main__":
    unittest.main()
