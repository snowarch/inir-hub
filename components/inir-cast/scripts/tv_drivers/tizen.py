# SPDX-License-Identifier: GPL-3.0-or-later
"""Samsung Tizen Smart TV driver (WS 8002/8001 + browser launch) for iNiR Cast."""

from __future__ import annotations

import base64
import json
import sys
import urllib.parse
from tv_drivers import read_key, save_key, ws_connect, ws_recv_json, ws_send


def _open_tizen(ip: str, token: str) -> tuple[object, object]:
    app_name = base64.b64encode(b"iNiR Cast").decode("ascii")
    query = f"?name={urllib.parse.quote(app_name)}"
    if token:
        query += f"&token={urllib.parse.quote(token)}"
    path = f"/api/v2/channels/samsung.remote.control{query}"
    last_err: Exception = OSError("Could not reach Samsung Tizen TV")
    for port, use_tls in ((8002, True), (8001, False)):
        try:
            return ws_connect(ip, port, path, use_tls=use_tls, connect_timeout=4.0, io_timeout=40.0)
        except (OSError, ConnectionError) as exc:
            last_err = exc
    raise last_err


def push(ip: str, url: str) -> None:
    saved = read_key("tizen", ip)
    sock, fh = _open_tizen(ip, saved)
    try:
        while True:
            msg = ws_recv_json(sock, fh)  # type: ignore[arg-type]
            event = str(msg.get("event", ""))
            if event == "ms.channel.connect":
                data = msg.get("data")
                new_token = str(data.get("token", "")) if isinstance(data, dict) else ""
                if new_token:
                    save_key("tizen", ip, new_token)
                break
            if event == "ms.channel.unauthorized":
                raise RuntimeError("TV pairing rejected")
            if event in ("ms.channel.timeOut", "ms.error"):
                raise RuntimeError(f"Tizen TV error: {event}")
            sys.stdout.write("PROMPT\n")
            sys.stdout.flush()

        launch_msg = {
            "method": "ms.channel.emit",
            "params": {
                "event": "ed.apps.launch",
                "to": "host",
                "data": {
                    "appId": "org.tizen.browser",
                    "action_type": "NATIVE_LAUNCH",
                    "metaTag": url,
                },
            },
        }
        ws_send(sock, json.dumps(launch_msg).encode("utf-8"))  # type: ignore[arg-type]
    finally:
        try:
            sock.close()  # type: ignore[attr-defined]
        except OSError:
            pass
