#!/usr/bin/env python3
import colorsys
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

DEFAULT_PALETTE = {
    "surface": "#121316",
    "on_surface": "#e3e2e6",
    "surface_container_high": "#282a2f",
    "primary": "#adc6ff",
    "on_primary": "#102f60",
    "secondary": "#bfc6dc",
    "tertiary": "#debcdf",
    "error": "#ffb4ab",
    "success": "#a6d39a",
    "outline_variant": "#44474f",
}


def hex_to_rgb(value: str) -> tuple[int, int, int]:
    h = value.strip().lstrip("#")
    if len(h) != 6:
        return (18, 19, 22)
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def rgb_to_hex(rgb: tuple[int, int, int]) -> str:
    r = max(0, min(255, int(round(rgb[0]))))
    g = max(0, min(255, int(round(rgb[1]))))
    b = max(0, min(255, int(round(rgb[2]))))
    return f"#{r:02x}{g:02x}{b:02x}"


def rel_luminance(rgb: tuple[int, int, int]) -> float:
    def ch(c: int) -> float:
        s = c / 255.0
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    r, g, b = ch(rgb[0]), ch(rgb[1]), ch(rgb[2])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast_ratio(c1: tuple[int, int, int], c2: tuple[int, int, int]) -> float:
    l1 = rel_luminance(c1)
    l2 = rel_luminance(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def hsv_to_rgb255(h: float, s: float, v: float) -> tuple[int, int, int]:
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0.0, min(1.0, s)), max(0.0, min(1.0, v)))
    return (int(round(r * 255)), int(round(g * 255)), int(round(b * 255)))


def ensure_contrast(
    fg: tuple[int, int, int], bg: tuple[int, int, int], min_ratio: float = 4.5
) -> tuple[int, int, int]:
    if contrast_ratio(fg, bg) >= min_ratio:
        return fg
    dark_bg = rel_luminance(bg) < 0.45
    h, s, v = colorsys.rgb_to_hsv(fg[0] / 255.0, fg[1] / 255.0, fg[2] / 255.0)
    for _ in range(28):
        if dark_bg:
            v = min(1.0, v + 0.04)
            if v >= 0.98:
                s = max(0.15, s - 0.05)
        else:
            v = max(0.08, v - 0.04)
            s = min(1.0, s + 0.03)
        cand = hsv_to_rgb255(h, s, v)
        if contrast_ratio(cand, bg) >= min_ratio:
            return cand
    return (242, 243, 248) if dark_bg else (22, 24, 30)


def pick_on_color(bg: tuple[int, int, int]) -> str:
    dark = (18, 20, 26)
    light = (246, 247, 251)
    return rgb_to_hex(dark if contrast_ratio(dark, bg) >= contrast_ratio(light, bg) else light)


def extract_palette_from_rgb(
    pixels: list[tuple[int, int, int]], base_palette: dict[str, str]
) -> dict[str, str]:
    merged = dict(DEFAULT_PALETTE)
    for k, v in base_palette.items():
        if isinstance(v, str) and v.startswith("#") and len(v.strip()) == 7:
            merged[k] = v.strip()

    base_surf = hex_to_rgb(merged["surface"])
    dark_mode = rel_luminance(base_surf) < 0.45

    buckets: dict[int, list[float]] = {}
    all_hues: list[tuple[float, float]] = []
    for r, g, b in pixels:
        h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        if s >= 0.12:
            all_hues.append((h, s))
        if s < 0.20 or v < 0.14 or v > 0.97:
            continue
        idx = int(h * 15) % 15
        weight = (s ** 1.3) * (0.4 + 0.6 * v)
        entry = buckets.setdefault(idx, [0.0, 0.0, 0.0, 0.0])
        entry[0] += weight
        entry[1] += h * weight
        entry[2] += s * weight
        entry[3] += v * weight

    if all_hues:
        dom_h = sum(h * s for h, s in all_hues) / sum(s for _, s in all_hues)
        dom_s = min(0.32, sum(s for _, s in all_hues) / len(all_hues))
    else:
        dom_h, dom_s = 0.62, 0.06

    if dark_mode:
        surf = hsv_to_rgb255(dom_h, dom_s, 0.11)
        surf_hi = hsv_to_rgb255(dom_h, min(0.36, dom_s + 0.04), 0.18)
        outv = hsv_to_rgb255(dom_h, min(0.35, dom_s + 0.05), 0.31)
        on_surf = (232, 234, 240)
    else:
        surf = hsv_to_rgb255(dom_h, min(0.12, dom_s * 0.4), 0.96)
        surf_hi = hsv_to_rgb255(dom_h, min(0.16, dom_s * 0.5), 0.90)
        outv = hsv_to_rgb255(dom_h, min(0.24, dom_s * 0.7), 0.75)
        on_surf = (24, 26, 32)

    ranked = sorted(buckets.items(), key=lambda kv: kv[1][0], reverse=True)
    chosen: list[tuple[float, float, float]] = []
    for idx, data in ranked:
        w, hs, ss, vs = data
        h_avg = hs / w
        s_avg = ss / w
        v_avg = vs / w
        if all(min(abs(h_avg - ch[0]), 1.0 - abs(h_avg - ch[0])) >= 0.08 for ch in chosen):
            chosen.append((h_avg, s_avg, v_avg))
        if len(chosen) >= 3:
            break

    if not chosen:
        p_h, p_s, p_v = colorsys.rgb_to_hsv(*[c / 255.0 for c in hex_to_rgb(merged["primary"])])
        chosen = [(p_h, p_s, p_v)]
    while len(chosen) < 3:
        prev_h, prev_s, prev_v = chosen[-1]
        chosen.append(((prev_h + 0.14) % 1.0, max(0.35, prev_s * 0.85), prev_v))

    accents: list[tuple[int, int, int]] = []
    for idx, (h_c, s_c, _) in enumerate(chosen):
        target_s = min(0.88, max(0.45, s_c)) if idx != 1 else min(0.65, max(0.32, s_c * 0.78))
        target_v = 0.84 if dark_mode else 0.46
        raw = hsv_to_rgb255(h_c, target_s, target_v)
        accents.append(ensure_contrast(raw, surf, 4.5 if idx == 0 else 3.6))

    merged["surface"] = rgb_to_hex(surf)
    merged["on_surface"] = rgb_to_hex(ensure_contrast(on_surf, surf, 7.0))
    merged["surface_container_high"] = rgb_to_hex(surf_hi)
    merged["primary"] = rgb_to_hex(accents[0])
    merged["on_primary"] = pick_on_color(accents[0])
    merged["secondary"] = rgb_to_hex(accents[1])
    merged["tertiary"] = rgb_to_hex(accents[2])
    merged["outline_variant"] = rgb_to_hex(outv)
    return merged


def _strip_ini_comment(raw: str) -> str:
    quote = ""
    out = []
    for ch in raw:
        if quote:
            if ch == quote:
                quote = ""
            out.append(ch)
        else:
            if ch in (chr(39), chr(34)):
                quote = ch
                out.append(ch)
            elif ch in ("#", ";"):
                break
            else:
                out.append(ch)
    return "".join(out).strip()


def parse_cava_colors(cava_config_path: Path) -> list[str]:
    if not cava_config_path.is_file():
        return []
    in_color = False
    gradient_on = False
    grad_map: dict[int, str] = {}
    foreground = ""
    hex_re = re.compile(r"#[0-9A-Fa-f]{6}")
    for raw in cava_config_path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = _strip_ini_comment(raw)
        if not line:
            continue
        if line.startswith("[") and line.endswith("]"):
            in_color = line[1:-1].strip().lower() == "color"
            continue
        if not in_color or "=" not in line:
            continue
        key, val = [p.strip() for p in line.split("=", 1)]
        if key == "gradient":
            gradient_on = val.strip("'\"").lower() in ("1", "true", "yes")
        elif key.startswith("gradient_color_"):
            suffix = key[len("gradient_color_"):]
            m = hex_re.search(val)
            if suffix.isdigit() and m:
                grad_map[int(suffix)] = m.group(0).lower()
        elif key == "foreground":
            m = hex_re.search(val)
            if m:
                foreground = m.group(0).lower()

    if gradient_on and grad_map:
        return [grad_map[k] for k in sorted(grad_map)]
    if foreground:
        return [foreground]
    return []


def load_json(path: Path) -> dict:
    try:
        if path.is_file():
            data = json.loads(path.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                return data
    except Exception:
        pass
    return {}


def get_cover_palette(palette_path: Path, cache_path: Path) -> dict[str, str]:
    base_palette = load_json(palette_path)
    fallback = dict(DEFAULT_PALETTE)
    for k, v in base_palette.items():
        if isinstance(v, str) and v.startswith("#") and len(v.strip()) == 7:
            fallback[k] = v.strip()

    if not shutil.which("rmpc") or not shutil.which("ffmpeg"):
        return fallback

    cache_path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_art = tempfile.mkstemp(prefix="rmpc-cover-", dir=str(cache_path.parent))
    os.close(fd)
    art_path = Path(tmp_art)
    try:
        res = subprocess.run(
            ["rmpc", "albumart", "-o", str(art_path)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=4,
            check=False,
        )
        if res.returncode != 0 or not art_path.is_file() or art_path.stat().st_size == 0:
            return fallback

        art_bytes = art_path.read_bytes()
        digest = f"{hashlib.sha256(art_bytes).hexdigest()}:{fallback.get(chr(39) + "surface" + chr(39), "")}"
        cached = load_json(cache_path)
        if cached.get("hash") == digest and isinstance(cached.get("palette"), dict):
            return cached["palette"]

        ff = subprocess.run(
            [
                "ffmpeg",
                "-v",
                "error",
                "-y",
                "-i",
                str(art_path),
                "-vf",
                "scale=16:16:flags=area",
                "-f",
                "rawvideo",
                "-pix_fmt",
                "rgb24",
                "-",
            ],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=4,
            check=False,
        )
        raw = ff.stdout
        if ff.returncode != 0 or len(raw) < 3:
            return fallback

        pixels = [(raw[i], raw[i + 1], raw[i + 2]) for i in range(0, len(raw) - 2, 3)]
        extracted = extract_palette_from_rgb(pixels, fallback)
        tmp_cache = cache_path.with_suffix(".tmp")
        tmp_cache.write_text(
            json.dumps({"hash": digest, "palette": extracted}, indent=2) + chr(10),
            encoding="utf-8",
        )
        tmp_cache.replace(cache_path)
        return extracted
    except Exception:
        return fallback
    finally:
        try:
            art_path.unlink(missing_ok=True)
        except Exception:
            pass


def main() -> int:
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "cover":
        pal = Path(sys.argv[2]) if len(sys.argv) > 2 else Path()
        cache = Path(sys.argv[3]) if len(sys.argv) > 3 else Path()
        print(json.dumps(get_cover_palette(pal, cache)))
        return 0
    if mode == "cava":
        cfg = Path(sys.argv[2]) if len(sys.argv) > 2 else Path()
        print(json.dumps(parse_cava_colors(cfg)))
        return 0
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
