#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Fast one-shot LAN device discovery (SSDP/UPnP + optional Avahi mDNS) for iNiR Cast.

Discovers Smart TVs (LG webOS, Samsung Tizen, DLNA AVTransport, Roku, Sony),
Chromecast/Android TV, AirPlay, and VNC receivers on LAN with zero background polling.
"""

from __future__ import annotations

import json
import re
import shutil
import socket
import subprocess
import sys
import time
from urllib.parse import urlparse
import xml.etree.ElementTree as ET

from probe_displays import private_lan
from tv_drivers import list_paired_keys

SSDP_ADDR = ("239.255.255.250", 1900)
SSDP_TARGETS = (
    "urn:schemas-upnp-org:device:MediaRenderer:1",
    "urn:schemas-upnp-org:service:AVTransport:1",
    "urn:dial-multiscreen-org:service:dial:1",
    "ssdp:all",
)
PROTO_PRIORITY = {"webos": 5, "tizen": 5, "dlna": 4, "cast": 3, "browser": 2, "vnc": 1, "miracast": 1}


def _local_get_xml(location: str, sender: str, timeout: float = 0.45) -> tuple[str, str, str, bool]:
    """Reads a local LAN UPnP device XML over raw TCP socket (never touches internet)."""
    try:
        parsed = urlparse(location)
        host = parsed.hostname or ""
        port = parsed.port or 80
    except ValueError:
        return "", "", "", False
    if parsed.scheme != "http" or host != sender or not private_lan(host):
        return "", "", "", False
    path = parsed.path or "/"
    if parsed.query:
        path += "?" + parsed.query

    try:
        with socket.create_connection((host, port), timeout=timeout) as sock:
            sock.settimeout(timeout)
            req = f"GET {path} HTTP/1.0\r\nHost: {host}:{port}\r\nConnection: close\r\n\r\n"
            sock.sendall(req.encode("ascii", errors="ignore"))
            chunks: list[bytes] = []
            total = 0
            while total < 65536:
                block = sock.recv(4096)
                if not block:
                    break
                chunks.append(block)
                total += len(block)
        raw = b"".join(chunks)
        sep = raw.find(b"\r\n\r\n")
        body = raw[sep + 4 :] if sep >= 0 else raw
        root = ET.fromstring(body.decode("utf-8", errors="ignore"))
    except (OSError, ET.ParseError, ValueError):
        return "", "", "", False

    friendly, vendor, dtype, has_avt = "", "", "", False
    for elem in root.iter():
        tag = elem.tag.split("}")[-1]
        text = (elem.text or "").strip()
        if not text:
            continue
        if tag == "friendlyName" and not friendly:
            friendly = text
        elif tag == "manufacturer" and not vendor:
            vendor = text
        elif tag == "deviceType" and not dtype:
            dtype = text
        elif tag == "serviceType" and "avtransport:1" in text.lower():
            has_avt = True
    return friendly, vendor, dtype, has_avt


def _detect_brand(blob: str, vendor: str) -> str:
    for key, label in (
        ("webos", "LG"), ("lg electronics", "LG"), ("samsung", "Samsung"), ("tizen", "Samsung"),
        ("sony", "Sony"), ("bravia", "Sony"), ("hisense", "Hisense"), ("tcl", "TCL"),
        ("panasonic", "Panasonic"), ("roku", "Roku"), ("philips", "Philips"), ("google", "Google"),
    ):
        if key in blob:
            return label
    return vendor.strip()


def classify_ssdp(name: str, vendor: str, server: str, st: str, dtype: str, has_avt: bool) -> tuple[str, str, str, list[str]]:
    blob = " ".join((name, vendor, server, st, dtype)).lower()
    brand = _detect_brand(blob, vendor)
    protocols: list[str] = []
    proto = ""

    if "webos" in blob or "lg electronics" in blob:
        proto = "webos"
        protocols.append("webOS")
    elif "samsung" in blob or "tizen" in blob:
        proto = "tizen"
        protocols.append("Tizen")
    if has_avt or "mediarenderer" in blob or "dlna" in blob or "avtransport" in blob:
        protocols.append("DLNA")
        if not proto:
            proto = "dlna"
    if "googlecast" in blob or "chromecast" in blob:
        protocols.append("Chromecast")
        if not proto:
            proto = "cast" if (shutil.which("catt") or shutil.which("go-chromecast")) else "browser"
    if any(k in blob for k in ("roku", "bravia", "sony", "hisense", "tcl", "panasonic", "smarttv", "dial-multiscreen")):
        if "Smart TV" not in protocols:
            protocols.append("Smart TV")
        if not proto:
            proto = "browser"

    if not proto:
        return "", "", "", []
    kind = "cast" if ("Chromecast" in protocols and proto == "cast") else "tv"
    return kind, brand, proto, protocols


def scan_ssdp(deadline_sec: float = 1.1) -> list[dict[str, object]]:
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
    except OSError:
        pass
    sock.settimeout(0.2)

    for st in SSDP_TARGETS:
        msg = (
            "M-SEARCH * HTTP/1.1\r\n"
            "HOST: 239.255.255.250:1900\r\n"
            "MAN: \"ssdp:discover\"\r\n"
            "MX: 1\r\n"
            f"ST: {st}\r\n\r\n"
        ).encode("ascii")
        try:
            sock.sendto(msg, SSDP_ADDR)
        except OSError:
            pass

    seen_locations: dict[str, tuple[str, str, str]] = {}
    end_time = time.monotonic() + deadline_sec
    while time.monotonic() < end_time:
        try:
            data, addr = sock.recvfrom(4096)
        except socket.timeout:
            continue
        except OSError:
            break
        ip = addr[0]
        if not private_lan(ip):
            continue
        headers: dict[str, str] = {}
        for line in data.decode("utf-8", errors="ignore").splitlines()[1:]:
            if ":" in line:
                k, v = line.split(":", 1)
                headers[k.strip().lower()] = v.strip()
        loc = headers.get("location", "")
        if loc and loc not in seen_locations:
            seen_locations[loc] = (ip, headers.get("server", ""), headers.get("st", ""))
    sock.close()

    results: list[dict[str, object]] = []
    for loc, (ip, server, st) in list(seen_locations.items())[:12]:
        friendly, vendor, dtype, has_avt = _local_get_xml(loc, ip)
        kind, brand, proto, protocols = classify_ssdp(friendly, vendor, server, st, dtype, has_avt)
        if not proto:
            continue
        results.append({
            "ip": ip,
            "name": friendly or vendor or f"Smart TV ({ip})",
            "brand": brand,
            "protocol": proto,
            "location": loc if has_avt else "",
            "kind": kind,
            "protocols": protocols,
        })
    return results


def _unescape_avahi(text: str) -> str:
    return re.sub(r"\\(\d{3})", lambda m: chr(int(m.group(1))), text)


def scan_mdns(timeout_sec: float = 1.4) -> list[dict[str, object]]:
    if not shutil.which("avahi-browse"):
        return []
    try:
        proc = subprocess.run(
            ["avahi-browse", "-a", "-t", "-p", "-r"],
            capture_output=True,
            text=True,
            timeout=timeout_sec,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return []
    if proc.returncode != 0 or not proc.stdout:
        return []

    has_cast_cli = bool(shutil.which("catt") or shutil.which("go-chromecast"))
    svc_map = {
        "_googlecast._tcp": ("cast", "Chromecast", "cast" if has_cast_cli else "browser"),
        "_airplay._tcp": ("tv", "AirPlay", "browser"),
        "_rfb._tcp": ("computer", "VNC", "vnc"),
        "_miracast._tcp": ("tv", "Miracast", "miracast"),
    }
    found: list[dict[str, object]] = []
    for line in proc.stdout.splitlines():
        if not line.startswith("="):
            continue
        parts = line.split(";")
        if len(parts) < 9:
            continue
        proto_ver, raw_name, svc_type, ip = parts[2], parts[3], parts[4], parts[7]
        if proto_ver != "IPv4" or svc_type not in svc_map or not private_lan(ip):
            continue
        kind, label, proto = svc_map[svc_type]
        name = _unescape_avahi(raw_name).strip()
        txt_blob = parts[9] if len(parts) > 9 else ""
        fn_match = re.search(r'"fn=([^"]+)"', txt_blob)
        md_match = re.search(r'"md=([^"]+)"', txt_blob)
        friendly = fn_match.group(1).strip() if fn_match else name
        vendor = md_match.group(1).strip() if md_match else ""
        found.append({
            "ip": ip,
            "name": friendly or ip,
            "brand": _detect_brand((friendly + " " + vendor).lower(), vendor),
            "protocol": proto,
            "location": "",
            "kind": kind,
            "protocols": [label],
        })
    return found


def merge_devices(items: list[dict[str, object]], paired_keys: set[tuple[str, str]] | None = None) -> list[dict[str, object]]:
    paired_set = paired_keys if paired_keys is not None else set(list_paired_keys())
    by_ip: dict[str, dict[str, object]] = {}
    for item in items:
        ip = str(item.get("ip", "")).strip()
        if not ip:
            continue
        proto = str(item.get("protocol", "browser"))
        loc = str(item.get("location", ""))
        if ip not in by_ip:
            by_ip[ip] = {
                "id": ip,
                "ip": ip,
                "name": str(item.get("name", ip)),
                "brand": str(item.get("brand", "")),
                "protocol": proto,
                "location": loc,
                "paired": (proto, ip) in paired_set,
                "kind": str(item.get("kind", "device")),
                "protocols": list(item.get("protocols", [])),
            }
            continue
        cur = by_ip[ip]
        existing_protos = list(cur["protocols"])
        for p in item.get("protocols", []):
            if p not in existing_protos:
                existing_protos.append(p)
        cur["protocols"] = existing_protos
        if PROTO_PRIORITY.get(proto, 0) > PROTO_PRIORITY.get(str(cur["protocol"]), 0):
            cur["protocol"] = proto
        if not cur["location"] and loc:
            cur["location"] = loc
        if not cur["brand"] and item.get("brand"):
            cur["brand"] = str(item["brand"])
        if cur["name"] == ip and item.get("name"):
            cur["name"] = str(item["name"])
        if cur["kind"] != "tv" and item.get("kind") == "tv":
            cur["kind"] = "tv"
        cur["paired"] = (str(cur["protocol"]), ip) in paired_set

    return sorted(by_ip.values(), key=lambda d: (str(d["name"]).lower(), str(d["ip"])))


def main() -> int:
    discovered = scan_ssdp(deadline_sec=1.1) + scan_mdns(timeout_sec=1.4)
    devices = merge_devices(discovered)
    sys.stdout.write(json.dumps({"devices": devices}, separators=(",", ":")) + "\n")
    sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
