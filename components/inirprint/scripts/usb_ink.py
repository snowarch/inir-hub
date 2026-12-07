#!/usr/bin/env python3
"""Optional stdlib-only USB & HPLIP ink/toner level reader (escputil / hp-levels / ink)."""

import glob
import re
import shutil
import subprocess

INK_COLOR_MAP = {
    "light cyan": "#6CCFF6",
    "light magenta": "#F49AC1",
    "photo black": "#2B2D35",
    "matte black": "#24262C",
    "tri-color": "#5C7CFA",
    "tricolor": "#5C7CFA",
    "cyan": "#00AEEF",
    "cian": "#00AEEF",
    "magenta": "#EC008C",
    "yellow": "#F5D000",
    "amarillo": "#F5D000",
    "gelb": "#F5D000",
    "jaune": "#F5D000",
    "black": "#1E2026",
    "negro": "#1E2026",
    "schwarz": "#1E2026",
    "noir": "#1E2026",
    "gray": "#8A8F99",
    "grey": "#8A8F99",
    "gris": "#8A8F99",
    "drum": "#6366F1",
    "tambor": "#6366F1",
    "imaging": "#6366F1",
    "opc": "#6366F1",
    "fuser": "#F97316",
    "belt": "#14B8A6",
    "waste": "#78716C",
    "toner": "#2B2D35",
    "color": "#5C7CFA",
}


def color_for_supply(name: str, colorant: str = "") -> str:
    for src in (colorant, name):
        low = (src or "").lower()
        for k, hx in INK_COLOR_MAP.items():
            if k in low:
                return hx
    return ""


def supply_kind_for_name(name: str, snmp_type: int = 0) -> str:
    if snmp_type in (4, 32):
        return "waste"
    if snmp_type in (3, 21):
        return "toner"
    if snmp_type in (9, 10, 15, 18, 20):
        return "maintenance"
    low = (name or "").lower()
    if any(k in low for k in ("waste", "residual", "almohadilla")):
        return "waste"
    if any(k in low for k in ("drum", "tambor", "imaging", "fuser", "belt", "opc", "maintenance")):
        return "maintenance"
    if "toner" in low or "tóner" in low:
        return "toner"
    return "ink"


def detect_maintenance_tools() -> dict:
    return {
        "headClean": bool(shutil.which("escputil") or shutil.which("hp-clean")),
        "headAlign": bool(shutil.which("hp-align")),
    }


def run_head_clean(brand: str, uri: str) -> dict:
    low_uri = (uri or "").lower()
    if (brand == "HP" or low_uri.startswith("hp:/")) and shutil.which("hp-clean"):
        cmd = ["hp-clean", "-g", "off"]
        if low_uri.startswith("hp:/"):
            cmd += ["-d", uri]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=45, check=False)
        ok = res.returncode == 0
        msg = (res.stdout or res.stderr).strip() or "HP printhead cleaning started"
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if brand == "Epson" and shutil.which("escputil"):
        devs = sorted(glob.glob("/dev/usb/lp*"))
        if not devs:
            return {"ok": False, "error": "No /dev/usb/lp* device found for Epson head cleaning (connect via USB)"}
        res = subprocess.run(["escputil", "-q", "-c", "-r", devs[0]], capture_output=True, text=True, timeout=30, check=False)
        ok = res.returncode == 0
        msg = (res.stdout or res.stderr).strip() or "Epson printhead cleaning started"
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    return {"ok": False, "error": "Install escputil (gutenprint) for Epson or hplip (hp-clean) for HP to run printhead cleaning"}


def run_head_align(brand: str, uri: str) -> dict:
    low_uri = (uri or "").lower()
    if (brand == "HP" or low_uri.startswith("hp:/")) and shutil.which("hp-align"):
        cmd = ["hp-align", "-g", "off"]
        if low_uri.startswith("hp:/"):
            cmd += ["-d", uri]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=45, check=False)
        ok = res.returncode == 0
        msg = (res.stdout or res.stderr).strip() or "HP printhead alignment started"
        return {"ok": ok, "message": msg, "error": "" if ok else msg}
    return {"ok": False, "error": "Hardware alignment requires hp-align (HPLIP) on HP printers"}


def detect_usb_ink_tool() -> str:
    for tool in ("escputil", "hp-levels", "ink"):
        if shutil.which(tool):
            return tool
    return ""


def parse_usb_ink_output(text: str) -> list[dict]:
    markers = []
    seen = set()
    for line in (text or "").splitlines():
        # Match "Black  82%" or "Black cartridge: 82%" or "Tri-color  [====] 60%"
        m = re.search(r"([A-Za-z][A-Za-z0-9 \-/]{1,26}?)[:\s]+(?:\[[^\]]*\]\s*)?(\d{1,3})\s*%", line)
        if not m:
            continue
        name = m.group(1).strip().rstrip(":").strip()
        if not name or name.lower() in ("ink", "level", "percent", "percent remaining"):
            continue
        if name.lower() in seen:
            continue
        seen.add(name.lower())
        lvl = max(0, min(100, int(m.group(2))))
        low = name.lower()
        color = ""
        for k, hx in INK_COLOR_MAP.items():
            if k in low:
                color = hx
                break
        markers.append({"name": name, "level": lvl, "lowLevel": 15, "color": color, "type": "ink"})
    return markers


def read_usb_ink_levels(brand: str, uri: str) -> list[dict]:
    low_uri = (uri or "").lower()
    is_usb = low_uri.startswith(("usb://", "hp:/usb", "cnijbe2://"))
    is_hp = brand == "HP" or low_uri.startswith("hp:/")

    if is_hp and shutil.which("hp-levels") and low_uri.startswith("hp:/"):
        try:
            res = subprocess.run(["hp-levels", "-g", "off", "-d", uri], capture_output=True, text=True, timeout=4, check=False)
            if res.returncode == 0:
                parsed = parse_usb_ink_output(res.stdout)
                if parsed:
                    return parsed
        except subprocess.TimeoutExpired:
            pass

    if is_usb and brand == "Epson" and shutil.which("escputil"):
        for dev in sorted(glob.glob("/dev/usb/lp*")):
            try:
                res = subprocess.run(["escputil", "-q", "-i", "-r", dev], capture_output=True, text=True, timeout=3, check=False)
                if res.returncode == 0:
                    parsed = parse_usb_ink_output(res.stdout)
                    if parsed:
                        return parsed
            except subprocess.TimeoutExpired:
                continue

    if shutil.which("ink") and (is_usb or low_uri.startswith("bjnp://")):
        proto = "bjnp" if low_uri.startswith("bjnp://") else "usb"
        try:
            res = subprocess.run(["ink", "-p", proto], capture_output=True, text=True, timeout=3, check=False)
            if res.returncode == 0:
                parsed = parse_usb_ink_output(res.stdout)
                if parsed:
                    return parsed
        except subprocess.TimeoutExpired:
            pass
    return []
