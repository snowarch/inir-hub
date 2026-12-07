#!/usr/bin/env python3
"""Stdlib-only SANE scanner (caps, preview, PDF/multi-page, OCR, compression) and USB ink reader."""

import datetime
import glob
import os
import re
import shutil
import struct
import subprocess
import tempfile

from usb_ink import detect_usb_ink_tool, parse_usb_ink_output, read_usb_ink_levels

PAPER_MM = {
    "letter": (215.9, 279.4),
    "a4": (210.0, 297.0),
    "photo4x6": (101.6, 152.4),
}

PAPER_PT = {
    "letter": (612.0, 792.0),
    "a4": (595.28, 841.89),
    "photo4x6": (288.0, 432.0),
}


def scans_dir() -> str:
    base = ""
    if shutil.which("xdg-user-dir"):
        res = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True, timeout=2, check=False)
        if res.returncode == 0 and res.stdout.strip():
            base = res.stdout.strip()
    if not base or not os.path.isdir(base):
        for cand in ("Imágenes", "Pictures", "Documentos", "Documents"):
            p = os.path.expanduser(f"~/{cand}")
            if os.path.isdir(p):
                base = p
                break
    target = os.path.join(base or os.path.expanduser("~"), "Scans")
    os.makedirs(target, exist_ok=True)
    return target


def _cache_subdir(name: str) -> str:
    base = os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache")
    target = os.path.join(base, "inirprint", name)
    os.makedirs(target, exist_ok=True)
    return target


def detect_ocr_info() -> dict:
    if not shutil.which("tesseract"):
        return {"available": False, "langs": []}
    res = subprocess.run(["tesseract", "--list-langs"], capture_output=True, text=True, timeout=4, check=False)
    langs = []
    if res.returncode == 0:
        for line in (res.stdout or "").splitlines():
            tok = line.strip()
            if not tok or " " in tok or tok.endswith(":") or tok == "osd":
                continue
            langs.append(tok)
    if not langs:
        langs = ["eng"]
    return {"available": True, "langs": langs}


def detect_pdf_compressor() -> str:
    return "gs" if shutil.which("gs") else ""


def parse_scanimage_caps(text: str) -> dict:
    """Parse `scanimage -A` output into structured capabilities."""
    caps = {
        "resolutions": [],
        "modes": [],
        "sources": [],
        "brightness": {"supported": False, "min": -100, "max": 100, "default": 0},
        "contrast": {"supported": False, "min": -100, "max": 100, "default": 0},
        "maxWidthMm": 0.0,
        "maxHeightMm": 0.0,
    }
    for raw_line in (text or "").splitlines():
        line = raw_line.strip()
        if not line or "[inactive]" in line:
            continue

        # --resolution 75|150|300|600dpi [150] OR --resolution 50..1200dpi (in steps of 1) [200]
        m_res_rng = re.match(r"^--resolution\s+(\d+)\.\.(\d+)", line)
        if m_res_rng:
            lo, hi = int(m_res_rng.group(1)), int(m_res_rng.group(2))
            presets = [d for d in (75, 150, 300, 600) if lo <= d <= hi]
            caps["resolutions"] = [str(d) for d in (presets or [lo, min(hi, 300)])]
            continue
        m_res = re.match(r"^--resolution\s+([^\[\(]+)", line)
        if m_res:
            spec = m_res.group(1).strip().replace("dpi", "").strip()
            if "|" in spec:
                vals = [v.strip() for v in spec.split("|") if v.strip().isdigit()]
                caps["resolutions"] = vals[:8]
            continue

        # --mode Color|Gray|Lineart [Color]
        m_mode = re.match(r"^--mode\s+([^\[]+)", line)
        if m_mode and "|" in m_mode.group(1):
            caps["modes"] = [v.strip() for v in m_mode.group(1).split("|") if v.strip()][:6]
            continue

        # --source Flatbed|ADF|ADF Duplex [Flatbed]
        m_src = re.match(r"^--source\s+([^\[]+)", line)
        if m_src:
            raw_src = m_src.group(1).strip()
            if "|" in raw_src:
                caps["sources"] = [v.strip() for v in raw_src.split("|") if v.strip()][:6]
            elif raw_src and raw_src.lower() not in ("auto",):
                caps["sources"] = [raw_src]
            continue

        # --brightness -100..100% (in steps of 1) [0] / --contrast -100..100 [0]
        for key in ("brightness", "contrast"):
            m_adj = re.match(rf"^--{key}\s+(-?\d+)\.\.(-?\d+)%?(?:\s*\([^)]*\))?\s*(?:\[(-?\d+)\])?", line)
            if m_adj:
                caps[key] = {
                    "supported": True,
                    "min": int(m_adj.group(1)),
                    "max": int(m_adj.group(2)),
                    "default": int(m_adj.group(3)) if m_adj.group(3) is not None else 0,
                }
                break

        # -x 0..215.9mm / -y 0..297.18mm
        m_x = re.match(r"^-x\s+[\d.]+\.\.([\d.]+)mm", line)
        if m_x:
            caps["maxWidthMm"] = float(m_x.group(1))
        m_y = re.match(r"^-y\s+[\d.]+\.\.([\d.]+)mm", line)
        if m_y:
            caps["maxHeightMm"] = float(m_y.group(1))

    return caps


def _discover_scanners() -> list[dict]:
    from print_helpers import parse_scanimage_list

    try:
        res = subprocess.run(
            ["scanimage", "-L"],
            capture_output=True,
            text=True,
            timeout=25,
            check=False,
            env=dict(os.environ, LC_ALL="C"),
        )
        return parse_scanimage_list(res.stdout)
    except subprocess.TimeoutExpired:
        return []


def _resolve_device(device: str) -> tuple[str, str]:
    """Return (device_uri, error_msg). Never falls back to v4l webcams."""
    if device and device.strip():
        return device.strip(), ""
    found = _discover_scanners()
    if not found:
        return "", "No SANE scanner found (check power, USB cable, or Wi-Fi)"
    return found[0]["device"], ""


def probe_scanner_caps(device: str = "") -> dict:
    if not shutil.which("scanimage"):
        return {"ok": False, "error": "scanimage not found (install sane-backends)"}
    dev, derr = _resolve_device(device)
    if not dev:
        return {"ok": False, "error": derr}
    cmd = ["scanimage", f"--device-name={dev}", "-A"]
    env = dict(os.environ, LC_ALL="C")
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=15, check=False, env=env)
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": "Scanner timed out while reading capabilities"}
    if res.returncode != 0 and not res.stdout.strip():
        err = (res.stderr or res.stdout).strip() or "Could not query scanner capabilities"
        return {"ok": False, "error": err}
    caps = parse_scanimage_caps(res.stdout)
    caps["device"] = dev
    return {"ok": True, "caps": caps}


def _jpeg_info(data: bytes) -> tuple[int, int, int]:
    """Return (width, height, components) from raw JPEG bytes."""
    if len(data) < 4 or data[0] != 0xFF or data[1] != 0xD8:
        raise ValueError("Invalid JPEG stream")
    pos = 2
    while pos + 4 < len(data):
        if data[pos] != 0xFF:
            pos += 1
            continue
        while pos < len(data) and data[pos] == 0xFF:
            pos += 1
        if pos >= len(data):
            break
        marker = data[pos]
        pos += 1
        if marker in (0xD8, 0xD9, 0x01) or (0xD0 <= marker <= 0xD7):
            continue
        if pos + 2 > len(data):
            break
        seg_len = struct.unpack(">H", data[pos : pos + 2])[0]
        if marker in (0xC0, 0xC1, 0xC2, 0xC3) and pos + 7 < len(data):
            h, w = struct.unpack(">HH", data[pos + 3 : pos + 7])
            comps = data[pos + 7]
            return int(w), int(h), int(comps)
        pos += seg_len
    raise ValueError("Could not locate JPEG SOF header")


def jpegs_to_pdf(jpeg_paths: list[str], out_path: str, paper: str = "full") -> str:
    """Wrap one or more JPEG files into a clean multi-page PDF 1.4 using DCTDecode (stdlib only)."""
    pages_data = []
    for jp in jpeg_paths:
        with open(jp, "rb") as fh:
            raw = fh.read()
        w, h, comps = _jpeg_info(raw)
        pages_data.append((raw, w, h, comps))
    if not pages_data:
        raise ValueError("No pages to combine into PDF")

    objs: list[bytes] = [b"<< /Type /Catalog /Pages 2 0 R >>", b""]
    page_obj_ids = []
    for raw, iw, ih, comps in pages_data:
        if paper in PAPER_PT:
            pw, ph = PAPER_PT[paper]
            scale = min(pw / max(1, iw), ph / max(1, ih))
            dw, dh = iw * scale, ih * scale
            dx, dy = (pw - dw) / 2.0, (ph - dh) / 2.0
        else:
            pw = 612.0
            ph = max(72.0, round(612.0 * ih / max(1, iw), 2))
            dw, dh, dx, dy = pw, ph, 0.0, 0.0

        img_id = len(objs) + 1
        cs = "/DeviceGray" if comps == 1 else "/DeviceRGB"
        objs.append(
            f"<< /Type /XObject /Subtype /Image /Width {iw} /Height {ih} "
            f"/ColorSpace {cs} /BitsPerComponent 8 /Filter /DCTDecode /Length {len(raw)} >>\nstream\n".encode("ascii")
            + raw
            + b"\nendstream"
        )
        content_id = len(objs) + 1
        stream = f"q {dw:.2f} 0 0 {dh:.2f} {dx:.2f} {dy:.2f} cm /Im0 Do Q\n".encode("ascii")
        objs.append(f"<< /Length {len(stream)} >>\nstream\n".encode("ascii") + stream + b"endstream")
        page_id = len(objs) + 1
        page_obj_ids.append(page_id)
        objs.append(
            f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {pw:.2f} {ph:.2f}] "
            f"/Resources << /XObject << /Im0 {img_id} 0 R >> >> /Contents {content_id} 0 R >>".encode("ascii")
        )

    kids = " ".join(f"{pid} 0 R" for pid in page_obj_ids)
    objs[1] = f"<< /Type /Pages /Kids [{kids}] /Count {len(page_obj_ids)} >>".encode("ascii")

    out = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n")
    offsets = [0]
    for idx, body in enumerate(objs, start=1):
        offsets.append(len(out))
        out += f"{idx} 0 obj\n".encode("ascii") + body + b"\nendobj\n"
    xref_pos = len(out)
    out += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n".encode("ascii")
    for off in offsets[1:]:
        out += f"{off:010d} 00000 n \n".encode("ascii")
    out += f"trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n".encode("ascii")

    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "wb") as fh:
        fh.write(out)
    return out_path


def _compress_pdf(pdf_path: str) -> bool:
    if not shutil.which("gs") or not os.path.isfile(pdf_path):
        return False
    tmp_out = f"{pdf_path}.compact.pdf"
    cmd = [
        "gs", "-sDEVICE=pdfwrite", "-dCompatibilityLevel=1.4",
        "-dPDFSETTINGS=/ebook", "-dNOPAUSE", "-dQUIET", "-dBATCH",
        f"-sOutputFile={tmp_out}", pdf_path,
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=60, check=False)
    if res.returncode == 0 and os.path.isfile(tmp_out) and os.path.getsize(tmp_out) > 256:
        if os.path.getsize(tmp_out) < os.path.getsize(pdf_path):
            os.replace(tmp_out, pdf_path)
            return True
    try:
        os.unlink(tmp_out)
    except OSError:
        pass
    return False


def build_pdf_from_jpegs(
    jpeg_paths: list[str],
    out_path: str,
    paper: str = "full",
    ocr: bool = False,
    ocr_lang: str = "eng",
    compact: bool = False,
) -> tuple[str, bool, bool]:
    """Build single or multi-page PDF with optional Tesseract searchable OCR and Ghostscript compression."""
    ocr_applied = False
    if ocr and shutil.which("tesseract"):
        safe_lang = re.sub(r"[^A-Za-z0-9_+-]", "", ocr_lang or "eng") or "eng"
        out_base = out_path[:-4] if out_path.lower().endswith(".pdf") else out_path
        os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
        list_file = ""
        try:
            if len(jpeg_paths) == 1:
                src_arg = jpeg_paths[0]
            else:
                with tempfile.NamedTemporaryFile("w", suffix=".txt", prefix="inir_ocr_", delete=False, encoding="utf-8") as lf:
                    lf.write("\n".join(jpeg_paths) + "\n")
                    list_file = lf.name
                src_arg = list_file
            cmd = ["tesseract", src_arg, out_base, "-l", safe_lang, "pdf"]
            res = subprocess.run(cmd, capture_output=True, text=True, timeout=120, check=False)
            if res.returncode == 0 and os.path.isfile(f"{out_base}.pdf") and os.path.getsize(f"{out_base}.pdf") > 256:
                if f"{out_base}.pdf" != out_path:
                    os.replace(f"{out_base}.pdf", out_path)
                ocr_applied = True
        finally:
            if list_file:
                try:
                    os.unlink(list_file)
                except OSError:
                    pass

    if not ocr_applied:
        jpegs_to_pdf(jpeg_paths, out_path, paper=paper)

    compressed = _compress_pdf(out_path) if compact else False
    return out_path, ocr_applied, compressed


def _is_open_error(err: str) -> bool:
    low = (err or "").lower()
    return "open of device" in low and any(k in low for k in ("invalid argument", "error during device i/o", "no such device"))


def _is_hardware_block_error(err: str) -> bool:
    low = (err or "").lower()
    return any(k in low for k in ("device busy", "error during device i/o", "access to resource has been denied", "no such device", "open of device"))


def _attempt_scan_on_device(
    dev: str,
    out_file: str,
    safe_dpi: str,
    safe_mode: str,
    scan_fmt: str,
    paper: str,
    source: str,
    brightness: int,
    contrast: int,
    timeout_s: int,
) -> tuple[bool, str]:
    env = dict(os.environ, LC_ALL="C")

    def build_cmd(include_extra: bool, include_mode_dpi: bool = True) -> list[str]:
        cmd = ["scanimage", f"--device-name={dev}", f"--format={scan_fmt}", f"--output-file={out_file}"]
        if include_mode_dpi:
            cmd += [f"--resolution={safe_dpi}", f"--mode={safe_mode}"]
        if include_extra:
            if source and source != "auto":
                cmd.append(f"--source={source}")
            if paper in PAPER_MM:
                mx, my = PAPER_MM[paper]
                cmd += ["-l", "0", "-t", "0", "-x", str(mx), "-y", str(my)]
            if brightness != 0:
                cmd.append(f"--brightness={int(brightness)}")
            if contrast != 0:
                cmd.append(f"--contrast={int(contrast)}")
        return cmd

    has_extra = paper in PAPER_MM or (source and source != "auto") or brightness != 0 or contrast != 0
    try:
        res = subprocess.run(build_cmd(True, True), capture_output=True, text=True, timeout=timeout_s, check=False, env=env)
        err = (res.stderr or res.stdout).strip()
        if res.returncode != 0 and not _is_hardware_block_error(err):
            if has_extra:
                res = subprocess.run(build_cmd(False, True), capture_output=True, text=True, timeout=timeout_s, check=False, env=env)
                err = (res.stderr or res.stdout).strip()
            if res.returncode != 0 and not _is_hardware_block_error(err):
                res = subprocess.run(build_cmd(False, False), capture_output=True, text=True, timeout=timeout_s, check=False, env=env)
                err = (res.stderr or res.stdout).strip()
    except subprocess.TimeoutExpired:
        return False, "Scanner timed out (backend did not respond)."
    if res.returncode == 0 and os.path.isfile(out_file) and os.path.getsize(out_file) >= 64:
        return True, ""
    return False, err or "Scanner failed (is the scanner powered on?)"


def _run_scanimage(
    out_file: str,
    dpi: str,
    mode: str,
    scan_fmt: str,
    paper: str,
    source: str,
    device: str,
    brightness: int = 0,
    contrast: int = 0,
    timeout_s: int = 45,
) -> tuple[bool, str]:
    dev, derr = _resolve_device(device)
    if not dev:
        return False, derr

    safe_dpi = dpi if str(dpi).isdigit() and 50 <= int(dpi) <= 2400 else "150"
    safe_mode = mode if mode and re.match(r"^[A-Za-z0-9 _-]+$", mode) else "Color"

    ok, err = _attempt_scan_on_device(dev, out_file, safe_dpi, safe_mode, scan_fmt, paper, source, brightness, contrast, timeout_s)
    if ok:
        return True, ""

    # Auto-failover if device ID became stale (e.g. airscan w0/w1 renumbered) or USB backend hit I/O lock
    if _is_open_error(err):
        for cand in _discover_scanners():
            alt = cand.get("device", "")
            if not alt or alt == dev:
                continue
            ok2, _err2 = _attempt_scan_on_device(alt, out_file, safe_dpi, safe_mode, scan_fmt, paper, source, brightness, contrast, timeout_s)
            if ok2:
                return True, ""

    low_err = err.lower()
    if "device busy" in low_err:
        err = f"{err} — Close other scanner apps (e.g. Document Scanner) or wait for the printer, then retry."
    elif "error during device i/o" in low_err:
        err = f"{err} — Close other scanner apps (e.g. Document Scanner) or switch to AirScan."
    return False, err


def scan_preview(mode: str = "Color", brightness: int = 0, contrast: int = 0, device: str = "") -> dict:
    if not shutil.which("scanimage"):
        return {"ok": False, "error": "scanimage not found (install sane-backends)"}
    prev_dir = _cache_subdir("preview")
    for old in glob.glob(os.path.join(prev_dir, "preview_*.jpg")):
        try:
            os.unlink(old)
        except OSError:
            pass
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S_%f")
    out_path = os.path.join(prev_dir, f"preview_{stamp}.jpg")
    ok, err = _run_scanimage(out_path, "75", mode, "jpeg", "full", "auto", device, brightness=brightness, contrast=contrast, timeout_s=25)
    if not ok:
        return {"ok": False, "error": err}
    return {"ok": True, "previewPath": out_path}


def scan_document(
    dpi: str,
    mode: str,
    fmt: str,
    paper: str = "full",
    source: str = "auto",
    device: str = "",
    brightness: int = 0,
    contrast: int = 0,
    ocr: bool = False,
    ocr_lang: str = "eng",
    compact: bool = False,
) -> dict:
    if not shutil.which("scanimage"):
        return {"ok": False, "error": "scanimage not found (install sane-backends)"}
    safe_fmt = fmt if fmt in ("pdf", "png", "jpeg", "tiff") else "pdf"
    out_dir = scans_dir()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")

    if safe_fmt == "pdf":
        with tempfile.NamedTemporaryFile(suffix=".jpg", prefix="inirprint_scan_", delete=False) as tf:
            tmp_jpg = tf.name
        try:
            ok, err = _run_scanimage(tmp_jpg, dpi, mode, "jpeg", paper, source, device, brightness=brightness, contrast=contrast)
            if not ok:
                return {"ok": False, "error": err}
            out_path = os.path.join(out_dir, f"scan_{stamp}.pdf")
            _, ocr_ok, comp_ok = build_pdf_from_jpegs([tmp_jpg], out_path, paper=paper, ocr=ocr, ocr_lang=ocr_lang, compact=compact)
            return {
                "ok": True,
                "path": out_path,
                "scansDir": out_dir,
                "ocrApplied": ocr_ok,
                "compressed": comp_ok,
                "message": f"Saved PDF to {out_path}",
            }
        finally:
            try:
                os.unlink(tmp_jpg)
            except OSError:
                pass

    ext = "jpg" if safe_fmt == "jpeg" else safe_fmt
    out_path = os.path.join(out_dir, f"scan_{stamp}.{ext}")
    ok, err = _run_scanimage(out_path, dpi, mode, safe_fmt, paper, source, device, brightness=brightness, contrast=contrast)
    if not ok:
        return {"ok": False, "error": err}
    return {"ok": True, "path": out_path, "scansDir": out_dir, "message": f"Saved to {out_path}"}


def scan_batch_page(
    dpi: str,
    mode: str,
    paper: str = "full",
    source: str = "auto",
    device: str = "",
    brightness: int = 0,
    contrast: int = 0,
) -> dict:
    if not shutil.which("scanimage"):
        return {"ok": False, "error": "scanimage not found (install sane-backends)"}
    batch_dir = _cache_subdir("scan_batch")
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S_%f")
    page_path = os.path.join(batch_dir, f"page_{stamp}.jpg")
    ok, err = _run_scanimage(page_path, dpi, mode, "jpeg", paper, source, device, brightness=brightness, contrast=contrast)
    if not ok:
        return {"ok": False, "error": err}
    return {"ok": True, "pagePath": page_path}


def combine_batch_pdf(
    page_paths: list[str],
    paper: str = "full",
    ocr: bool = False,
    ocr_lang: str = "eng",
    compact: bool = False,
) -> dict:
    valid = [p for p in page_paths if os.path.isfile(p)]
    if not valid:
        return {"ok": False, "error": "No scanned pages to combine"}
    out_dir = scans_dir()
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    out_path = os.path.join(out_dir, f"scan_multipage_{stamp}.pdf")
    try:
        _, ocr_ok, comp_ok = build_pdf_from_jpegs(valid, out_path, paper=paper, ocr=ocr, ocr_lang=ocr_lang, compact=compact)
    except Exception as exc:
        return {"ok": False, "error": str(exc)}
    for p in valid:
        try:
            os.unlink(p)
        except OSError:
            pass
    return {
        "ok": True,
        "path": out_path,
        "pageCount": len(valid),
        "ocrApplied": ocr_ok,
        "compressed": comp_ok,
        "scansDir": out_dir,
    }
