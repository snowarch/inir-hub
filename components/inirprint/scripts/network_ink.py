#!/usr/bin/env python3
"""Pure-stdlib network printer supplies & live alerts: SNMP v1 (RFC 3805 / RFC 2790) + Epson HTTP + mDNS match."""

import json
import os
import re
import shutil
import socket
import subprocess
import time
from urllib.parse import urlparse

from connectivity import probe_tcp_reachable
from usb_ink import color_for_supply, supply_kind_for_name

OID_TYPE = (1, 3, 6, 1, 2, 1, 43, 11, 1, 1, 5)
OID_DESC = (1, 3, 6, 1, 2, 1, 43, 11, 1, 1, 6)
OID_MAX = (1, 3, 6, 1, 2, 1, 43, 11, 1, 1, 8)
OID_LVL = (1, 3, 6, 1, 2, 1, 43, 11, 1, 1, 9)
OID_COLORANT = (1, 3, 6, 1, 2, 1, 43, 12, 1, 1, 4)
OID_PAGE_COUNT = (1, 3, 6, 1, 2, 1, 43, 10, 2, 1, 4)
OID_EPSON_BDC = (1, 3, 6, 1, 4, 1, 1248, 1, 2, 2, 1, 1, 1, 4)
OID_HR_ERR = (1, 3, 6, 1, 2, 1, 25, 3, 5, 1, 2)
OID_ALERT_CODE = (1, 3, 6, 1, 2, 1, 43, 18, 1, 1, 7)
OID_ALERT_DESC = (1, 3, 6, 1, 2, 1, 43, 18, 1, 1, 8)

EPSON_BDC_COLORS = {
    0x00: ("Black", "#1E2026"),
    0x01: ("Cyan", "#00AEEF"),
    0x02: ("Magenta", "#EC008C"),
    0x03: ("Yellow", "#F5D000"),
    0x04: ("Light Cyan", "#6CCFF6"),
    0x05: ("Light Magenta", "#F49AC1"),
    0x06: ("Light Black", "#6B7280"),
    0x07: ("Matte Black", "#24262C"),
}

# RFC 3805 PrtAlertCodeTC -> canonical IPP reason name
SNMP_ALERT_CODE_MAP = {
    3: "cover-open",
    5: "interlock-open",
    8: "media-jam",
    801: "input-tray-missing",
    807: "media-low",
    808: "media-empty",
    901: "output-area-almost-full",
    902: "output-area-full",
    1101: "toner-low",
    1102: "toner-empty",
    1104: "marker-supply-low",
    1105: "marker-supply-empty",
    1107: "marker-waste-full",
}


def _ber_len(n: int) -> bytes:
    if n < 0x80:
        return bytes([n])
    b = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return bytes([0x80 | len(b)]) + b


def _ber_tlv(tag: int, body: bytes) -> bytes:
    return bytes([tag]) + _ber_len(len(body)) + body


def _encode_oid(oid: tuple[int, ...]) -> bytes:
    out = bytearray([oid[0] * 40 + oid[1]])
    for arc in oid[2:]:
        if arc < 0x80:
            out.append(arc)
        else:
            chunks = []
            while arc:
                chunks.append(arc & 0x7F)
                arc >>= 7
            chunks.reverse()
            for c in chunks[:-1]:
                out.append(0x80 | c)
            out.append(chunks[-1])
    return _ber_tlv(0x06, bytes(out))


def _encode_int(v: int) -> bytes:
    if v == 0:
        return _ber_tlv(0x02, b"\x00")
    raw = v.to_bytes((v.bit_length() + 8) // 8, "big", signed=True)
    return _ber_tlv(0x02, raw)


def _encode_snmp_getnext(oid: tuple[int, ...], req_id: int, community: str = "public") -> bytes:
    varbind = _ber_tlv(0x30, _encode_oid(oid) + b"\x05\x00")
    vblist = _ber_tlv(0x30, varbind)
    pdu = _ber_tlv(0xA1, _encode_int(req_id) + _encode_int(0) + _encode_int(0) + vblist)
    return _ber_tlv(0x30, _encode_int(0) + _ber_tlv(0x04, community.encode("ascii")) + pdu)


def _read_tlv(data: bytes, pos: int) -> tuple[int, bytes, int]:
    tag = data[pos]
    pos += 1
    ln = data[pos]
    pos += 1
    if ln & 0x80:
        nbytes = ln & 0x7F
        ln = int.from_bytes(data[pos : pos + nbytes], "big")
        pos += nbytes
    return tag, data[pos : pos + ln], pos + ln


def _decode_oid(raw: bytes) -> tuple[int, ...]:
    if not raw:
        return ()
    out = [raw[0] // 40, raw[0] % 40]
    val = 0
    for b in raw[1:]:
        val = (val << 7) | (b & 0x7F)
        if not (b & 0x80):
            out.append(val)
            val = 0
    return tuple(out)


def _decode_snmp_first_varbind(pkt: bytes, raw_bytes: bool = False) -> tuple[tuple[int, ...], object] | None:
    try:
        t, body, _ = _read_tlv(pkt, 0)
        if t != 0x30:
            return None
        _, _, p = _read_tlv(body, 0)
        _, _, p = _read_tlv(body, p)
        pt, pdu, _ = _read_tlv(body, p)
        if pt != 0xA2:
            return None
        _, _, pp = _read_tlv(pdu, 0)
        _, err_raw, pp = _read_tlv(pdu, pp)
        if int.from_bytes(err_raw, "big", signed=True) != 0:
            return None
        _, _, pp = _read_tlv(pdu, pp)
        _, vblist, _ = _read_tlv(pdu, pp)
        _, vb, _ = _read_tlv(vblist, 0)
        ot, obody, vp = _read_tlv(vb, 0)
        if ot != 0x06:
            return None
        oid = _decode_oid(obody)
        vt, vbody, _ = _read_tlv(vb, vp)
        if vt == 0x04:
            return oid, vbody if raw_bytes else vbody.decode("utf-8", errors="replace").strip("\x00 ").strip()
        if vt == 0x02:
            return oid, int.from_bytes(vbody, "big", signed=True)
        if vt in (0x41, 0x42):  # Counter32 / Gauge32 (unsigned)
            return oid, int.from_bytes(vbody, "big", signed=False)
        return oid, None
    except Exception:
        return None


def _snmp_walk_prefix(host: str, prefix: tuple[int, ...], max_items: int = 12, raw_bytes: bool = False) -> dict[tuple[int, ...], object]:
    results = {}
    cur = prefix
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.settimeout(0.5)
    try:
        for req_id in range(1, max_items + 1):
            sock.sendto(_encode_snmp_getnext(cur, req_id), (host, 161))
            data, _ = sock.recvfrom(4096)
            parsed = _decode_snmp_first_varbind(data, raw_bytes=raw_bytes)
            if not parsed:
                break
            oid, val = parsed
            if len(oid) <= len(prefix) or oid[: len(prefix)] != prefix:
                break
            results[oid[len(prefix) :]] = val
            cur = oid
    except OSError:
        pass
    finally:
        sock.close()
    return results


def parse_epson_bdc_ink(raw: bytes) -> list[dict]:
    """Parse Epson @BDC ST2 tag 0x0f ink tuples. Only emits real 0..100% cartridge sensors (ignores EcoTank 0x69)."""
    if not raw or not raw.startswith(b"@BDC ST2\r\n"):
        return []
    pos = 12  # Skip "@BDC ST2\r\n" + 2-byte length
    markers = []
    while pos + 2 <= len(raw):
        tag = raw[pos]
        ln = raw[pos + 1]
        pos += 2
        if pos + ln > len(raw):
            break
        val = raw[pos : pos + ln]
        pos += ln
        if tag == 0x0F and len(val) >= 4:
            rec_sz = val[0]
            if rec_sz >= 3:
                for off in range(1, len(val) - rec_sz + 1, rec_sz):
                    clr_code = val[off + 1]
                    lvl = val[off + 2]
                    # 0x00..0x64 = real 0..100%; 0x69 (105) = EcoTank unmeasured visual tank
                    if 0 <= lvl <= 100:
                        name, hx = EPSON_BDC_COLORS.get(clr_code, (f"Ink #{clr_code}", ""))
                        markers.append({"name": name, "level": int(lvl), "lowLevel": 15, "color": hx, "type": "ink"})
            break
    return markers


def read_snmp_page_count(host: str) -> int:
    for val in _snmp_walk_prefix(host, OID_PAGE_COUNT, max_items=3).values():
        if isinstance(val, int) and val > 0:
            return val
    return 0


def read_epson_snmp_bdc_ink(host: str) -> list[dict]:
    for raw in _snmp_walk_prefix(host, OID_EPSON_BDC, max_items=2, raw_bytes=True).values():
        if isinstance(raw, (bytes, bytearray)):
            parsed = parse_epson_bdc_ink(bytes(raw))
            if parsed:
                return parsed
    return []


def read_snmp_ink_levels(host: str) -> list[dict]:
    descs = _snmp_walk_prefix(host, OID_DESC)
    if not descs:
        return []
    types = _snmp_walk_prefix(host, OID_TYPE)
    maxs = _snmp_walk_prefix(host, OID_MAX)
    lvls = _snmp_walk_prefix(host, OID_LVL)
    colorants = _snmp_walk_prefix(host, OID_COLORANT)
    markers = []
    for idx, desc in descs.items():
        name = str(desc or "").strip()
        if not name:
            continue
        raw_lvl, raw_max = lvls.get(idx), maxs.get(idx)
        stype = int(types.get(idx) or 0) if isinstance(types.get(idx), int) else 0
        clr_val = str(colorants.get(idx) or "")
        col = color_for_supply(name, clr_val)
        kind = supply_kind_for_name(name, stype)
        if raw_lvl == -3:
            markers.append({"name": name[:28], "level": -3, "status": "ok", "lowLevel": 15, "color": col, "type": kind})
            continue
        if not isinstance(raw_lvl, int) or raw_lvl < 0:
            continue
        if not isinstance(raw_max, int) or raw_max <= 0 or raw_lvl > raw_max:
            continue
        pct = max(0, min(100, round(raw_lvl * 100 / raw_max)))
        markers.append({"name": name[:28], "level": pct, "status": "", "lowLevel": 15, "color": col, "type": kind})
    return markers


def decode_hr_error_bits(raw: bytes) -> list[str]:
    """Decode RFC 2790 hrPrinterDetectedErrorState bitmask into canonical IPP reasons."""
    if not raw:
        return []
    b0 = raw[0]
    reasons = []
    if b0 & 0x40:
        reasons.append("media-empty-error")
    elif b0 & 0x80:
        reasons.append("media-low-warning")
    if b0 & 0x10:
        reasons.append("marker-supply-empty-error")
    elif b0 & 0x20:
        reasons.append("marker-supply-low-warning")
    if b0 & 0x08:
        reasons.append("door-open-error")
    if b0 & 0x04:
        reasons.append("media-jam-error")
    return reasons


def read_snmp_alert_reasons(host: str) -> list[str]:
    reasons = []
    for raw in _snmp_walk_prefix(host, OID_HR_ERR, max_items=3, raw_bytes=True).values():
        if isinstance(raw, (bytes, bytearray)):
            reasons.extend(decode_hr_error_bits(bytes(raw)))
    for code in _snmp_walk_prefix(host, OID_ALERT_CODE, max_items=8).values():
        if isinstance(code, int) and code in SNMP_ALERT_CODE_MAP:
            reasons.append(SNMP_ALERT_CODE_MAP[code])
    for desc in _snmp_walk_prefix(host, OID_ALERT_DESC, max_items=8).values():
        low = str(desc or "").lower()
        if "paper out" in low or "no paper" in low or "out of paper" in low:
            reasons.append("media-empty-error")
        elif "jam" in low:
            reasons.append("media-jam-error")
        elif "cover open" in low or "door open" in low:
            reasons.append("door-open-error")
        elif "ink" in low and ("empty" in low or "out" in low):
            reasons.append("marker-supply-empty-error")
        elif ("ink" in low or "toner" in low) and "low" in low:
            reasons.append("marker-supply-low-warning")
    return list(dict.fromkeys(reasons))


def _cache_path(name: str) -> str:
    d = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "inirprint")
    os.makedirs(d, exist_ok=True)
    return os.path.join(d, name)


def _extract_host(uri: str) -> str:
    low = (uri or "").strip()
    if low.lower().startswith("hp:/net"):
        m = re.search(r"[?&]ip=([0-9a-fA-F.:]+)", low)
        return m.group(1) if m else ""
    if "://" in low and not low.lower().startswith(("usb://", "cups-pdf:", "file:", "dnssd://")):
        h = urlparse(low).hostname or ""
        return "" if h in ("localhost", "127.0.0.1") else h
    return ""


def _resolve_companion_lan_host(model_text: str) -> str:
    """For USB/dnssd printers that also sit on Wi-Fi/LAN, find their IP via mDNS (cached 5 min, verified live)."""
    tokens = [t for t in re.findall(r"[a-z0-9]+", (model_text or "").lower()) if len(t) >= 3 and any(c.isdigit() for c in t)]
    if not tokens or not shutil.which("avahi-browse"):
        return ""
    key = "_".join(tokens[:2])
    cfile = _cache_path("lan_host_cache.json")
    now = time.time()
    cache = {}
    try:
        with open(cfile, "r", encoding="utf-8") as fh:
            cache = json.load(fh)
        hit = cache.get(key)
        if isinstance(hit, dict) and now - float(hit.get("ts", 0)) < 300.0:
            cached_ip = str(hit.get("host") or "")
            if not cached_ip:
                return ""
            if probe_tcp_reachable(cached_ip, (631, 9100, 80, 515), timeout=0.3):
                return cached_ip
            # Cached LAN IP is no longer reachable (moved networks or powered off) -> evict
            cache.pop(key, None)
    except Exception:
        pass

    found_ip = ""
    for svc in ("_ipp._tcp", "_pdl-datastream._tcp"):
        try:
            res = subprocess.run(["avahi-browse", "-t", "-r", "-p", svc], capture_output=True, text=True, timeout=2.5, check=False)
            for line in res.stdout.splitlines():
                if not line.startswith("="):
                    continue
                parts = line.split(";")
                if len(parts) < 9:
                    continue
                svc_name = parts[3].replace("\\032", " ").lower()
                ip = parts[7].strip()
                if ip and ":" not in ip and any(t in svc_name for t in tokens):
                    found_ip = ip
                    break
        except subprocess.TimeoutExpired:
            pass
        if found_ip:
            break

    try:
        cache[key] = {"ts": now, "host": found_ip}
        with open(cfile, "w", encoding="utf-8") as fh:
            json.dump(cache, fh)
    except OSError:
        pass
    return found_ip


def read_network_telemetry(brand: str, uri: str, model_text: str = "", force: bool = False) -> tuple[list[dict], list[str], str, int]:
    """Return (markers, snmp_reasons, host, page_count) for reachable network printers or USB printers with a live LAN IP."""
    host = _extract_host(uri) or _resolve_companion_lan_host(model_text)
    if not host or not probe_tcp_reachable(host, (631, 9100, 80, 515), timeout=0.35):
        return [], [], "", 0

    cfile = _cache_path("net_ink_cache.json")
    now = time.time()
    cache = {}
    markers = None
    page_count = 0
    if not force:
        try:
            with open(cfile, "r", encoding="utf-8") as fh:
                cache = json.load(fh)
            entry = cache.get(host)
            if isinstance(entry, dict) and now - float(entry.get("ts", 0)) < 60.0:
                markers = entry.get("markers") or []
                page_count = int(entry.get("pages") or 0)
        except Exception:
            pass

    if markers is None:
        markers = read_snmp_ink_levels(host)
        if not markers and brand == "Epson":
            markers = read_epson_snmp_bdc_ink(host)
        page_count = read_snmp_page_count(host)
        try:
            cache[host] = {"ts": now, "markers": markers, "pages": page_count}
            with open(cfile, "w", encoding="utf-8") as fh:
                json.dump(cache, fh)
        except OSError:
            pass

    reasons = read_snmp_alert_reasons(host)
    return markers, reasons, host, page_count


def read_network_ink_levels(brand: str, uri: str) -> list[dict]:
    markers, _, _, _ = read_network_telemetry(brand, uri)
    return markers
