#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Fast one-shot LAN device discovery (SSDP/UPnP + optional Avahi mDNS) for iNiR Cast.

Discovers Smart TVs (Samsung Tizen, LG webOS, Roku, Sony, DLNA), Chromecast/Android TV,
AirPlay, and VNC receivers on the local network in ~2 seconds with zero background polling.
"""

from __future__ import annotations

import ipaddress
import json
import re
import shutil
import socket
import subprocess
import sys
import time
from urllib.parse import urlparse
import xml.etree.ElementTree as ET


SSDP_ADDR = ("239.255.255.250", 1900)
SSDP_TARGETS = (
    "urn:schemas-upnp-org:device:MediaRenderer:1",
    "urn:dial-multiscreen-org:service:dial:1",
    "ssdp:all",
)


def _is_private_lan(ip_str: str) -> bool:
    try:
        ip_obj = ipaddress.ip_address(ip_str)
        return ip_obj.version == 4 and ip_obj.is_private and not ip_obj.is_loopback
    except ValueError:
        return False


def _local_get_xml(location: str, timeout: float = 0.45) -> tuple[str, str, str]:
    """Reads a local LAN UPnP device XML over raw TCP socket (never touches internet)."""
    parsed = urlparse(location)
    host = parsed.hostname or ""
    if not _is_private_lan(host):
        return "", "", ""
    port = parsed.port or 80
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
            while total < 49152:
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
        return "", "", ""

    friendly = ""
    vendor = ""
    dtype = ""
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
    return friendly, vendor, dtype


def _classify_ssdp(name: str, vendor: str, server: str, st: str, dtype: str) -> tuple[str, list[str]]:
    blob = " ".join((name, vendor, server, st, dtype)).lower()
    protocols: list[str] = []
    if any(k in blob for k in ("samsung", "tizen", "webos", "lg electronics", "roku", "bravia", "sony", "smarttv", "dial-multiscreen")):
        protocols.append("Smart TV")
    if "mediarenderer" in blob or "dlna" in blob or "avtransport" in blob:
        protocols.append("DLNA")
    if "googlecast" in blob or "chromecast" in blob:
        protocols.append("Chromecast")

    if not protocols:
        return "", []
    kind = "cast" if ("Chromecast" in protocols and "Smart TV" not in protocols) else "tv"
    return kind, protocols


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
        if not _is_private_lan(ip):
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
    for loc, (ip, server, st) in list(seen_locations.items())[:10]:
        friendly, vendor, dtype = _local_get_xml(loc)
        kind, protocols = _classify_ssdp(friendly, vendor, server, st, dtype)
        if not protocols:
            continue
        results.append({
            "ip": ip,
            "name": friendly or vendor or f"Smart TV ({ip})",
            "vendor": vendor,
            "kind": kind,
            "protocols": protocols,
        })
    return results


def _unescape_avahi(text: str) -> str:
    return re.sub(r"\\(\d{3})", lambda m: chr(int(m.group(1))), text)


def scan_mdns(timeout_sec: float = 1.6) -> list[dict[str, object]]:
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

    svc_map = {
        "_googlecast._tcp": ("cast", "Chromecast"),
        "_airplay._tcp": ("tv", "AirPlay"),
        "_rfb._tcp": ("computer", "VNC"),
        "_miracast._tcp": ("tv", "Miracast"),
    }
    found: list[dict[str, object]] = []
    for line in proc.stdout.splitlines():
        if not line.startswith("="):
            continue
        parts = line.split(";")
        if len(parts) < 9:
            continue
        proto_ver, raw_name, svc_type, ip = parts[2], parts[3], parts[4], parts[7]
        if proto_ver != "IPv4" or svc_type not in svc_map or not _is_private_lan(ip):
            continue
        kind, label = svc_map[svc_type]
        name = _unescape_avahi(raw_name).strip()
        txt_blob = parts[9] if len(parts) > 9 else ""
        fn_match = re.search(r'"fn=([^"]+)"', txt_blob)
        md_match = re.search(r'"md=([^"]+)"', txt_blob)
        friendly = fn_match.group(1).strip() if fn_match else name
        vendor = md_match.group(1).strip() if md_match else ""
        found.append({
            "ip": ip,
            "name": friendly or ip,
            "vendor": vendor,
            "kind": kind,
            "protocols": [label],
        })
    return found


def merge_devices(items: list[dict[str, object]]) -> list[dict[str, object]]:
    by_ip: dict[str, dict[str, object]] = {}
    for item in items:
        ip = str(item.get("ip", "")).strip()
        if not ip:
            continue
        if ip not in by_ip:
            by_ip[ip] = {
                "id": ip,
                "name": str(item.get("name", ip)),
                "ip": ip,
                "kind": str(item.get("kind", "device")),
                "protocols": list(item.get("protocols", [])),
                "vendor": str(item.get("vendor", "")),
            }
            continue
        cur = by_ip[ip]
        existing_protos = list(cur["protocols"])
        for p in item.get("protocols", []):
            if p not in existing_protos:
                existing_protos.append(p)
        cur["protocols"] = existing_protos
        if cur["name"] == ip and item.get("name"):
            cur["name"] = str(item["name"])
        if not cur["vendor"] and item.get("vendor"):
            cur["vendor"] = str(item["vendor"])
        if cur["kind"] != "tv" and item.get("kind") == "tv":
            cur["kind"] = "tv"

    ordered = sorted(by_ip.values(), key=lambda d: (str(d["name"]).lower(), str(d["ip"])))
    return ordered


def main() -> int:
    discovered = scan_ssdp(deadline_sec=1.1) + scan_mdns(timeout_sec=1.4)
    devices = merge_devices(discovered)
    sys.stdout.write(json.dumps({"devices": devices}, separators=(",", ":")) + "\n")
    sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
