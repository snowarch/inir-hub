# SPDX-License-Identifier: GPL-3.0-or-later
"""LG webOS TV driver (SSAP WebSocket 3001/3000) for iNiR Cast."""

from __future__ import annotations

import json
import sys
from tv_drivers import read_key, save_key, ws_connect, ws_recv_json, ws_send


def _open_ssap(ip: str) -> tuple[object, object]:
    last_err: Exception = OSError("Could not reach webOS TV")
    for port, use_tls in ((3001, True), (3000, False)):
        try:
            return ws_connect(ip, port, "/", use_tls=use_tls, connect_timeout=4.0, io_timeout=45.0)
        except (OSError, ConnectionError) as exc:
            last_err = exc
    raise last_err


def push(ip: str, url: str) -> None:
    payload: dict[str, object] = {
        "pairingType": "PROMPT",
        "manifest": {"manifestVersion": 1, "permissions": ["LAUNCH", "LAUNCH_WEBAPP"]},
    }
    saved = read_key("webos", ip)
    if saved:
        payload["client-key"] = saved

    sock, fh = _open_ssap(ip)
    try:
        ws_send(sock, json.dumps({"type": "register", "id": "reg", "payload": payload}).encode("utf-8"))  # type: ignore[arg-type]
        msg: dict[str, object] = {}
        while True:
            msg = ws_recv_json(sock, fh)  # type: ignore[arg-type]
            mtype = msg.get("type")
            if mtype == "registered":
                break
            if mtype == "error":
                raise RuntimeError(f"TV pairing rejected: {msg.get('error')}")
            sys.stdout.write("PROMPT\n")
            sys.stdout.flush()

        resp_payload = msg.get("payload")
        client_key = str(resp_payload.get("client-key", "")) if isinstance(resp_payload, dict) else ""
        if client_key:
            save_key("webos", ip, client_key)

        ws_send(
            sock,  # type: ignore[arg-type]
            json.dumps({
                "type": "request",
                "id": "open",
                "uri": "ssap://system.launcher/open",
                "payload": {"target": url},
            }).encode("utf-8"),
        )
        while msg.get("id") != "open":
            msg = ws_recv_json(sock, fh)  # type: ignore[arg-type]
        open_payload = msg.get("payload")
        if msg.get("type") == "error" or not (isinstance(open_payload, dict) and open_payload.get("returnValue")):
            raise RuntimeError(f"TV failed to open URL: {msg.get('error') or open_payload}")
    finally:
        try:
            sock.close()  # type: ignore[attr-defined]
        except OSError:
            pass
