#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Ephemeral 6-digit PIN gate (rate-limited) and QR helper for iNiR Cast."""

from __future__ import annotations

from collections import deque
import hmac
import os
import secrets
import shutil
import subprocess
import tempfile
import threading
import time

PIN_PAGE_HTML = (
    b"<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'>"
    b"<meta name='viewport' content='width=device-width,initial-scale=1'>"
    b"<title>iNiR Cast PIN</title><style>"
    b"body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;"
    b"background:#0a0c10;color:#f2f4f8;font-family:system-ui,sans-serif}"
    b"form{background:#141820;border:1px solid #2b3240;border-radius:12px;padding:24px;"
    b"width:min(320px,90vw);display:flex;flex-direction:column;gap:12px}"
    b"h1{margin:0;font-size:18px}p{margin:0;font-size:13px;color:#9aa4b2}"
    b"input{font-size:24px;letter-spacing:0.25em;text-align:center;padding:10px;"
    b"border-radius:8px;border:1px solid #394252;background:#0a0c10;color:#fff}"
    b"button{padding:10px;border:0;border-radius:8px;background:#1f6feb;color:#fff;"
    b"font-size:15px;font-weight:600;cursor:pointer}"
    b"</style></head><body><form method='POST' action='/pair'>"
    b"<h1>iNiR Cast</h1><p>Enter the 6-digit PIN shown on your PC.</p>"
    b"<input name='pin' type='text' inputmode='numeric' pattern='[0-9]{6}' maxlength='6' "
    b"autocomplete='one-time-code' required autofocus>"
    b"<button type='submit'>Connect</button></form></body></html>"
)


class PinGate:
    """Constant-time 6-digit session PIN verifier with per-IP sliding-window rate limiting."""

    def __init__(self, max_failures: int = 5, window_sec: float = 60.0) -> None:
        self.pin = f"{secrets.randbelow(1_000_000):06d}"
        self.max_failures = max_failures
        self.window_sec = window_sec
        self._lock = threading.Lock()
        self._failures: dict[str, deque[float]] = {}

    def verify(self, client_ip: str, candidate: str) -> str:
        """Returns 'ok', 'rate_limited', or 'invalid'."""
        now = time.monotonic()
        with self._lock:
            hist = self._failures.setdefault(client_ip, deque())
            cutoff = now - self.window_sec
            while hist and hist[0] < cutoff:
                hist.popleft()
            if len(hist) >= self.max_failures:
                return "rate_limited"
            clean = "".join(ch for ch in candidate.strip() if ch.isdigit())
            if len(clean) == 6 and hmac.compare_digest(clean, self.pin):
                hist.clear()
                return "ok"
            hist.append(now)
            return "invalid"


def write_qr_code(url: str) -> str:
    if not shutil.which("qrencode"):
        return ""
    base = os.environ.get("XDG_CACHE_HOME", "").strip() or os.path.join(os.path.expanduser("~"), ".cache")
    cache_dir = os.path.join(base, "inir", "inir-cast")
    os.makedirs(cache_dir, mode=0o700, exist_ok=True)
    fd, qr_path = tempfile.mkstemp(dir=cache_dir, suffix=".png")
    os.close(fd)
    try:
        res = subprocess.run(
            ["qrencode", "-o", qr_path, "-s", "8", "-m", "2"],
            input=url.encode(),
            capture_output=True,
            timeout=2.0,
            check=False,
        )
        if res.returncode == 0 and os.path.getsize(qr_path):
            return qr_path
    except (OSError, subprocess.TimeoutExpired):
        pass
    try:
        os.unlink(qr_path)
    except OSError:
        pass
    return ""
