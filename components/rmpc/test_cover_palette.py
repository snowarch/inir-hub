#!/usr/bin/env python3
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cover_palette as cp


class CoverPaletteTests(unittest.TestCase):
    def test_vibrant_cover_preserves_wcag_contrast(self):
        pixels = [(220, 45, 70)] * 140 + [(40, 175, 225)] * 80 + [(240, 200, 60)] * 36
        pal = cp.extract_palette_from_rgb(pixels, {"surface": "#121316"})
        surf = cp.hex_to_rgb(pal["surface"])
        on_surf = cp.hex_to_rgb(pal["on_surface"])
        prim = cp.hex_to_rgb(pal["primary"])
        on_prim = cp.hex_to_rgb(pal["on_primary"])
        self.assertGreaterEqual(cp.contrast_ratio(on_surf, surf), 7.0)
        self.assertGreaterEqual(cp.contrast_ratio(prim, surf), 4.5)
        self.assertGreaterEqual(cp.contrast_ratio(on_prim, prim), 4.5)

    def test_monochrome_cover_falls_back_cleanly(self):
        pixels = [(10, 10, 10)] * 200 + [(245, 245, 245)] * 56
        pal = cp.extract_palette_from_rgb(pixels, {"surface": "#f7f8fc", "primary": "#2b59c3"})
        surf = cp.hex_to_rgb(pal["surface"])
        prim = cp.hex_to_rgb(pal["primary"])
        self.assertGreaterEqual(cp.contrast_ratio(prim, surf), 4.5)

    def test_parse_cava_gradient_and_foreground(self):
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / "config"
            cfg.write_text(
                "[color]\n"
                "background = \x27#121316\x27\n"
                "gradient = 1\n"
                "gradient_color_1 = \x27#B8C7E5\x27\n"
                "gradient_color_2 = \x27#EBBDA5\x27\n"
                "gradient_color_8 = \x27#374D70\x27\n",
                encoding="utf-8",
            )
            self.assertEqual(cp.parse_cava_colors(cfg), ["#b8c7e5", "#ebbda5", "#374d70"])

            cfg.write_text("[color]\nforeground = \x27#88C0D0\x27\n", encoding="utf-8")
            self.assertEqual(cp.parse_cava_colors(cfg), ["#88c0d0"])
            self.assertEqual(cp.parse_cava_colors(Path(tmp) / "missing"), [])


if __name__ == "__main__":
    unittest.main()
