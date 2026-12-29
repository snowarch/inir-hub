# SPDX-License-Identifier: GPL-3.0-or-later
"""Shared pairing key store and lightweight WebSocket helpers for iNiR Cast TV drivers."""

from __future__ import annotations

import base64
import json
import os
from pathlib import Path
import socket
import ssl
import struct


def official_config_dir() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME", "").strip()
    root = Path(base) if base else (Path.home() / ".config")
    return root / "inir" / "plugins" / "inir-cast"


def legacy_config_dir() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME", "").strip()
    root = Path(base) if base else (Path.home() / ".config")
    return root / "inir-cast"


def read_key(protocol: str, ip: str) -> str:
    fname = f"{protocol}-{ip}.key"
    for directory in (official_config_dir(), legacy_config_dir()):
        path = directory / fname
        if path.exists():
            try:
                val = path.read_text(encoding="utf-8").strip()
                if val:
                    return val
            except OSError:
                pass
    return ""


def save_key(protocol: str, ip: str, value: str) -> Path:
    target = official_config_dir() / f"{protocol}-{ip}.key"
    target.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(str(target), os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        os.chmod(fd, 0o600)
        os.write(fd, value.strip().encode("utf-8"))
    finally:
        os.close(fd)
    return target


def list_paired_keys() -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []
    seen: set[tuple[str, str]] = set()
    for directory in (official_config_dir(), legacy_config_dir()):
        if not directory.is_dir():
            continue
        for entry in sorted(directory.glob("*.key")):
            stem = entry.stem
            if "-" not in stem:
                continue
            proto, ip = stem.split("-", 1)
            if proto in ("webos", "tizen") and (proto, ip) not in seen:
                seen.add((proto, ip))
                found.append((proto, ip))
    return found


def ws_connect(ip: str, port: int, path: str = "/", use_tls: bool = True, connect_timeout: float = 4.0, io_timeout: float = 40.0) -> tuple[socket.socket, object]:
    raw = socket.create_connection((ip, port), timeout=connect_timeout)
    raw.settimeout(io_timeout)
    sock: socket.socket = raw
    if use_tls:
        ctx = ssl.create_default_context()
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE  # Smart TVs on LAN use self-signed local certificates
        sock = ctx.wrap_socket(raw)
    key = base64.b64encode(os.urandom(16)).decode("ascii")
    req = (
        f"GET {path} HTTP/1.1\r\nHost: {ip}:{port}\r\nUpgrade: websocket\r\n"
        f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\n"
        "Sec-WebSocket-Version: 13\r\n\r\n"
    )
    sock.sendall(req.encode("ascii"))
    fh = sock.makefile("rb")
    status = fh.readline()
    if b"101" not in status:
        sock.close()
        raise ConnectionError(f"Unexpected TV response: {status!r}")
    while fh.readline() not in (b"\r\n", b""):
        pass
    return sock, fh


def _read_exact(fh: object, n: int) -> bytes:
    data = fh.read(n)  # type: ignore[attr-defined]
    if len(data) < n:
        raise ConnectionError("TV closed the connection")
    return data


def ws_send(sock: socket.socket, payload: bytes, opcode: int = 1) -> None:
    mask, n = os.urandom(4), len(payload)
    head = bytes([0x80 | opcode])
    if n < 126:
        head += bytes([0x80 | n])
    elif n < 65536:
        head += bytes([0x80 | 126]) + struct.pack("!H", n)
    else:
        head += bytes([0x80 | 127]) + struct.pack("!Q", n)
    sock.sendall(head + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(payload)))


def ws_recv_json(sock: socket.socket, fh: object) -> dict[str, object]:
    message = b""
    while True:
        b1, b2 = _read_exact(fh, 2)
        n = b2 & 0x7F
        if n == 126:
            n = struct.unpack("!H", _read_exact(fh, 2))[0]
        elif n == 127:
            n = struct.unpack("!Q", _read_exact(fh, 8))[0]
        data = _read_exact(fh, n)
        opcode = b1 & 0x0F
        if opcode == 8:
            raise ConnectionError("TV closed the session")
        if opcode == 9:
            ws_send(sock, data, 10)
        elif opcode in (0, 1):
            message += data
            if b1 & 0x80:
                return json.loads(message)
