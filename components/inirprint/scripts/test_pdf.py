#!/usr/bin/env python3
"""Minimal pure-stdlib PDF 1.4 generator for the iNiR Shell Printer Test Page (English)."""

import datetime
import os
import zlib

PAGE_W = 612.0  # US Letter width in pt
PAGE_H = 792.0  # US Letter height in pt


def _esc(text: str) -> str:
    raw = str(text or "").encode("cp1252", "replace")
    out = []
    for b in raw:
        if b in (40, 41, 92):
            out.append(f"\\{chr(b)}")
        elif 32 <= b <= 126:
            out.append(chr(b))
        else:
            out.append(f"\\{b:03o}")
    return "".join(out)


def _trunc(text: str, max_len: int) -> str:
    s = str(text or "").strip()
    return s if len(s) <= max_len else s[: max_len - 3] + "..."


class PdfCanvas:
    def __init__(self, width: float = PAGE_W, height: float = PAGE_H):
        self.w = width
        self.h = height
        self.ops: list[str] = []

    def _y(self, top_y: float) -> float:
        return self.h - top_y

    def rgb_fill(self, r: float, g: float, b: float) -> None:
        self.ops.append(f"{r:.4f} {g:.4f} {b:.4f} rg")

    def rgb_stroke(self, r: float, g: float, b: float) -> None:
        self.ops.append(f"{r:.4f} {g:.4f} {b:.4f} RG")

    def cmyk_fill(self, c: float, m: float, y: float, k: float) -> None:
        self.ops.append(f"{c:.4f} {m:.4f} {y:.4f} {k:.4f} k")

    def cmyk_stroke(self, c: float, m: float, y: float, k: float) -> None:
        self.ops.append(f"{c:.4f} {m:.4f} {y:.4f} {k:.4f} K")

    def line_width(self, w: float) -> None:
        self.ops.append(f"{w:.3f} w")

    def line(self, x1: float, y1: float, x2: float, y2: float) -> None:
        self.ops.append(f"{x1:.2f} {self._y(y1):.2f} m {x2:.2f} {self._y(y2):.2f} l S")

    def rect(self, x: float, y: float, w: float, h: float, fill: bool = True, stroke: bool = False) -> None:
        op = "B" if (fill and stroke) else ("f" if fill else "S")
        self.ops.append(f"{x:.2f} {self._y(y + h):.2f} {w:.2f} {h:.2f} re {op}")

    def rounded_rect(self, x: float, y: float, w: float, h: float, r: float, fill: bool = True, stroke: bool = False) -> None:
        r = min(r, w / 2.0, h / 2.0)
        k = 0.55228475 * r
        x0, x1 = x, x + w
        yt, yb = self._y(y), self._y(y + h)
        p = [
            f"{x0 + r:.2f} {yt:.2f} m",
            f"{x1 - r:.2f} {yt:.2f} l",
            f"{x1 - r + k:.2f} {yt:.2f} {x1:.2f} {yt - r + k:.2f} {x1:.2f} {yt - r:.2f} c",
            f"{x1:.2f} {yb + r:.2f} l",
            f"{x1:.2f} {yb + r - k:.2f} {x1 - r + k:.2f} {yb:.2f} {x1 - r:.2f} {yb:.2f} c",
            f"{x0 + r:.2f} {yb:.2f} l",
            f"{x0 + r - k:.2f} {yb:.2f} {x0:.2f} {yb + r - k:.2f} {x0:.2f} {yb + r:.2f} c",
            f"{x0:.2f} {yt - r:.2f} l",
            f"{x0:.2f} {yt - r + k:.2f} {x0 + r - k:.2f} {yt:.2f} {x0 + r:.2f} {yt:.2f} c",
            "h",
            "B" if (fill and stroke) else ("f" if fill else "S"),
        ]
        self.ops.append(" ".join(p))

    def polygon(self, pts: list[tuple[float, float]]) -> None:
        if not pts:
            return
        parts = [f"{pts[0][0]:.2f} {self._y(pts[0][1]):.2f} m"]
        for px, py in pts[1:]:
            parts.append(f"{px:.2f} {self._y(py):.2f} l")
        parts.append("h f")
        self.ops.append(" ".join(parts))

    def circle(self, cx: float, cy: float, r: float) -> None:
        k = 0.55228475 * r
        y = self._y(cy)
        parts = [
            f"{cx + r:.2f} {y:.2f} m",
            f"{cx + r:.2f} {y + k:.2f} {cx + k:.2f} {y + r:.2f} {cx:.2f} {y + r:.2f} c",
            f"{cx - k:.2f} {y + r:.2f} {cx - r:.2f} {y + k:.2f} {cx - r:.2f} {y:.2f} c",
            f"{cx - r:.2f} {y - k:.2f} {cx - k:.2f} {y - r:.2f} {cx:.2f} {y - r:.2f} c",
            f"{cx + k:.2f} {y - r:.2f} {cx + r:.2f} {y - k:.2f} {cx + r:.2f} {y:.2f} c",
            "h S",
        ]
        self.ops.append(" ".join(parts))

    def text(self, x: float, y: float, content: str, font: str = "F1", size: float = 10.0) -> None:
        self.ops.append(f"BT /{font} {size:.2f} Tf {x:.2f} {self._y(y):.2f} Td ({_esc(content)}) Tj ET")

    def draw_inir_logo(self, x: float, y: float, size: float) -> None:
        scale = size / 512.0
        self.rgb_fill(0.043, 0.043, 0.047)
        self.rounded_rect(x, y, size, size, 116.0 * scale, fill=True)

        def pt(sx: float, sy: float) -> tuple[float, float]:
            return (x + (97.0 + sx * 0.62) * scale, y + (97.0 + sy * 0.62) * scale)

        self.rgb_fill(0.945, 0.937, 0.914)
        self.polygon([pt(96, 96), pt(176, 96), pt(176, 416), pt(96, 416)])
        self.polygon([pt(336, 214), pt(416, 214), pt(416, 416), pt(336, 416)])
        self.polygon([pt(336, 96), pt(416, 96), pt(416, 176), pt(336, 176)])
        self.rgb_fill(1.0, 0.698, 0.141)
        self.polygon([pt(96, 96), pt(176, 96), pt(416, 416), pt(336, 416)])

    def build_pdf(self, title: str = "iNiR Shell - Printer Test Page") -> bytes:
        stream_data = ("\n".join(self.ops) + "\n").encode("ascii")
        compressed = zlib.compress(stream_data, level=6)
        objs = [
            b"<< /Type /Catalog /Pages 2 0 R >>",
            b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {self.w:.0f} {self.h:.0f}] /Resources << /Font << /F1 4 0 R /F2 5 0 R /F3 6 0 R >> >> /Contents 7 0 R >>".encode("ascii"),
            b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>",
            b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>",
            b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>",
            f"<< /Length {len(compressed)} /Filter /FlateDecode >>\nstream\n".encode("ascii") + compressed + b"\nendstream",
            f"<< /Title ({_esc(title)}) /Creator (iNiRPrint) /Producer (iNiRPrint Stdlib PDF) >>".encode("ascii"),
        ]
        out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
        offsets = [0]
        for idx, body in enumerate(objs, start=1):
            offsets.append(len(out))
            out += f"{idx} 0 obj\n".encode("ascii") + body + b"\nendobj\n"
        xref_pos = len(out)
        out += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n".encode("ascii")
        for off in offsets[1:]:
            out += f"{off:010d} 00000 n \n".encode("ascii")
        out += f"trailer\n<< /Size {len(objs) + 1} /Root 1 0 R /Info 8 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n".encode("ascii")
        return bytes(out)


def render_diagnostic_pdf(info: dict | None = None) -> bytes:
    """Render a minimal, crisp, English iNiR Shell printer connection & color test page."""
    meta = info or {}
    printer_name = str(meta.get("name") or "CUPS Printer")
    display_name = str(meta.get("info") or printer_name)
    model = str(meta.get("makeModel") or "IPP / CUPS Device")
    uri = str(meta.get("uri") or "ipp://localhost:631/")
    conn = str(meta.get("connectionKind") or "local").upper()
    state = str(meta.get("state") or "idle").lower()
    preset = str(meta.get("preset") or "Letter • Color")
    now = datetime.datetime.now().strftime("%Y-%m-%d  %H:%M")

    c = PdfCanvas()
    m = 52.0
    cw = PAGE_W - 2 * m

    # Minimal corner margin marks
    c.rgb_stroke(0.78, 0.80, 0.84)
    c.line_width(0.6)
    for cx, dx in ((24.0, 10.0), (PAGE_W - 24.0, -10.0)):
        for cy, dy in ((24.0, 10.0), (PAGE_H - 24.0, -10.0)):
            c.line(cx, cy, cx + dx, cy)
            c.line(cx, cy, cx, cy + dy)

    # --- HEADER ---
    c.draw_inir_logo(m, 52, 50)
    c.rgb_fill(0.08, 0.09, 0.11)
    c.text(m + 64, 73, "iNiR Shell", font="F2", size=21)

    c.rgb_fill(1.0, 0.698, 0.141)
    c.rounded_rect(m + 174, 58, 72, 17, 8.5, fill=True)
    c.rgb_fill(0.06, 0.06, 0.07)
    c.text(m + 185, 69.5, "TEST PAGE", font="F2", size=8.0)

    c.rgb_fill(0.42, 0.44, 0.49)
    c.text(m + 64, 91, f"Printer connection & color check   •   {now}", font="F1", size=9.2)

    if state == "idle":
        p_rgb, p_lbl = (0.11, 0.62, 0.34), "CONNECTED"
    elif state == "processing":
        p_rgb, p_lbl = (0.14, 0.46, 0.86), "PRINTING"
    else:
        p_rgb, p_lbl = (0.84, 0.45, 0.07), "PAUSED"
    c.rgb_fill(*p_rgb)
    c.rounded_rect(PAGE_W - m - 86, 58, 86, 19, 9.5, fill=True)
    c.rgb_fill(1.0, 1.0, 1.0)
    c.text(PAGE_W - m - 72, 70.5, p_lbl, font="F2", size=8.0)

    c.rgb_stroke(0.88, 0.89, 0.91)
    c.line_width(0.8)
    c.line(m, 118, PAGE_W - m, 118)
    c.rgb_fill(1.0, 0.698, 0.141)
    c.rect(m, 116.8, 74, 2.4, fill=True)

    # --- CONNECTION INFO CARD ---
    y = 136.0
    c.rgb_fill(0.97, 0.972, 0.978)
    c.rgb_stroke(0.87, 0.88, 0.91)
    c.line_width(0.7)
    c.rounded_rect(m, y, cw, 74, 10, fill=True, stroke=True)

    rows = [
        ("PRINTER", _trunc(f"{display_name} ({printer_name})", 38), m + 16, y + 20),
        ("CONNECTION", _trunc(f"{conn} • {uri}", 42), m + cw * 0.50, y + 20),
        ("DRIVER", _trunc(model, 42), m + 16, y + 52),
        ("PRESET", _trunc(preset, 38), m + cw * 0.50, y + 52),
    ]
    for lbl, val, fx, fy in rows:
        c.rgb_fill(0.45, 0.47, 0.52)
        c.text(fx, fy - 4, lbl, font="F2", size=7.2)
        c.rgb_fill(0.10, 0.11, 0.14)
        c.text(fx, fy + 8, val, font="F3" if lbl == "CONNECTION" else "F1", size=8.0 if lbl == "CONNECTION" else 8.8)

    # --- CMYK PURE INK TEST ---
    y = 242.0
    c.rgb_fill(0.12, 0.13, 0.16)
    c.text(m, y, "CMYK INK CALIBRATION", font="F2", size=9.5)
    y += 12.0

    channels = [
        ("Cyan", (1, 0, 0, 0)),
        ("Magenta", (0, 1, 0, 0)),
        ("Yellow", (0, 0, 1, 0)),
        ("Black", (0, 0, 0, 1)),
    ]
    tints = [1.0, 0.55, 0.20]
    gap = 12.0
    bw = (cw - 3 * gap) / 4.0
    sw = bw / len(tints)
    for idx, (name, cmyk) in enumerate(channels):
        bx = m + idx * (bw + gap)
        for ti, t in enumerate(tints):
            c.cmyk_fill(cmyk[0] * t, cmyk[1] * t, cmyk[2] * t, cmyk[3] * t)
            c.rect(bx + ti * sw, y, sw, 38, fill=True)
        c.rgb_stroke(0.82, 0.84, 0.87)
        c.line_width(0.6)
        c.rect(bx, y, bw, 38, fill=False, stroke=True)
        c.rgb_fill(0.18, 0.20, 0.24)
        c.text(bx, y + 51, name, font="F2", size=8.5)
        c.rgb_fill(0.50, 0.52, 0.57)
        c.text(bx + bw - 48, y + 51, "100 / 55 / 20", font="F3", size=6.8)

    # --- RGB & GRAYSCALE ---
    y = 328.0
    c.rgb_fill(0.12, 0.13, 0.16)
    c.text(m, y, "COLOR SPECTRUM & GRAYSCALE", font="F2", size=9.5)
    y += 12.0

    rgb_bar = [
        (0.90, 0.18, 0.22),
        (0.96, 0.49, 0.12),
        (1.00, 0.70, 0.14),
        (0.14, 0.68, 0.37),
        (0.04, 0.66, 0.80),
        (0.18, 0.44, 0.92),
        (0.54, 0.30, 0.88),
    ]
    rgw = (cw - (len(rgb_bar) - 1) * 6.0) / len(rgb_bar)
    for i, rgb in enumerate(rgb_bar):
        c.rgb_fill(*rgb)
        c.rounded_rect(m + i * (rgw + 6.0), y, rgw, 22, 5, fill=True)

    gy = y + 34.0
    steps = 9
    gw = cw / steps
    for i in range(steps):
        pct = round(i * 100 / (steps - 1))
        gval = 1.0 - (pct / 100.0)
        c.rgb_fill(gval, gval, gval)
        c.rect(m + i * gw, gy, gw, 24, fill=True)
        c.rgb_fill(0.95 if pct >= 55 else 0.18, 0.95 if pct >= 55 else 0.18, 0.95 if pct >= 55 else 0.18)
        c.text(m + i * gw + 14, gy + 15, f"{pct}%", font="F3", size=7.5)
    c.rgb_stroke(0.78, 0.80, 0.84)
    c.line_width(0.6)
    c.rect(m, gy, cw, 24, fill=False, stroke=True)

    # --- NOZZLE CHECK ---
    y = 434.0
    c.rgb_fill(0.12, 0.13, 0.16)
    c.text(m, y, "NOZZLE CHECK", font="F2", size=9.5)
    y += 12.0

    c.rgb_fill(0.985, 0.987, 0.992)
    c.rgb_stroke(0.87, 0.88, 0.91)
    c.line_width(0.7)
    c.rounded_rect(m, y, cw, 118, 10, fill=True, stroke=True)

    c.line_width(1.3)
    for idx, (tag, cmyk) in enumerate([("C", (1, 0, 0, 0)), ("M", (0, 1, 0, 0)), ("Y", (0, 0, 1, 0)), ("K", (0, 0, 0, 1))]):
        ry = y + 18 + idx * 25
        c.cmyk_fill(*cmyk)
        c.text(m + 16, ry + 7, tag, font="F2", size=10.5)
        c.cmyk_stroke(*cmyk)
        sx0 = m + 42
        pitch = (cw - 60) / 20.0
        for s in range(20):
            sx = sx0 + s * pitch
            sy = ry + (s % 2) * 5.0
            c.line(sx, sy, sx + pitch * 0.72, sy)

    # --- SHARPNESS & ALIGNMENT ---
    y = 594.0
    c.rgb_fill(0.12, 0.13, 0.16)
    c.text(m, y, "SHARPNESS & ALIGNMENT", font="F2", size=9.5)
    y += 12.0

    c.rgb_fill(0.975, 0.977, 0.982)
    c.rgb_stroke(0.87, 0.88, 0.91)
    c.line_width(0.7)
    c.rounded_rect(m, y, cw, 98, 10, fill=True, stroke=True)

    c.rgb_fill(0.10, 0.11, 0.14)
    c.text(m + 16, y + 26, "13pt  iNiR Shell — Crisp text & clean margins", font="F2", size=13)
    c.text(m + 16, y + 48, "9.5pt  The quick brown fox jumps over the lazy dog 0123456789", font="F1", size=9.5)
    c.text(m + 16, y + 66, "7pt    Fine print check: all characters should remain sharp and legible", font="F1", size=7.0)
    c.text(m + 16, y + 83, "Mono:  1lI 0O {} [] () <> == != -> iNiRPrint", font="F3", size=8.0)

    # Small alignment crosshair on right of box
    tcx, tcy = PAGE_W - m - 52, y + 49
    c.rgb_stroke(0.12, 0.13, 0.16)
    for rad, lw in ((28, 0.8), (18, 0.6), (8, 0.6)):
        c.line_width(lw)
        c.circle(tcx, tcy, rad)
    c.rgb_stroke(1.0, 0.698, 0.141)
    c.line_width(0.9)
    c.line(tcx - 34, tcy, tcx + 34, tcy)
    c.line(tcx, tcy - 34, tcx, tcy + 34)

    # --- FOOTER ---
    fy = PAGE_H - 46.0
    c.rgb_stroke(0.88, 0.89, 0.91)
    c.line_width(0.6)
    c.line(m, fy - 12, PAGE_W - m, fy - 12)
    c.rgb_fill(0.45, 0.47, 0.52)
    c.text(m, fy, "iNiR Shell  •  iNiRPrint v1.0", font="F2", size=8.0)
    c.text(PAGE_W - m - 235, fy, "If colors and lines look clean, your printer is ready.", font="F1", size=8.0)

    return c.build_pdf(title=f"iNiR Shell - Test Page ({display_name})")


def write_diagnostic_pdf(out_path: str, info: dict | None = None) -> str:
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    data = render_diagnostic_pdf(info)
    with open(out_path, "wb") as fh:
        fh.write(data)
    return out_path


if __name__ == "__main__":
    import sys

    default_dest = os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
        "assets",
        "inir-test-page.pdf",
    )
    dest = sys.argv[1] if len(sys.argv) > 1 else default_dest
    write_diagnostic_pdf(dest)
    print(dest)
