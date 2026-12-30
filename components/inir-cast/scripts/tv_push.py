#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Unified Smart TV push dispatcher (webOS, Tizen, DLNA, Chromecast) for iNiR Cast."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from urllib.parse import urlparse

from probe_displays import private_lan
from tv_drivers import dlna, tizen, webos


def _validate_target(ip: str, url: str) -> str | None:
    if not private_lan(ip):
        return f"Refusing non-LAN TV address: {ip}"
    parsed = urlparse(url)
    if parsed.scheme != "http" or not parsed.hostname or not private_lan(parsed.hostname):
        return "Only local LAN http:// cast URLs are supported"
    return None


def _push_chromecast(ip: str, url: str) -> int:
    stream_url = url + "stream.mp4" if url.endswith("/") else url
    if shutil.which("catt"):
        cmd = ["catt", "-d", ip, "cast", stream_url]
    elif shutil.which("go-chromecast"):
        cmd = ["go-chromecast", "-a", ip, "load", stream_url]
    else:
        sys.stderr.write("Install catt or go-chromecast to push directly to Chromecast\n")
        return 3
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=20.0, check=False)
    except (OSError, subprocess.TimeoutExpired) as exc:
        sys.stderr.write(f"Chromecast push failed: {exc}\n")
        return 1
    if res.returncode != 0:
        detail = (res.stderr or res.stdout).strip().splitlines()[:1]
        sys.stderr.write((detail[0] if detail else "Chromecast push failed") + "\n")
        return 1
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Push iNiR Cast session to a Smart TV on LAN")
    parser.add_argument("--protocol", required=True, choices=("webos", "tizen", "dlna", "cast"))
    parser.add_argument("--ip", required=True)
    parser.add_argument("--url", required=True)
    parser.add_argument("--location", default="")
    args = parser.parse_args()

    ip = args.ip.strip()
    url = args.url.strip()
    err = _validate_target(ip, url)
    if err:
        sys.stderr.write(err + "\n")
        return 2

    try:
        if args.protocol == "webos":
            webos.push(ip, url)
        elif args.protocol == "tizen":
            tizen.push(ip, url)
        elif args.protocol == "dlna":
            ts_url = url + "stream.ts" if url.endswith("/") else url
            dlna.push(ip, ts_url, args.location.strip())
        elif args.protocol == "cast":
            rc = _push_chromecast(ip, url)
            if rc != 0:
                return rc
    except (OSError, ValueError, ConnectionError, RuntimeError) as exc:
        sys.stderr.write(f"{exc}\n")
        return 1

    sys.stdout.write("OPENED\n")
    sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
