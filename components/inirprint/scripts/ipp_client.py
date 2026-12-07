#!/usr/bin/env python3
"""Minimal RFC 8010/8011 binary IPP client over Unix socket or TCP (stdlib only)."""

import os
import socket
import struct

CUPS_SOCK = "/run/cups/cups.sock"

OP_GET_JOBS = 0x000A
OP_CUPS_GET_DEFAULT = 0x4001
OP_CUPS_GET_PRINTERS = 0x4002
OP_CUPS_GET_CLASSES = 0x4005
OP_CUPS_GET_PPDS = 0x400C


def ipp_attr(tag: int, name: str, val: bytes) -> bytes:
    nb = name.encode("utf-8")
    return struct.pack(">BH", tag, len(nb)) + nb + struct.pack(">H", len(val)) + val


def build_ipp_request(op_id: int, attrs: list[tuple[int, str, bytes]], req_id: int = 1) -> bytes:
    out = bytearray(struct.pack(">BBHI", 2, 0, op_id, req_id))
    out.append(0x01)  # operation-attributes-tag
    for tag, name, val in attrs:
        out += ipp_attr(tag, name, val)
    out.append(0x03)  # end-of-attributes-tag
    return bytes(out)


def _decode_ipp_value(tag: int, raw: bytes):
    if tag in (0x21, 0x23):  # integer, enum
        return struct.unpack(">i", raw)[0] if len(raw) == 4 else 0
    if tag == 0x22:  # boolean
        return bool(raw[0]) if raw else False
    if tag in (0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17):
        return None
    if tag == 0x33 and len(raw) == 8:  # rangeOfInteger
        lo, hi = struct.unpack(">ii", raw)
        return [lo, hi]
    if tag in (0x35, 0x36) and len(raw) >= 2:  # textWithLanguage / nameWithLanguage
        ll = struct.unpack(">H", raw[:2])[0]
        off = 2 + ll
        if off + 2 <= len(raw):
            tl = struct.unpack(">H", raw[off : off + 2])[0]
            return raw[off + 2 : off + 2 + tl].decode("utf-8", "replace")
    return raw.decode("utf-8", "replace")


def parse_ipp_response(data: bytes) -> tuple[int, list[dict]]:
    if len(data) < 8:
        raise ValueError("Short IPP response")
    _maj, _min, status_code, _req_id = struct.unpack(">BBHI", data[:8])
    pos = 8
    groups: list[dict] = []
    current: dict | None = None
    last_name: str | None = None

    while pos < len(data):
        tag = data[pos]
        pos += 1
        if tag == 0x03:  # end-of-attributes
            break
        if tag < 0x10:  # delimiter tag
            current = {"_group": tag}
            groups.append(current)
            last_name = None
            continue
        if pos + 2 > len(data):
            break
        name_len = struct.unpack(">H", data[pos : pos + 2])[0]
        pos += 2
        name = data[pos : pos + name_len].decode("utf-8", "replace")
        pos += name_len
        if pos + 2 > len(data):
            break
        val_len = struct.unpack(">H", data[pos : pos + 2])[0]
        pos += 2
        val_raw = data[pos : pos + val_len]
        pos += val_len
        if current is None:
            continue
        if name:
            last_name = name
        elif last_name is None:
            continue
        key = last_name
        val = _decode_ipp_value(tag, val_raw)
        if key in current:
            if not isinstance(current[key], list):
                current[key] = [current[key]]
            current[key].append(val)
        else:
            current[key] = val
    return status_code, groups


def _decode_chunked(body: bytes) -> bytes:
    out = bytearray()
    pos = 0
    while pos < len(body):
        nl = body.find(b"\r\n", pos)
        if nl < 0:
            break
        size_hex = body[pos:nl].split(b";", 1)[0].strip()
        try:
            chunk_size = int(size_hex, 16)
        except ValueError:
            break
        pos = nl + 2
        if chunk_size == 0:
            break
        out += body[pos : pos + chunk_size]
        pos += chunk_size + 2
    return bytes(out)


def ipp_request(
    op_id: int,
    attrs: list[tuple[int, str, bytes]],
    host: str = "",
    port: int = 631,
    path: str = "/",
    timeout: float = 3.0,
) -> tuple[int, list[dict]]:
    payload = build_ipp_request(op_id, attrs)
    use_unix = (not host or host in ("localhost", "127.0.0.1")) and port == 631 and os.path.exists(CUPS_SOCK)
    http_host = f"{host or 'localhost'}:{port}" if not use_unix else "localhost"
    req = (
        f"POST {path} HTTP/1.1\r\n"
        f"Host: {http_host}\r\n"
        f"User-Agent: iNiRPrint/1.0\r\n"
        f"Content-Type: application/ipp\r\n"
        f"Content-Length: {len(payload)}\r\n"
        f"Connection: close\r\n\r\n"
    ).encode("ascii") + payload

    if use_unix:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sock.settimeout(timeout)
        sock.connect(CUPS_SOCK)
    else:
        sock = socket.create_connection((host or "127.0.0.1", port), timeout=timeout)
    try:
        sock.sendall(req)
        chunks = []
        while True:
            buf = sock.recv(8192)
            if not buf:
                break
            chunks.append(buf)
    finally:
        sock.close()

    raw = b"".join(chunks)
    sep = raw.find(b"\r\n\r\n")
    if sep < 0:
        raise RuntimeError("Invalid HTTP response from CUPS")
    header_text = raw[:sep].decode("iso-8859-1", "replace")
    body = raw[sep + 4 :]
    status_line = header_text.splitlines()[0] if header_text else ""
    if " 200 " not in status_line:
        raise RuntimeError(f"CUPS HTTP error: {status_line}")
    if "transfer-encoding: chunked" in header_text.lower():
        body = _decode_chunked(body)
    return parse_ipp_response(body)
