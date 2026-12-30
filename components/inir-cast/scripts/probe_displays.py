#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Single-pass environment, display, LAN IP, VA-API, and binary probe for screen-cast."""

from __future__ import annotations

import glob
import json
import ipaddress
import os
import shutil
import socket
import subprocess
import sys


TOOLS = (
    "wl-mirror",
    "wf-recorder",
    "wl-screenrec",
    "ffmpeg",
    "qrencode",
    "gnome-network-displays",
    "wayvnc",
    "grim",
    "wl-copy",
    "catt",
    "go-chromecast",
)


def _run_capture(cmd: list[str], timeout: float = 1.8) -> tuple[int, str, str]:
    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return proc.returncode, proc.stdout, proc.stderr
    except (FileNotFoundError, subprocess.TimeoutExpired, OSError) as exc:
        return 1, "", str(exc)


def detect_compositor() -> str:
    runtime = os.environ.get("XDG_RUNTIME_DIR", "")
    wayland = os.environ.get("WAYLAND_DISPLAY", "")
    desktop = (
        os.environ.get("XDG_CURRENT_DESKTOP", "")
        + ":"
        + os.environ.get("DESKTOP_SESSION", "")
    ).lower()

    if runtime and wayland and os.path.exists(os.path.join(runtime, f"umbriel-{wayland}.sock")):
        return "umbriel"
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") and shutil.which("hyprctl"):
        return "hyprland"
    if os.environ.get("NIRI_SOCKET") and shutil.which("niri"):
        return "niri"
    if "umbriel" in desktop and shutil.which("umbriel"):
        return "umbriel"
    if "hyprland" in desktop and shutil.which("hyprctl"):
        return "hyprland"
    if "niri" in desktop and shutil.which("niri"):
        return "niri"
    return ""


def query_raw_outputs(compositor: str) -> tuple[object, str]:
    if compositor == "niri" and shutil.which("niri"):
        rc, out, err = _run_capture(["niri", "msg", "-j", "outputs"])
        if rc == 0 and out.strip():
            try:
                return json.loads(out), ""
            except json.JSONDecodeError as exc:
                return None, str(exc)
        return None, (err.strip().splitlines() or ["niri msg failed"])[0]

    if compositor == "hyprland" and shutil.which("hyprctl"):
        rc, out, err = _run_capture(["hyprctl", "-j", "monitors", "all"])
        if rc != 0 or not out.strip():
            rc, out, err = _run_capture(["hyprctl", "-j", "monitors"])
        if rc == 0 and out.strip():
            try:
                return json.loads(out), ""
            except json.JSONDecodeError as exc:
                return None, str(exc)
        return None, (err.strip().splitlines() or ["hyprctl monitors failed"])[0]

    if compositor == "umbriel" and shutil.which("umbriel"):
        try:
            proc = subprocess.Popen(
                ["umbriel", "subscribe", "outputs"],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
            )
            try:
                line = proc.stdout.readline() if proc.stdout else ""
            finally:
                proc.terminate()
                try:
                    proc.wait(timeout=0.5)
                except subprocess.TimeoutExpired:
                    proc.kill()
            if line.strip():
                return json.loads(line), ""
        except (OSError, json.JSONDecodeError) as exc:
            return None, str(exc)

    return None, ""


def query_mirrors() -> str:
    if not shutil.which("pgrep"):
        return ""
    rc, out, _ = _run_capture(["pgrep", "-a", "-x", "wl-mirror"], timeout=1.0)
    if rc:
        return ""
    display = os.fsencode("WAYLAND_DISPLAY=" + os.environ.get("WAYLAND_DISPLAY", ""))
    owned = []
    for line in out.splitlines():
        pid = line.partition(" ")[0]
        if not pid.isdecimal():
            continue
        try:
            with open(f"/proc/{pid}/environ", "rb") as proc:
                env = proc.read().split(b"\0")
        except OSError:
            continue
        if b"INIR_CAST_MIRROR=1" in env and display in env:
            owned.append(line)
    return "\n".join(owned)


def private_lan(address: str) -> bool:
    try:
        ip = ipaddress.ip_address(address)
    except ValueError:
        return False
    return any(ip in ipaddress.ip_network(net) for net in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))


def detect_lan_ip() -> str:
    # Fast kernel route lookup via UDP connect (transmits zero packets on the network).
    for probe_target in ("10.255.255.255", "192.168.255.255", "172.16.255.255"):
        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            sock.connect((probe_target, 1))
            addr = sock.getsockname()[0]
            if private_lan(addr):
                return addr
        except OSError:
            pass
        finally:
            sock.close()

    # Fallback for offline projector/classroom Wi-Fi routers without a default route.
    if shutil.which("ip"):
        rc, out, _ = _run_capture(["ip", "-j", "-4", "addr", "show", "up", "scope", "global"], timeout=1.0)
        if rc == 0 and out.strip():
            try:
                ifaces = json.loads(out)
                for iface in ifaces:
                    if str(iface.get("ifname", "")).startswith(("lo", "docker", "br-", "veth", "virbr")):
                        continue
                    for info in iface.get("addr_info", []):
                        local = str(info.get("local", ""))
                        if private_lan(local):
                            return local
            except json.JSONDecodeError:
                pass
    return ""


def detect_vaapi(has_ffmpeg: bool) -> tuple[bool, str]:
    nodes = sorted(glob.glob("/dev/dri/renderD*"))
    accessible = [n for n in nodes if os.access(n, os.R_OK | os.W_OK)]
    if not accessible:
        return False, ""
    device = accessible[0]
    if not has_ffmpeg:
        return True, device
    rc, out, _ = _run_capture(["ffmpeg", "-hide_banner", "-encoders"], timeout=1.5)
    if rc == 0 and "mjpeg_vaapi" in out:
        return True, device
    return False, device


def detect_wifi_p2p() -> bool | None:
    if not shutil.which("iw"):
        return None
    rc, out, _ = _run_capture(["iw", "list"], timeout=1.5)
    if rc != 0:
        return None
    in_modes, has_client, has_go, saw_section = False, False, False, False
    for line in out.splitlines():
        stripped = line.strip()
        if stripped.startswith("Supported interface modes:"):
            in_modes, saw_section = True, True
            continue
        if in_modes:
            if stripped.startswith("*"):
                mode = stripped.lstrip("*").strip().lower()
                if mode == "p2p-client":
                    has_client = True
                elif mode == "p2p-go":
                    has_go = True
            else:
                in_modes = False
    return (has_client and has_go) if saw_section else False


def detect_paired_tvs() -> list[dict[str, object]]:
    from tv_drivers import list_paired_keys
    out: list[dict[str, object]] = []
    for proto, ip in list_paired_keys():
        if not private_lan(ip):
            continue
        brand = "LG" if proto == "webos" else ("Samsung" if proto == "tizen" else "")
        out.append({
            "ip": ip,
            "name": f"{brand} TV ({ip})" if brand else ip,
            "brand": brand,
            "protocol": proto,
            "location": "",
            "paired": True,
        })
    return out


def main() -> int:
    tools = {name: bool(shutil.which(name)) for name in TOOLS}
    compositor = detect_compositor()
    outputs_raw, outputs_error = query_raw_outputs(compositor)
    mirrors_raw = query_mirrors()
    lan_ip = detect_lan_ip()
    vaapi_ready, vaapi_device = detect_vaapi(tools["ffmpeg"])
    wifi_p2p = detect_wifi_p2p()
    paired_tvs = detect_paired_tvs()

    payload = {
        "compositor": compositor,
        "outputs": outputs_raw,
        "outputsError": outputs_error,
        "mirrorsText": mirrors_raw,
        "lanIp": lan_ip,
        "vaapiReady": vaapi_ready,
        "vaapiDevice": vaapi_device,
        "wifiP2p": wifi_p2p,
        "pairedTvs": paired_tvs,
        "tools": tools,
    }
    sys.stdout.write(json.dumps(payload, separators=(",", ":")) + "\n")
    sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
