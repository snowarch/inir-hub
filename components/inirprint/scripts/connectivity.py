#!/usr/bin/env python3
"""Physical USB & network printer reachability checks and unprivileged discovery (stdlib only)."""

import glob
import os
import re
import shutil
import socket
import subprocess
from urllib.parse import parse_qs, unquote, urlparse


OFFLINE_MSG_PATTERNS = (
    "unplugged",
    "turned off",
    "not connected",
    "unable to locate",
    "unable to connect",
    "host is unreachable",
    "no route to host",
    "connection refused",
    "timed out",
    "offline",
)

OFFLINE_REASONS = ("offline", "timed-out", "shutdown")


def _read_sysfs(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            return fh.read().strip()
    except OSError:
        return ""


def list_sysfs_usb_devices() -> list[dict]:
    """Read attached USB devices from /sys/bus/usb/devices without root or Polkit."""
    devices: list[dict] = []
    for dev_dir in sorted(glob.glob("/sys/bus/usb/devices/*")):
        base = os.path.basename(dev_dir)
        if ":" in base or base.startswith("usb"):
            continue
        vid = _read_sysfs(os.path.join(dev_dir, "idVendor"))
        pid = _read_sysfs(os.path.join(dev_dir, "idProduct"))
        if not vid or not pid:
            continue
        dev_class = _read_sysfs(os.path.join(dev_dir, "bDeviceClass")).lower()
        iface_classes = []
        for cls_file in glob.glob(os.path.join(dev_dir, f"{base}:*", "bInterfaceClass")):
            c = _read_sysfs(cls_file).lower()
            if c:
                iface_classes.append(c)
        is_printer = dev_class == "07" or "07" in iface_classes
        devices.append(
            {
                "vid": vid.lower(),
                "pid": pid.lower(),
                "manufacturer": _read_sysfs(os.path.join(dev_dir, "manufacturer")),
                "product": _read_sysfs(os.path.join(dev_dir, "product")),
                "serial": _read_sysfs(os.path.join(dev_dir, "serial")),
                "isPrinter": is_printer,
            }
        )
    return devices


def _usb_uri_serial(uri: str) -> str:
    parsed = urlparse(uri or "")
    qs = parse_qs(parsed.query)
    for key in ("serial", "Serial", "SERIAL"):
        vals = qs.get(key)
        if vals and vals[0].strip():
            return vals[0].strip()
    return ""


def check_usb_connected(uri: str, make_model: str = "", sysfs_devices: list[dict] | None = None) -> bool:
    """Return True only if the USB printer referenced by uri is physically attached right now."""
    devs = list_sysfs_usb_devices() if sysfs_devices is None else sysfs_devices
    if not devs:
        # Fallback if /sys/bus/usb/devices is unavailable in a restricted container
        return bool(glob.glob("/dev/usb/lp*"))

    serial = _usb_uri_serial(uri).lower()
    if serial:
        for d in devs:
            if (d.get("serial") or "").strip().lower() == serial:
                return True
        return False

    printer_devs = [d for d in devs if d.get("isPrinter")]
    if not printer_devs:
        return False

    hay = unquote(f"{uri} {make_model}").lower()
    tokens = [t for t in re.findall(r"[a-z0-9]+", hay) if len(t) >= 3 and any(c.isdigit() for c in t)]
    if not tokens:
        return True
    for d in printer_devs:
        text = f"{d.get('manufacturer', '')} {d.get('product', '')}".lower()
        if any(tok in text for tok in tokens):
            return True
    return False


def probe_tcp_reachable(host: str, ports: tuple[int, ...] = (631, 9100, 80, 515), timeout: float = 0.35) -> bool:
    """Fast non-blocking-style TCP check for whether a network printer host is currently reachable."""
    if not host:
        return False
    if host in ("localhost", "127.0.0.1", "::1"):
        return True
    for port in ports:
        try:
            with socket.create_connection((host, int(port)), timeout=timeout):
                return True
        except OSError:
            continue
    return False


def _network_host_and_ports(uri: str) -> tuple[str, tuple[int, ...]]:
    raw = (uri or "").strip()
    low = raw.lower()
    if low.startswith("hp:/net"):
        m = re.search(r"[?&]ip=([0-9a-fA-F.:]+)", raw)
        return (m.group(1), (9100, 631, 80)) if m else ("", ())
    if "://" not in raw or low.startswith(("usb://", "dnssd://", "cups-pdf:", "file:", "cups-brf:")):
        return "", ()
    parsed = urlparse(raw)
    host = parsed.hostname or ""
    if not host:
        return "", ()
    if parsed.port:
        return host, (parsed.port,)
    scheme = parsed.scheme.lower()
    if scheme in ("ipp", "ipps"):
        return host, (631, 443, 80)
    if scheme == "socket":
        return host, (9100, 631)
    if scheme == "lpd":
        return host, (515, 9100)
    if scheme == "smb":
        return host, (445, 139)
    if scheme in ("http", "https"):
        return host, (80, 443, 631)
    return host, (631, 9100, 80, 515)


def is_offline_message(msg: str) -> bool:
    low = (msg or "").strip().lower()
    return bool(low) and any(p in low for p in OFFLINE_MSG_PATTERNS)


def check_printer_connected(
    uri: str,
    conn_kind: str,
    state_reasons: list[str],
    state_message: str,
    make_model: str = "",
    lan_host: str = "",
    sysfs_devices: list[dict] | None = None,
) -> bool:
    """Determine whether a configured CUPS printer is actually reachable right now."""
    if conn_kind in ("virtual", "local"):
        return True

    for raw in state_reasons or []:
        base = str(raw).strip().lower()
        for suf in ("-error", "-warning", "-report"):
            if base.endswith(suf):
                base = base[: -len(suf)]
        if base in OFFLINE_REASONS:
            return False

    if is_offline_message(state_message):
        return False

    if conn_kind == "usb":
        return check_usb_connected(uri, make_model, sysfs_devices=sysfs_devices)

    if conn_kind == "network":
        host, ports = _network_host_and_ports(uri)
        if host:
            return probe_tcp_reachable(host, ports)
        if lan_host:
            return probe_tcp_reachable(lan_host, (631, 9100, 80, 515))
        # dnssd:// or unresolved network URI with no live mDNS match -> unreachable
        return False

    return True


def parse_lpinfo_devices(stdout: str, conn_kind_fn) -> list[dict]:
    """Parse `lpinfo -v` output into concrete device entries (skipping bare protocol stubs)."""
    devices: list[dict] = []
    for line in (stdout or "").splitlines():
        parts = line.strip().split(None, 1)
        if len(parts) != 2:
            continue
        dev_class, uri = parts[0].strip(), parts[1].strip()
        if "://" not in uri and not uri.startswith("hp:"):
            continue
        parsed = urlparse(uri)
        label = unquote(parsed.path.strip("/")).replace("/", " ") if uri.lower().startswith("usb://") else (parsed.hostname or uri)
        if parsed.netloc and uri.lower().startswith("usb://"):
            label = f"{unquote(parsed.netloc)} {label}".strip()
        devices.append(
            {
                "uri": uri,
                "makeModel": label or uri,
                "info": f"CUPS {dev_class}",
                "deviceClass": dev_class,
                "connectionKind": conn_kind_fn(uri),
            }
        )
    return devices


def discover_unprivileged_usb_devices() -> list[dict]:
    """Discover physically attached USB class-07 printers via sysfs without Polkit."""
    out: list[dict] = []
    for d in list_sysfs_usb_devices():
        if not d.get("isPrinter"):
            continue
        mfg = (d.get("manufacturer") or "USB").strip()
        prod = (d.get("product") or f"Printer {d['vid']}:{d['pid']}").strip()
        ser = (d.get("serial") or "").strip()
        path_prod = prod.replace(" ", "%20")
        uri = f"usb://{mfg.replace(' ', '%20')}/{path_prod}"
        if ser:
            uri += f"?serial={ser}"
        out.append(
            {
                "uri": uri,
                "makeModel": f"{mfg} {prod}".strip() if mfg.lower() not in prod.lower() else prod,
                "info": f"USB {d['vid']}:{d['pid']}",
                "deviceClass": "direct",
                "connectionKind": "usb",
            }
        )
    return out


def discover_lpinfo_devices(conn_kind_fn) -> list[dict]:
    """Run unprivileged `lpinfo -v` (never triggers PolicyKit)."""
    if not shutil.which("lpinfo"):
        return []
    try:
        res = subprocess.run(["lpinfo", "-v"], capture_output=True, text=True, timeout=5, check=False)
        if res.returncode == 0:
            return parse_lpinfo_devices(res.stdout, conn_kind_fn)
    except Exception:
        pass
    return []
