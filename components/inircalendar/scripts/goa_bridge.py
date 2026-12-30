#!/usr/bin/env python3
"""Minimal zero-dep GNOME Online Accounts (GOA) D-Bus bridge (stdlib + busctl, multi-account)."""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

from goa_native_signin import find_goa_backend_lib

GOA_DEST = "org.gnome.OnlineAccounts"
GOA_PATH = "/org/gnome/OnlineAccounts"
_CACHE: dict[str, Any] = {"ts": 0.0, "avail": None, "accounts": None}


def _invalidate() -> None:
    _CACHE["ts"] = 0.0
    _CACHE["avail"] = None
    _CACHE["accounts"] = None


def _run(cmd: list[str], timeout: int = 8) -> tuple[int, str, str]:
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return proc.returncode, proc.stdout, proc.stderr
    except Exception as exc:
        return 1, "", str(exc)


def _unwrap(val: Any) -> Any:
    return val["data"] if isinstance(val, dict) and "data" in val and "type" in val else val


def _parse_busctl_objects(raw_json: str) -> list[dict[str, Any]]:
    data = json.loads(raw_json).get("data", [])
    if not data or not isinstance(data[0], dict):
        return []
    accounts: list[dict[str, Any]] = []
    for path, ifaces in data[0].items():
        if not isinstance(ifaces, dict):
            continue
        acct = ifaces.get("org.gnome.OnlineAccounts.Account")
        if not isinstance(acct, dict):
            continue
        cal_iface = ifaces.get("org.gnome.OnlineAccounts.Calendar")
        cal_uri = str(_unwrap(cal_iface.get("Uri")) or "") if isinstance(cal_iface, dict) else ""
        accounts.append({
            "id": str(_unwrap(acct.get("Id")) or str(path).rsplit("/", 1)[-1]),
            "path": str(path),
            "providerType": str(_unwrap(acct.get("ProviderType")) or ""),
            "identity": str(_unwrap(acct.get("Identity")) or ""),
            "email": str(_unwrap(acct.get("PresentationIdentity")) or _unwrap(acct.get("Identity")) or ""),
            "attentionNeeded": bool(_unwrap(acct.get("AttentionNeeded")) or False),
            "calendarDisabled": bool(_unwrap(acct.get("CalendarDisabled")) or False),
            "calendarUri": cal_uri,
            "hasOAuth2": "org.gnome.OnlineAccounts.OAuth2Based" in ifaces,
            "hasPassword": "org.gnome.OnlineAccounts.PasswordBased" in ifaces,
        })
    return accounts


def list_goa_accounts(fresh: bool = False) -> list[dict[str, Any]]:
    now = time.monotonic()
    if not fresh and _CACHE["accounts"] is not None and (now - _CACHE["ts"]) < 2.5:
        return list(_CACHE["accounts"])
    out_accounts: list[dict[str, Any]] = []
    if shutil.which("busctl"):
        code, out, _ = _run(
            ["busctl", "--user", "--json=short", "call", GOA_DEST, GOA_PATH, "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"],
            timeout=6,
        )
        if code == 0 and out.strip():
            try:
                out_accounts = _parse_busctl_objects(out)
                _CACHE["avail"] = True
            except Exception:
                out_accounts = []
    _CACHE["accounts"] = out_accounts
    _CACHE["ts"] = now
    return list(out_accounts)


def find_all_goa_accounts(provider_types: tuple[str, ...], fresh: bool = False) -> list[dict[str, Any]]:
    return [
        a for a in list_goa_accounts(fresh=fresh)
        if a.get("providerType") in provider_types and a.get("hasOAuth2") and not a.get("attentionNeeded")
    ]


def find_all_goa_caldav_accounts(fresh: bool = False) -> list[dict[str, Any]]:
    return [
        a for a in list_goa_accounts(fresh=fresh)
        if a.get("providerType") in ("owncloud", "webdav")
        and a.get("hasPassword")
        and bool(a.get("calendarUri"))
        and not a.get("calendarDisabled")
        and not a.get("attentionNeeded")
    ]


def find_goa_account(provider_types: tuple[str, ...], fresh: bool = False) -> dict[str, Any] | None:
    matches = find_all_goa_accounts(provider_types, fresh=fresh)
    return matches[0] if matches else None


def find_goa_account_by_id(account_id: str, fresh: bool = False) -> dict[str, Any] | None:
    if not account_id:
        return None
    for a in list_goa_accounts(fresh=fresh):
        if a.get("id") == account_id or a.get("path") == account_id:
            return a
    return None


def get_goa_password(account_path: str, key: str = "password") -> str:
    if shutil.which("busctl"):
        code, out, err = _run(
            ["busctl", "--user", "--json=short", "call", GOA_DEST, account_path, "org.gnome.OnlineAccounts.PasswordBased", "GetPassword", "s", key],
            timeout=12,
        )
        if code == 0 and out.strip():
            data = json.loads(out).get("data", [])
            if data and isinstance(data[0], str):
                return data[0]
        raise RuntimeError(f"GOA password error: {err.strip() or 'Unable to read password'}")
    if shutil.which("gdbus"):
        code, out, err = _run(
            ["gdbus", "call", "--session", "--dest", GOA_DEST, "--object-path", account_path, "--method", "org.gnome.OnlineAccounts.PasswordBased.GetPassword", key],
            timeout=12,
        )
        if code == 0:
            m = re.search(r"'([^']*)'", out)
            if m:
                return m.group(1)
        raise RuntimeError(f"GOA password error: {err.strip() or 'Unable to read password'}")
    raise RuntimeError("Neither busctl nor gdbus is available")


def get_goa_access_token(account_path: str) -> str:
    if shutil.which("busctl"):
        code, out, err = _run(
            ["busctl", "--user", "--json=short", "call", GOA_DEST, account_path, "org.gnome.OnlineAccounts.OAuth2Based", "GetAccessToken"],
            timeout=12,
        )
        if code == 0 and out.strip():
            data = json.loads(out).get("data", [])
            if data and isinstance(data[0], str) and data[0]:
                return data[0]
        raise RuntimeError(f"GOA token error: {err.strip() or 'Unable to obtain OAuth2 token'}")
    if shutil.which("gdbus"):
        code, out, err = _run(
            ["gdbus", "call", "--session", "--dest", GOA_DEST, "--object-path", account_path, "--method", "org.gnome.OnlineAccounts.OAuth2Based.GetAccessToken"],
            timeout=12,
        )
        if code == 0:
            m = re.search(r"'([^']+)'", out)
            if m:
                return m.group(1)
        raise RuntimeError(f"GOA token error: {err.strip() or 'Unable to obtain OAuth2 token'}")
    raise RuntimeError("Neither busctl nor gdbus is available")


def remove_goa_account(account_path: str) -> None:
    if shutil.which("busctl"):
        _run(["busctl", "--user", "call", GOA_DEST, account_path, "org.gnome.OnlineAccounts.Account", "Remove"], timeout=8)
    elif shutil.which("gdbus"):
        _run(["gdbus", "call", "--session", "--dest", GOA_DEST, "--object-path", account_path, "--method", "org.gnome.OnlineAccounts.Account.Remove"], timeout=8)
    _invalidate()


def goa_status() -> dict[str, Any]:
    accounts = list_goa_accounts()
    avail = bool(_CACHE["avail"])
    has_ui = bool(find_goa_backend_lib()) or (shutil.which("gnome-control-center") is not None)
    return {"available": avail and has_ui, "nativeBackend": bool(find_goa_backend_lib()), "accounts": accounts}


def _close_proc(proc: subprocess.Popen[str], close_settings: bool = False) -> None:
    try:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=2)
            except Exception:
                proc.kill()
        elif close_settings and shutil.which("busctl"):
            _run(
                ["busctl", "--user", "call", "org.gnome.Settings", "/org/gnome/Settings", "org.gtk.Actions", "Activate", "sava{sv}", "quit", "0", "0"],
                timeout=3,
            )
    except Exception:
        pass


_DRIVER_NOISE_RE = re.compile(
    r"^(?:MESA:|mesa:|libEGL|libGL|vkCreate|WARNING: lavapipe|Gtk-WARNING|Gdk-WARNING|"
    r"Gsk-WARNING|Adwaita-WARNING|GLib-GObject-WARNING|Fontconfig|\(.*:\d+\):\s*(?:Gtk|Gdk|Gsk|Adwaita|GLib))",
    re.IGNORECASE,
)


def _clean_stderr(raw: str) -> str:
    kept: list[str] = []
    for line in (raw or "").splitlines():
        s = line.strip()
        if not s or _DRIVER_NOISE_RE.match(s):
            continue
        kept.append(s)
    return " ".join(kept).strip()


def _extract_helper_error(stdout_text: str, stderr_text: str) -> str:
    for line in reversed((stdout_text or "").splitlines()):
        s = line.strip()
        if not s.startswith("{"):
            continue
        try:
            obj = json.loads(s)
            if isinstance(obj, dict) and obj.get("error"):
                return str(obj["error"]).strip()
        except Exception:
            pass
    return _clean_stderr(stderr_text)


_NIX_GIO_MOD_RE = re.compile(r"/nix/store/[^\"':;\s]+/lib/gio/modules")


def _extract_gio_modules_from_wrapper(path: Path) -> list[str]:
    try:
        if not path.is_file() or path.stat().st_size > 65536:
            return []
        head = path.read_bytes()
        if not head.startswith(b"#!"):
            return []
        text = head.decode("utf-8", errors="ignore")
        return [m for m in _NIX_GIO_MOD_RE.findall(text) if Path(m).is_dir()]
    except OSError:
        return []


def _discover_gio_modules() -> list[str]:
    found: list[str] = []
    candidates: list[Path] = []
    # 1. Inspect Nix wrapper scripts and sibling lib/gio/modules from XDG_DATA_DIRS
    for base in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"):
        if not base:
            continue
        base_path = Path(base)
        candidates.append(base_path.parent / "lib" / "gio" / "modules")
        desktop = base_path / "applications" / "org.gnome.OnlineAccounts.OAuth2.desktop"
        if desktop.is_file():
            try:
                for line in desktop.read_text(encoding="utf-8", errors="ignore").splitlines():
                    if line.startswith("Exec="):
                        exe = Path(line.split("=", 1)[1].strip().split()[0])
                        found.extend(_extract_gio_modules_from_wrapper(exe))
            except OSError:
                pass
    for tool in ("gnome-control-center", "goa-daemon"):
        which = shutil.which(tool)
        if which:
            found.extend(_extract_gio_modules_from_wrapper(Path(which)))

    # 2. Check sibling gio/modules beside the resolved libgoa-backend library & system sw tree
    candidates.append(Path("/run/current-system/sw/lib/gio/modules"))
    lib_path = find_goa_backend_lib()
    if lib_path and lib_path.startswith("/"):
        candidates.append(Path(lib_path).parent / "gio" / "modules")

    for cand in candidates:
        try:
            if cand.is_dir():
                found.append(str(cand))
        except OSError:
            pass

    dedup: list[str] = []
    for item in found:
        if item and item not in dedup:
            dedup.append(item)
    return dedup


def _safe_gtk_env(extra: dict[str, str] | None = None) -> dict[str, str]:
    env = dict(os.environ)
    # Use software Cairo renderer so GTK4/Libadwaita GOA dialogs never probe Vulkan/vDRM/Mesa GPU backends.
    env.setdefault("GSK_RENDERER", "cairo")
    disabled = [x.strip() for x in env.get("GDK_DISABLE", "").split(",") if x.strip()]
    if "vulkan" not in disabled:
        disabled.append("vulkan")
    env["GDK_DISABLE"] = ",".join(disabled)

    # Wire NixOS glib-networking GIO TLS modules & CA bundle when loading libgoa-backend via bare python3.
    existing_gio = [x.strip() for x in env.get("GIO_EXTRA_MODULES", "").split(":") if x.strip()]
    for mod_dir in _discover_gio_modules():
        if mod_dir not in existing_gio:
            existing_gio.append(mod_dir)
    if existing_gio:
        env["GIO_EXTRA_MODULES"] = ":".join(existing_gio)

    if not env.get("SSL_CERT_FILE"):
        for cert in (env.get("NIX_SSL_CERT_FILE", ""), "/etc/ssl/certs/ca-certificates.crt", "/etc/ssl/certs/ca-bundle.crt"):
            if cert and Path(cert).is_file():
                env["SSL_CERT_FILE"] = cert
                break

    if extra:
        env.update(extra)
    return env


def _wait_for_account(
    proc: subprocess.Popen[str],
    match: tuple[str, ...],
    before_paths: set[str],
    wait_sec: int,
    close_settings: bool,
) -> tuple[dict[str, Any] | None, int | None, str]:
    def _find_new() -> dict[str, Any] | None:
        for acct in list_goa_accounts(fresh=True):
            if (
                acct["path"] not in before_paths
                and acct.get("providerType") in match
                and not acct.get("attentionNeeded")
                and (acct.get("hasOAuth2") or acct.get("hasPassword"))
            ):
                return acct
        return None

    deadline = time.time() + wait_sec
    while time.time() < deadline:
        time.sleep(0.8)
        added = _find_new()
        if added:
            _close_proc(proc, close_settings=close_settings)
            return added, 0, ""
        code = proc.poll()
        if code is not None:
            out = (proc.stdout.read() if proc.stdout else "").strip()
            raw_err = (proc.stderr.read() if proc.stderr else "").strip()
            err = _extract_helper_error(out, raw_err)
            time.sleep(0.6)
            added_after = _find_new()
            if added_after:
                return added_after, 0, ""
            return None, code, err
    _close_proc(proc, close_settings=close_settings)
    return None, 1, "Timed out waiting for browser sign-in"


def launch_goa_signin(provider: str, wait_sec: int = 180) -> dict[str, Any]:
    pmap = {
        "google": ("google", ("google",)),
        "microsoft": ("ms_graph", ("ms_graph", "windows_live", "exchange")),
        "ms_graph": ("ms_graph", ("ms_graph", "windows_live", "exchange")),
        "owncloud": ("owncloud", ("owncloud",)),
        "nextcloud": ("owncloud", ("owncloud",)),
        "webdav": ("webdav", ("webdav",)),
    }
    arg, match = pmap.get(provider, (provider, (provider,)))
    before_paths = {a["path"] for a in list_goa_accounts(fresh=True)}

    # 1. Preferred: direct libgoa-backend-1.0 dialog (never opens GNOME Settings!)
    helper = Path(__file__).resolve().parent / "goa_native_signin.py"
    tls_fallback = False
    last_err = ""
    if find_goa_backend_lib() and helper.is_file():
        proc = subprocess.Popen(
            [sys.executable, "-B", str(helper), arg, str(wait_sec)],
            env=_safe_gtk_env(),
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        added, code, err = _wait_for_account(proc, match, before_paths, wait_sec, close_settings=False)
        if added:
            return added
        last_err = err
        lower_err = (err or "").lower()
        tls_fallback = ("status 0" in lower_err) or ("tls support is not available" in lower_err)
        if code != 2 and not tls_fallback:
            raise RuntimeError(err or "Sign-in closed before a new account was added")

    # 2. Fallback: gnome-control-center (carries full Nix wrapper / TLS modules, auto-closed on completion)
    if shutil.which("gnome-control-center") is None:
        if tls_fallback:
            raise RuntimeError(
                f"{last_err} — install glib-networking (GIO_EXTRA_MODULES) or use Direct OAuth sign-in"
            )
        raise RuntimeError("Neither libgoa-backend-1.0 nor gnome-control-center is available")
    proc = subprocess.Popen(
        ["gnome-control-center", "online-accounts", "add", arg],
        env=_safe_gtk_env({"XDG_CURRENT_DESKTOP": "GNOME"}),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
    )
    added, code, err = _wait_for_account(proc, match, before_paths, wait_sec, close_settings=True)
    if added:
        return added
    if code and code != 0:
        raise RuntimeError(err or f"gnome-control-center exited with code {code}")
    raise RuntimeError("Sign-in closed before a new account was added")
