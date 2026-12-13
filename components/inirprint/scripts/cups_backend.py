#!/usr/bin/env python3
"""Stdlib-only CUPS / IPP / PolicyKit backend for iNiRPrint."""

import json
import os
import re
import shutil
import struct
import subprocess
import sys
from urllib.parse import urlparse

from connectivity import (
    check_printer_connected,
    discover_lpinfo_devices,
    discover_unprivileged_usb_devices,
    list_sysfs_usb_devices,
)
from driver_advisor import detect_brand_name, detect_distro, detect_usb_printers_lsusb, optional_tools_hints, recommend_drivers
from ipp_client import (
    OP_CUPS_GET_CLASSES,
    OP_CUPS_GET_DEFAULT,
    OP_CUPS_GET_PPDS,
    OP_CUPS_GET_PRINTERS,
    OP_GET_JOBS,
    ipp_request,
)
from network_ink import read_network_telemetry
from pk_admin import handle_action, has_pk_helper
from printer_alerts import build_printer_alerts, is_benign_state_message
from scan_ink_helpers import detect_ocr_info, detect_pdf_compressor, detect_usb_ink_tool, read_usb_ink_levels, scans_dir
from usb_ink import detect_maintenance_tools

PRINTER_STATES = {3: "idle", 4: "processing", 5: "stopped"}
JOB_STATES = {3: "pending", 4: "held", 5: "processing", 6: "stopped", 7: "canceled", 8: "aborted", 9: "completed"}

FRIENDLY_VALUES = {
    "COLOR": "Color", "MONO": "Monochrome", "GRAY": "Grayscale", "RGB": "Color",
    "CMYK": "Color (CMYK)", "KGray": "Grayscale", "Gray": "Grayscale",
    "color": "Color", "monochrome": "Grayscale", "one-sided": "1-Sided",
    "two-sided-long-edge": "Duplex (Long)", "two-sided-short-edge": "Duplex (Short)",
    "FastDraft": "Fast Draft", "PLAIN_NORMAL": "Plain (Normal)", "PLAIN_HIGH": "Plain (High)",
    "SFINE_NORMAL": "Fine (Normal)", "SFINE_HIGH": "Fine (High)",
    "PMMATT_NORMAL": "Matte (Normal)", "PMMATT_HIGH": "Matte (High)",
    "PMPHOTO_DRAFT": "Photo (Draft)", "PMPHOTO_NORMAL": "Photo (Normal)", "PMPHOTO_HIGH": "Photo (High)",
    "PSGLOS_DRAFT": "Glossy (Draft)", "PSGLOS_NORMAL": "Glossy (Normal)", "PSGLOS_HIGH": "Glossy (High)",
    "ENV_NORMAL": "Envelope (Normal)", "ENV_HIGH": "Envelope (High)",
    "None": "Off", "DuplexNoTumble": "Long Edge", "DuplexTumble": "Short Edge",
    "4X6FULL": "4x6 Photo", "T4X6FULL": "4x6 Borderless", "Postcard": "Postcard", "ENV10": "Envelope #10",
}

NUMERIC_KEYS = {"Brightness", "Contrast", "Saturation", "Cyan", "Magenta", "Yellow", "Gamma"}
PAPER_KEYS = {"PageSize", "media", "InputSlot", "Duplex", "sides", "MediaSource", "media-source", "PageRegion", "BRDuplex", "KMDuplex"}
QUALITY_KEYS = {
    "MediaType", "media-type", "BRMediaType",
    "Ink", "ColorModel", "print-color-mode", "BRMonoColor", "CNGrayscale", "StpColorModel", "ColorMode", "Grayscale",
    "PrintQuality", "print-quality", "OutputMode", "Resolution", "BRResolution", "CNQuality", "StpQuality",
    "TonerSaveMode", "TonerSave", "EconoMode",
}


def _as_list(val) -> list:
    if val is None:
        return []
    return val if isinstance(val, list) else [val]


def _connection_kind(uri: str) -> str:
    low = (uri or "").lower()
    if low.startswith(("usb://", "hp:/usb", "hpfax:/usb", "cnijbe2://")):
        return "usb"
    if low.startswith(("dnssd://", "ipp://", "ipps://", "http://", "https://", "socket://", "lpd://", "smb://", "hp:/net", "bjnp://", "mfnp://")):
        return "network"
    if low.startswith(("cups-pdf:", "file:", "cups-brf:")):
        return "virtual"
    return "local"


def _detect_brand(make_model: str, info: str, uri: str) -> str:
    brand = detect_brand_name(f"{make_model} {info} {uri}")
    return "CUPS" if brand == "Generic" else brand


def _extract_markers(grp: dict) -> list[dict]:
    names = _as_list(grp.get("marker-names"))
    levels = _as_list(grp.get("marker-levels"))
    colors = _as_list(grp.get("marker-colors"))
    lows = _as_list(grp.get("marker-low-levels"))
    types = _as_list(grp.get("marker-types"))
    markers = []
    for idx, name in enumerate(names):
        if not name:
            continue
        lvl = int(levels[idx]) if idx < len(levels) and isinstance(levels[idx], int) else -1
        if lvl != -3 and (lvl < 0 or lvl > 100):
            continue
        col = str(colors[idx]) if idx < len(colors) and colors[idx] else ""
        low = int(lows[idx]) if idx < len(lows) and isinstance(lows[idx], int) else 15
        mtype = str(types[idx]) if idx < len(types) and types[idx] else "ink"
        markers.append({"name": str(name), "level": lvl, "status": "ok" if lvl == -3 else "", "lowLevel": low, "color": col, "type": mtype})
    return markers


def _printer_from_uri(uri: str) -> str:
    if not uri:
        return ""
    parts = [p for p in urlparse(uri).path.split("/") if p]
    return parts[-1] if parts else ""


def _detect_scanner_app() -> str:
    for app in ("simple-scan", "epsonscan2", "skanpage", "skanlite", "xsane"):
        if shutil.which(app):
            return app
    return ""


def cmd_probe(host: str, port: int) -> dict:
    base_attrs = [
        (0x47, "attributes-charset", b"utf-8"),
        (0x48, "attributes-natural-language", b"en"),
    ]
    distro = detect_distro()
    ocr_info = detect_ocr_info()
    maint = detect_maintenance_tools()
    health = {
        "cupsRunning": False,
        "cupsPkHelper": has_pk_helper(),
        "avahiAvailable": bool(shutil.which("avahi-browse") or shutil.which("ippfind")),
        "scanimageAvailable": bool(shutil.which("scanimage")),
        "scannerApp": _detect_scanner_app(),
        "scansDir": scans_dir(),
        "usbInkTool": detect_usb_ink_tool(),
        "headCleanAvailable": maint["headClean"],
        "headAlignAvailable": maint["headAlign"],
        "ocrAvailable": ocr_info["available"],
        "ocrLangs": ocr_info["langs"],
        "pdfCompressAvailable": bool(detect_pdf_compressor()),
        "notifyAvailable": bool(shutil.which("notify-send")),
        "distroFamily": distro["family"],
        "distroPretty": distro["pretty"],
        "optionalHints": optional_tools_hints(distro["family"]),
        "wlPasteAvailable": bool(shutil.which("wl-paste")),
        "lpAvailable": bool(shutil.which("lp")),
        "lpmoveAvailable": bool(shutil.which("lpmove")),
        "host": host or "localhost",
        "port": port,
    }

    default_name = ""
    try:
        _st, d_groups = ipp_request(OP_CUPS_GET_DEFAULT, base_attrs, host=host, port=port)
        health["cupsRunning"] = True
        for grp in d_groups:
            if grp.get("_group") == 0x04 and grp.get("printer-name"):
                default_name = str(grp["printer-name"])
                break
    except Exception as exc:
        return {"ok": False, "error": str(exc), "health": health, "printers": [], "activeJobs": [], "completedJobs": []}

    printers = []
    sysfs_usb = list_sysfs_usb_devices()
    try:
        _st, p_groups = ipp_request(OP_CUPS_GET_PRINTERS, base_attrs, host=host, port=port)
        for grp in p_groups:
            if grp.get("_group") != 0x04 or not grp.get("printer-name"):
                continue
            name = str(grp["printer-name"])
            uri = str(grp.get("device-uri") or "")
            info = str(grp.get("printer-info") or name)
            make_model = str(grp.get("printer-make-and-model") or "")
            state_code = int(grp.get("printer-state") or 3)
            reasons = [str(r) for r in _as_list(grp.get("printer-state-reasons")) if r and str(r) != "none"]
            sheets = _as_list(grp.get("job-sheets-default"))
            allowed = [str(u) for u in _as_list(grp.get("requesting-user-name-allowed")) if u]
            denied = [str(u) for u in _as_list(grp.get("requesting-user-name-denied")) if u]
            brand = _detect_brand(make_model, info, uri)
            conn_kind = _connection_kind(uri)
            raw_msg = str(grp.get("printer-state-message") or "")
            p_msg = "" if is_benign_state_message(raw_msg) else raw_msg
            net_markers, snmp_reasons, lan_host, page_count = read_network_telemetry(brand, uri, f"{info} {make_model} {name}")
            connected = check_printer_connected(
                uri,
                conn_kind,
                reasons,
                p_msg,
                make_model=f"{info} {make_model}",
                lan_host=lan_host,
                sysfs_devices=sysfs_usb,
            )
            markers = _extract_markers(grp) if connected else []
            ink_src = "ipp" if markers else ""
            if not markers and connected and conn_kind == "usb":
                markers = read_usb_ink_levels(brand, uri)
                if markers:
                    ink_src = "usb"
            if not markers and net_markers:
                markers = net_markers
                ink_src = "snmp"
            if snmp_reasons:
                reasons = list(dict.fromkeys(reasons + snmp_reasons))
            p_state = PRINTER_STATES.get(state_code, "idle")
            printers.append(
                {
                    "name": name, "info": info, "brand": brand,
                    "location": str(grp.get("printer-location") or ""),
                    "makeModel": make_model, "uri": uri,
                    "webUrl": f"http://{lan_host}/" if lan_host else "",
                    "inkSource": ink_src, "pageCount": page_count,
                    "connectionKind": conn_kind, "connected": connected,
                    "state": p_state, "stateCode": state_code,
                    "stateMessage": p_msg, "stateReasons": reasons,
                    "alerts": build_printer_alerts(p_state, reasons, markers, p_msg, connected=connected),
                    "errorPolicy": str(grp.get("printer-error-policy") or "stop-printer"),
                    "bannerStart": str(sheets[0]) if len(sheets) > 0 else "none",
                    "bannerEnd": str(sheets[1]) if len(sheets) > 1 else "none",
                    "usersAllowed": allowed, "usersDenied": denied,
                    "acceptingJobs": bool(grp.get("printer-is-accepting-jobs", True)),
                    "shared": bool(grp.get("printer-is-shared", False)),
                    "isDefault": name == default_name, "markers": markers,
                }
            )
    except Exception as exc:
        return {"ok": False, "error": str(exc), "health": health, "printers": [], "activeJobs": [], "completedJobs": []}

    def fetch_jobs(which: str, limit: int) -> list[dict]:
        uri = f"ipp://{host or 'localhost'}:{port}/"
        req_job_attrs = [
            "job-id",
            "job-name",
            "job-printer-uri",
            "job-originating-user-name",
            "job-state",
            "job-k-octets",
            "job-media-sheets-completed",
            "time-at-creation",
            "time-at-completed",
        ]
        attrs = base_attrs + [
            (0x45, "printer-uri", uri.encode("utf-8")),
            (0x44, "which-jobs", which.encode("utf-8")),
            (0x21, "limit", struct.pack(">i", limit)),
        ]
        for idx, ra in enumerate(req_job_attrs):
            attrs.append((0x44, "requested-attributes" if idx == 0 else "", ra.encode("utf-8")))
        try:
            _st, j_groups = ipp_request(OP_GET_JOBS, attrs, host=host, port=port)
        except Exception:
            return []
        jobs = []
        for grp in j_groups:
            if grp.get("_group") != 0x02 or not grp.get("job-id"):
                continue
            jstate = int(grp.get("job-state") or 3)
            jobs.append(
                {
                    "id": int(grp["job-id"]),
                    "name": str(grp.get("job-name") or f"Job #{grp['job-id']}"),
                    "printer": _printer_from_uri(str(grp.get("job-printer-uri") or "")),
                    "user": str(grp.get("job-originating-user-name") or ""),
                    "state": JOB_STATES.get(jstate, "pending"),
                    "stateCode": jstate,
                    "sizeKb": int(grp.get("job-k-octets") or 0),
                    "pagesCompleted": int(grp.get("job-media-sheets-completed") or 0),
                    "createdAt": int(grp.get("time-at-creation") or 0),
                    "completedAt": int(grp.get("time-at-completed") or 0),
                }
            )
        jobs.sort(key=lambda j: j["id"], reverse=True)
        return jobs

    classes = []
    try:
        _st, c_groups = ipp_request(OP_CUPS_GET_CLASSES, base_attrs, host=host, port=port)
        for grp in c_groups:
            if grp.get("_group") != 0x04 or not grp.get("printer-name"):
                continue
            members = [str(m) for m in _as_list(grp.get("member-names")) if m]
            classes.append(
                {
                    "name": str(grp["printer-name"]),
                    "info": str(grp.get("printer-info") or grp["printer-name"]),
                    "members": members,
                    "state": PRINTER_STATES.get(int(grp.get("printer-state") or 3), "idle"),
                }
            )
    except Exception:
        pass

    printers.sort(key=lambda p: (not p["isDefault"], p["name"].lower()))
    return {
        "ok": True,
        "health": health,
        "defaultPrinter": default_name,
        "printers": printers,
        "classes": classes,
        "activeJobs": fetch_jobs("not-completed", 30),
        "completedJobs": fetch_jobs("completed", 20),
    }


def _option_category(key: str) -> str:
    if key in PAPER_KEYS:
        return "paper"
    if key in QUALITY_KEYS:
        return "quality"
    if key in NUMERIC_KEYS:
        return "color"
    return "other"


def _friendly_val(val: str) -> str:
    if val in FRIENDLY_VALUES:
        return FRIENDLY_VALUES[val]
    return val.replace("_", " ").title() if "_" in val else val


def parse_lpoptions_output(text: str) -> list[dict]:
    priority = [
        "PageSize",
        "MediaType",
        "Ink",
        "ColorModel",
        "Duplex",
        "PrintQuality",
        "OutputMode",
        "Resolution",
        "InputSlot",
    ]
    options = []
    for line in text.splitlines():
        if ":" not in line:
            continue
        left, right = line.split(":", 1)
        key, label = (left.split("/", 1) if "/" in left else (left, left))
        key, label = key.strip(), label.strip()
        tokens = right.strip().split()
        if not key or not tokens:
            continue
        current = ""
        raw_values = []
        for tok in tokens:
            clean = tok[1:] if tok.startswith("*") else tok
            if tok.startswith("*"):
                current = clean
            raw_values.append(clean)
        cur = current or raw_values[0]
        is_num = key in NUMERIC_KEYS and all(re.match(r"^-?\d+$", v) for v in raw_values)
        min_v = int(raw_values[0]) if is_num else 0
        max_v = int(raw_values[-1]) if is_num else 0
        if is_num and min_v > max_v:
            min_v, max_v = max_v, min_v
        options.append(
            {
                "key": key,
                "label": label,
                "category": _option_category(key),
                "isNumeric": is_num,
                "minVal": min_v,
                "maxVal": max_v,
                "current": cur,
                "currentLabel": _friendly_val(cur),
                "values": raw_values if not is_num else [],
                "valueLabels": [_friendly_val(v) for v in raw_values] if not is_num else [],
            }
        )

    options.sort(key=lambda opt: (priority.index(opt["key"]) if opt["key"] in priority else len(priority), opt["label"].lower()))
    return options


def cmd_options(printer: str) -> dict:
    if not shutil.which("lpoptions"):
        return {"ok": False, "error": "lpoptions not found (install cups)"}
    env = dict(os.environ, LC_ALL="C")
    res = subprocess.run(["lpoptions", "-p", printer, "-l"], capture_output=True, text=True, env=env, timeout=5)
    if res.returncode != 0:
        return {"ok": False, "error": res.stderr.strip() or "Failed to read printer options"}
    return {"ok": True, "printer": printer, "options": parse_lpoptions_output(res.stdout)}


def _parse_busctl_devices(stdout: str) -> list[dict]:
    pairs = re.findall(r'"([^"]+)"\s+"((?:\\.|[^"\\])*)"', stdout)
    grouped: dict[str, dict] = {}
    for k, v in pairs:
        v = v.replace('\\"', '"').replace("\\\\", "\\")
        m = re.match(r"^([^:]+):(\d+)$", k)
        if not m:
            continue
        grouped.setdefault(m.group(2), {})[m.group(1)] = v
    devices = []
    for idx in sorted(grouped, key=int):
        d = grouped[idx]
        uri = d.get("device-uri", "")
        if not uri or ("//" not in uri and not uri.startswith("hp:")):
            continue
        devices.append(
            {
                "uri": uri,
                "makeModel": d.get("device-make-and-model", "") or d.get("device-info", "") or uri,
                "info": d.get("device-info", ""),
                "deviceClass": d.get("device-class", ""),
                "connectionKind": _connection_kind(uri),
            }
        )
    return devices


def _all_ppds(host: str, port: int) -> list[dict]:
    base_attrs = [
        (0x47, "attributes-charset", b"utf-8"),
        (0x48, "attributes-natural-language", b"en"),
    ]
    out = []
    try:
        _st, groups = ipp_request(OP_CUPS_GET_PPDS, base_attrs, host=host, port=port, timeout=6.0)
        for grp in groups:
            if grp.get("_group") != 0x04 or not grp.get("ppd-name"):
                continue
            out.append(
                {
                    "ppd": str(grp["ppd-name"]),
                    "makeModel": str(grp.get("ppd-make-and-model") or grp["ppd-name"]),
                    "make": str(grp.get("ppd-make") or ""),
                }
            )
    except Exception:
        pass
    return out


def cmd_discover() -> dict:
    """Discover USB & network printers without triggering PolicyKit authentication prompts."""
    devices: list[dict] = []
    seen: set[str] = set()
    for dev in discover_lpinfo_devices(_connection_kind) + discover_unprivileged_usb_devices():
        if dev["uri"] not in seen:
            seen.add(dev["uri"])
            devices.append(dev)

    if shutil.which("ippfind"):
        res = subprocess.run(["ippfind", "-T", "2", "--print"], capture_output=True, text=True, timeout=5, check=False)
        for line in res.stdout.splitlines():
            uri = line.strip()
            if uri and uri not in seen:
                seen.add(uri)
                devices.append(
                    {
                        "uri": uri,
                        "makeModel": urlparse(uri).hostname or uri,
                        "info": "IPP Everywhere / AirPrint",
                        "deviceClass": "network",
                        "connectionKind": "network",
                    }
                )

    if shutil.which("avahi-browse"):
        for svc, scheme in (("_ipp._tcp", "ipp"), ("_pdl-datastream._tcp", "socket")):
            res = subprocess.run(
                ["avahi-browse", "-t", "-r", "-p", svc],
                capture_output=True,
                text=True,
                timeout=3,
                check=False,
            )
            for line in res.stdout.splitlines():
                if not line.startswith("="):
                    continue
                parts = line.split(";")
                if len(parts) < 9:
                    continue
                name, host_ip, port = parts[3], parts[7], parts[8]
                if not host_ip:
                    continue
                uri = f"ipp://{host_ip}:{port}/ipp/print" if scheme == "ipp" else f"socket://{host_ip}:{port}"
                if uri not in seen:
                    seen.add(uri)
                    devices.append(
                        {
                            "uri": uri,
                            "makeModel": name.replace("\\032", " "),
                            "info": f"mDNS {scheme.upper()} ({host_ip}:{port})",
                            "deviceClass": "network",
                            "connectionKind": "network",
                        }
                    )

    if not any(d.get("connectionKind") == "usb" for d in devices):
        for usb_dev in detect_usb_printers_lsusb():
            devices.append(usb_dev)

    return {"ok": True, "devices": devices}


def cmd_drivers(query: str, host: str, port: int) -> dict:
    drivers = [{"ppd": "everywhere", "makeModel": "IPP Everywhere (Driverless / Recommended)", "make": "Generic"}]
    q = query.strip().lower()
    for entry in _all_ppds(host, port):
        if q and q not in entry["makeModel"].lower() and q not in entry["ppd"].lower() and q not in entry["make"].lower():
            continue
        drivers.append(entry)
        if len(drivers) >= 60:
            break
    return {"ok": True, "drivers": drivers}


def cmd_advise(model_text: str, uri: str, host: str, port: int) -> dict:
    return recommend_drivers(model_text, uri, _all_ppds(host, port))


def _printer_meta_for_pdf(printer_name: str, host: str, port: int) -> dict:
    probe = cmd_probe(host, port)
    printers = probe.get("printers") or []
    match = next((p for p in printers if p.get("name") == printer_name), None) if printer_name else None
    if not match and printers:
        match = printers[0]
    info = dict(match) if match else {"name": printer_name or "iNiR Virtual / CUPS", "state": "idle"}
    info["host"] = f"{host or 'localhost'}:{port}"
    if info.get("name") and match:
        opts = cmd_options(info["name"])
        om = {o["key"]: o.get("currentLabel") or o["current"] for o in opts.get("options", [])}
        parts = [v for v in (om.get("PageSize"), om.get("Ink") or om.get("ColorModel"), om.get("MediaType")) if v]
        if parts:
            info["preset"] = " • ".join(parts)
    return info


def main() -> int:
    argv = sys.argv[1:]
    host, port, filtered, i = "", 631, [], 0
    while i < len(argv):
        if argv[i] == "--host" and i + 1 < len(argv):
            host = argv[i + 1]
            i += 2
        elif argv[i] == "--port" and i + 1 < len(argv):
            try:
                port = int(argv[i + 1])
            except ValueError:
                port = 631
            i += 2
        else:
            filtered.append(argv[i])
            i += 1

    if not filtered:
        print(json.dumps({"ok": False, "error": "Missing subcommand"}))
        return 1

    if host or port != 631:
        os.environ["CUPS_SERVER"] = f"{host or 'localhost'}:{port}"

    cmd, rest = filtered[0], filtered[1:]
    if cmd == "probe":
        out = cmd_probe(host, port)
    elif cmd == "options" and rest:
        out = cmd_options(rest[0])
    elif cmd == "discover":
        out = cmd_discover()
    elif cmd == "drivers":
        out = cmd_drivers(rest[0] if rest else "", host, port)
    elif cmd == "advise":
        out = cmd_advise(rest[0] if rest else "", rest[1] if len(rest) > 1 else "", host, port)
    elif cmd == "action" and rest:
        out = handle_action(rest[0], rest[1:], lambda pname: _printer_meta_for_pdf(pname, host, port))
    else:
        out = {"ok": False, "error": f"Invalid arguments for {cmd}"}

    print(json.dumps(out, ensure_ascii=False))
    return 0 if out.get("ok") else 1


if __name__ == "__main__":
    sys.exit(main())
