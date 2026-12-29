#!/usr/bin/env python3
"""Direct libgoa-backend-1.0 sign-in helper (pure Python stdlib ctypes, no gnome-control-center)."""

from __future__ import annotations

import ctypes
import ctypes.util
import json
import os
import sys
from pathlib import Path


class _GError(ctypes.Structure):
    _fields_ = [
        ("domain", ctypes.c_uint32),
        ("code", ctypes.c_int32),
        ("message", ctypes.c_char_p),
    ]


def find_goa_backend_lib() -> str | None:
    candidates: list[str] = []
    # 1. Discover from GOA OAuth2 desktop entry (works cleanly on NixOS & standard distros)
    for base in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"):
        if not base:
            continue
        desktop = Path(base) / "applications" / "org.gnome.OnlineAccounts.OAuth2.desktop"
        if desktop.is_file():
            try:
                for line in desktop.read_text(encoding="utf-8", errors="ignore").splitlines():
                    if line.startswith("Exec="):
                        exe = Path(line.split("=", 1)[1].strip().split()[0])
                        for name in ("libgoa-backend-1.0.so.2", "libgoa-backend-1.0.so.1"):
                            lib = exe.parent.parent / "lib" / name
                            if lib.is_file():
                                candidates.append(str(lib))
            except OSError:
                pass

    # 2. Standard system library search (Arch, Fedora, Ubuntu, Debian, etc.)
    for name in ("libgoa-backend-1.0.so.2", "libgoa-backend-1.0.so.1"):
        candidates.append(name)
    found = ctypes.util.find_library("goa-backend-1.0")
    if found:
        candidates.append(found)

    seen: set[str] = set()
    for cand in candidates:
        if cand in seen:
            continue
        seen.add(cand)
        try:
            ctypes.CDLL(cand)
            return cand
        except OSError:
            continue
    return None


def _load_symbols(lib_path: str) -> ctypes.CDLL:
    # RTLD_GLOBAL exposes libgoa-backend's DT_NEEDED deps (libgoa, libadwaita, libgtk-4, libgio, libglib)
    ctypes.CDLL(lib_path, mode=ctypes.RTLD_GLOBAL)
    sym = ctypes.CDLL(None)

    sym.g_main_loop_new.argtypes = [ctypes.c_void_p, ctypes.c_int]
    sym.g_main_loop_new.restype = ctypes.c_void_p
    sym.g_main_loop_run.argtypes = [ctypes.c_void_p]
    sym.g_main_loop_run.restype = None
    sym.g_main_loop_quit.argtypes = [ctypes.c_void_p]
    sym.g_main_loop_quit.restype = None
    sym.g_main_loop_unref.argtypes = [ctypes.c_void_p]
    sym.g_main_loop_unref.restype = None

    sym.g_timeout_add_seconds.argtypes = [ctypes.c_uint, ctypes.c_void_p, ctypes.c_void_p]
    sym.g_timeout_add_seconds.restype = ctypes.c_uint
    sym.g_error_free.argtypes = [ctypes.POINTER(_GError)]
    sym.g_error_free.restype = None
    sym.g_object_unref.argtypes = [ctypes.c_void_p]
    sym.g_object_unref.restype = None

    if hasattr(sym, "adw_init"):
        sym.adw_init.argtypes = []
        sym.adw_init.restype = None
    if hasattr(sym, "gtk_init"):
        sym.gtk_init.argtypes = []
        sym.gtk_init.restype = None

    sym.goa_client_new_sync.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(_GError))]
    sym.goa_client_new_sync.restype = ctypes.c_void_p
    sym.goa_provider_get_for_provider_type.argtypes = [ctypes.c_char_p]
    sym.goa_provider_get_for_provider_type.restype = ctypes.c_void_p
    sym.goa_provider_add_account.argtypes = [
        ctypes.c_void_p,
        ctypes.c_void_p,
        ctypes.c_void_p,
        ctypes.c_void_p,
        ctypes.c_void_p,
        ctypes.c_void_p,
    ]
    sym.goa_provider_add_account.restype = None
    sym.goa_provider_add_account_finish.argtypes = [
        ctypes.c_void_p,
        ctypes.c_void_p,
        ctypes.POINTER(ctypes.POINTER(_GError)),
    ]
    sym.goa_provider_add_account_finish.restype = ctypes.c_void_p
    return sym


def _emit_error(message: str) -> None:
    print(json.dumps({"ok": False, "error": message}))
    print(message, file=sys.stderr)


def run_signin(provider_type: str, timeout_sec: int = 180) -> int:
    lib_path = find_goa_backend_lib()
    if not lib_path:
        _emit_error("libgoa-backend-1.0 not found")
        return 2

    try:
        sym = _load_symbols(lib_path)
    except Exception as exc:
        _emit_error(f"Failed to bind libgoa-backend symbols: {exc}")
        return 2

    if hasattr(sym, "adw_init"):
        sym.adw_init()
    elif hasattr(sym, "gtk_init"):
        sym.gtk_init()

    err = ctypes.POINTER(_GError)()
    client = sym.goa_client_new_sync(None, ctypes.byref(err))
    if not client:
        msg = err.contents.message.decode("utf-8", errors="replace") if err else "Unable to connect to GOA daemon"
        if err:
            sym.g_error_free(err)
        _emit_error(msg)
        return 1

    provider = sym.goa_provider_get_for_provider_type(provider_type.encode("utf-8"))
    if not provider:
        sym.g_object_unref(client)
        _emit_error(f"Unsupported GOA provider: {provider_type}")
        return 1

    loop = sym.g_main_loop_new(None, 0)
    outcome: dict[str, str | bool] = {"ok": False, "error": "Sign-in cancelled"}

    async_cb_type = ctypes.CFUNCTYPE(None, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
    timeout_cb_type = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p)

    @async_cb_type
    def _on_done(_source: int, result: int, _ud: int) -> None:
        fin_err = ctypes.POINTER(_GError)()
        obj = sym.goa_provider_add_account_finish(provider, result, ctypes.byref(fin_err))
        if obj:
            outcome["ok"] = True
            outcome["error"] = ""
            sym.g_object_unref(obj)
        else:
            msg = fin_err.contents.message.decode("utf-8", errors="replace") if fin_err else "Sign-in cancelled"
            if fin_err:
                sym.g_error_free(fin_err)
            outcome["ok"] = False
            outcome["error"] = msg
        sym.g_main_loop_quit(loop)

    @timeout_cb_type
    def _on_timeout(_ud: int) -> int:
        outcome["ok"] = False
        outcome["error"] = "Timed out waiting for browser sign-in"
        sym.g_main_loop_quit(loop)
        return 0

    sym.g_timeout_add_seconds(max(10, int(timeout_sec)), ctypes.cast(_on_timeout, ctypes.c_void_p), None)
    sym.goa_provider_add_account(provider, client, None, None, ctypes.cast(_on_done, ctypes.c_void_p), None)
    sym.g_main_loop_run(loop)

    sym.g_main_loop_unref(loop)
    sym.g_object_unref(provider)
    sym.g_object_unref(client)

    if outcome["ok"]:
        print(json.dumps({"ok": True}))
        return 0
    _emit_error(str(outcome["error"]))
    return 1


def main() -> int:
    if len(sys.argv) >= 2 and sys.argv[1] == "--probe":
        lib_path = find_goa_backend_lib()
        if not lib_path:
            print(json.dumps({"available": False}))
            return 1
        try:
            sym = _load_symbols(lib_path)
            ok = all(
                hasattr(sym, fn)
                for fn in ("goa_client_new_sync", "goa_provider_get_for_provider_type", "goa_provider_add_account", "goa_provider_add_account_finish", "g_main_loop_new")
            )
            print(json.dumps({"available": ok, "lib": lib_path}))
            return 0 if ok else 1
        except Exception as exc:
            print(json.dumps({"available": False, "error": str(exc)}))
            return 1

    provider = sys.argv[1] if len(sys.argv) >= 2 else "google"
    timeout = int(sys.argv[2]) if len(sys.argv) >= 3 else 180
    return run_signin(provider, timeout)


if __name__ == "__main__":
    sys.exit(main())
