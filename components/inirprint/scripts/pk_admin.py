#!/usr/bin/env python3
"""PolicyKit (org.opensuse.CupsPkHelper.Mechanism) & CUPS administrative actions (stdlib only)."""

import os
import re
import shutil
import subprocess

from driver_advisor import probe_network_printer
from print_helpers import (
    build_test_pdf_file,
    parse_scanimage_list,
    print_clipboard,
    print_test_page,
    read_cups_logs,
    run_cmd,
)
from scan_ink_helpers import (
    combine_batch_pdf,
    probe_scanner_caps,
    scan_batch_page,
    scan_document,
    scan_preview,
)
from network_ink import read_network_telemetry
from usb_ink import read_usb_ink_levels, run_head_align, run_head_clean

PK_BUS = "org.opensuse.CupsPkHelper.Mechanism"


def has_pk_helper() -> bool:
    if not shutil.which("busctl"):
        return False
    try:
        res = subprocess.run(["busctl", "--system", "list", "--no-legend"], capture_output=True, text=True, timeout=1.5, check=False)
        return PK_BUS in res.stdout
    except Exception:
        return False


def pk_call(method: str, sig: str, *args: str, timeout: float = 25.0) -> tuple[bool, str]:
    if not shutil.which("busctl"):
        return False, "busctl not available"
    cmd = ["busctl", "--system", "call", PK_BUS, "/", PK_BUS, method]
    if sig:
        cmd.append(sig)
        cmd.extend(args)
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, check=False)
    if res.returncode != 0:
        return False, (res.stderr or res.stdout).strip()
    out = res.stdout.strip()
    m = re.match(r'^s\s+"(.*)"$', out)
    if m and m.group(1):
        return False, m.group(1)
    return True, out


def parse_server_settings(stdout: str) -> dict[str, str]:
    pairs = re.findall(r'"([^"]+)"\s+"((?:\\.|[^"\\])*)"', stdout)
    # First pair in `sa{ss} "" N "k" "v"...` is skipped because "" has empty key not matched by [^"]+
    settings: dict[str, str] = {}
    for k, v in pairs:
        settings[k] = v.replace('\\"', '"').replace("\\\\", "\\")
    return settings


def parse_cupsctl_output(stdout: str) -> dict[str, str]:
    settings: dict[str, str] = {}
    for line in (stdout or "").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        k = k.strip()
        if k:
            settings[k] = v.strip()
    return settings


def _settings_from_raw(raw: dict[str, str]) -> dict:
    return {
        "ok": True,
        "settings": {
            "sharePrinters": raw.get("_share_printers", "0") == "1",
            "remoteAdmin": raw.get("_remote_admin", "0") == "1",
            "remoteAny": raw.get("_remote_any", "0") == "1",
            "userCancelAny": raw.get("_user_cancel_any", "0") == "1",
            "debugLogging": raw.get("_debug_logging", "0") == "1",
            "webInterface": raw.get("WebInterface", "Yes").lower() in ("yes", "1", "true"),
            "defaultShared": raw.get("DefaultShared", "No").lower() in ("yes", "1", "true"),
        },
        "raw": raw,
    }


def get_server_settings() -> dict:
    """Read CUPS server settings without prompting PolicyKit (uses unprivileged `cupsctl`)."""
    if shutil.which("cupsctl"):
        try:
            res = subprocess.run(["cupsctl"], capture_output=True, text=True, timeout=3.0, check=False)
            if res.returncode == 0 and res.stdout.strip():
                return _settings_from_raw(parse_cupsctl_output(res.stdout))
        except Exception:
            pass
    # Fallback: read /etc/cups/cupsd.conf directly if readable (still no Polkit prompt)
    raw: dict[str, str] = {}
    try:
        with open("/etc/cups/cupsd.conf", "r", encoding="utf-8", errors="replace") as fh:
            text = fh.read()
        raw["WebInterface"] = "Yes" if re.search(r"^\s*WebInterface\s+Yes\b", text, re.I | re.M) else "No"
        raw["_debug_logging"] = "1" if re.search(r"^\s*LogLevel\s+debug\b", text, re.I | re.M) else "0"
        raw["_share_printers"] = "1" if re.search(r"^\s*Browsing\s+(On|Yes)\b", text, re.I | re.M) else "0"
        return _settings_from_raw(raw)
    except OSError:
        return _settings_from_raw({})


def set_server_settings(updates: dict[str, str]) -> dict:
    cur_res = get_server_settings()
    merged = dict(cur_res.get("raw") or {})
    merged.update(updates)
    args = [str(len(merged))]
    for k, v in merged.items():
        args.extend([str(k), str(v)])
    ok, msg = pk_call("ServerSetSettings", "a{ss}", *args)
    return {"ok": ok, "message": "CUPS server settings updated" if ok else msg, "error": "" if ok else msg}


def reset_user_options(printer: str) -> dict:
    lpopt_path = os.path.expanduser("~/.cups/lpoptions")
    if not os.path.isfile(lpopt_path):
        return {"ok": True, "message": "No user overrides to reset"}
    try:
        with open(lpopt_path, "r", encoding="utf-8", errors="replace") as fh:
            lines = fh.readlines()
        kept = []
        for line in lines:
            parts = line.split()
            if len(parts) >= 2 and parts[0] in ("Dest", "Default") and parts[1] == printer:
                continue
            kept.append(line)
        with open(lpopt_path, "w", encoding="utf-8") as fh:
            fh.writelines(kept)
        return {"ok": True, "message": "User print defaults reset"}
    except OSError as exc:
        return {"ok": False, "error": str(exc)}


def handle_action(op: str, args: list[str], meta_fn) -> dict:
    if op in ("enable", "disable") and args:
        ok, msg = pk_call("PrinterSetEnabled", "sb", args[0], "true" if op == "enable" else "false")
        if not ok:
            ok, msg = run_cmd(["cupsenable" if op == "enable" else "cupsdisable", args[0]])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op in ("accept", "reject") and args:
        ok, msg = pk_call("PrinterSetAcceptJobs", "sbs", args[0], "true" if op == "accept" else "false", "")
        if not ok:
            ok, msg = run_cmd(["cupsaccept" if op == "accept" else "cupsreject", args[0]])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "default" and args:
        ok, msg = pk_call("PrinterSetDefault", "s", args[0])
        if not ok:
            ok, msg = run_cmd(["lpoptions", "-d", args[0]])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "share" and len(args) >= 2:
        ok, msg = pk_call("PrinterSetShared", "sb", args[0], "true" if args[1] == "true" else "false")
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "rename" and len(args) >= 2:
        old_name, new_name = args[0], args[1]
        if not re.match(r"^[A-Za-z0-9._-]{1,64}$", new_name):
            return {"ok": False, "error": "Invalid printer name (use letters, digits, -, _, .)"}
        ok, msg = pk_call("PrinterRename", "ss", old_name, new_name)
        return {"ok": ok, "newName": new_name if ok else old_name, "message": msg, "error": "" if ok else msg}

    if op == "set-device" and len(args) >= 2:
        ok, msg = pk_call("PrinterSetDevice", "ss", args[0], args[1])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "set-meta" and len(args) >= 4:
        name, info, loc, policy = args[0], args[1], args[2], args[3]
        ok1, m1 = pk_call("PrinterSetInfo", "ss", name, info)
        ok2, m2 = pk_call("PrinterSetLocation", "ss", name, loc)
        ok3, m3 = pk_call("PrinterSetErrorPolicy", "ss", name, policy)
        ok = ok1 and ok2 and ok3
        err = "; ".join([m for o, m in ((ok1, m1), (ok2, m2), (ok3, m3)) if not o and m])
        return {"ok": ok, "message": "Updated" if ok else err, "error": "" if ok else err}

    if op == "set-banners" and len(args) >= 3:
        ok, msg = pk_call("PrinterSetJobSheets", "sss", args[0], args[1], args[2])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "set-users" and len(args) >= 2:
        name, mode = args[0], args[1]
        users = [u.strip() for u in (args[2] if len(args) > 2 else "").split(",") if u.strip()]
        if mode == "all" or not users:
            ok, msg = pk_call("PrinterSetUsersAllowed", "sas", name, "1", "all")
        elif mode == "deny":
            ok, msg = pk_call("PrinterSetUsersDenied", "sas", name, str(len(users)), *users)
        else:
            ok, msg = pk_call("PrinterSetUsersAllowed", "sas", name, str(len(users)), *users)
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "delete" and args:
        ok, msg = pk_call("PrinterDelete", "s", args[0])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "add" and len(args) >= 3:
        name, uri, ppd = args[0], args[1], args[2]
        info = args[3] if len(args) > 3 else name
        loc = args[4] if len(args) > 4 else ""
        auto_test = len(args) > 5 and args[5] == "true"
        if not re.match(r"^[A-Za-z0-9._-]{1,64}$", name):
            return {"ok": False, "error": "Invalid printer name (use letters, digits, -, _, .)"}
        ppd_exp = os.path.expanduser(ppd)
        if (ppd.startswith("/") or ppd.startswith("~")) and os.path.isfile(ppd_exp):
            ok, msg = pk_call("PrinterAddWithPpdFile", "sssss", name, uri, ppd_exp, info, loc)
        else:
            ok, msg = pk_call("PrinterAdd", "sssss", name, uri, ppd, info, loc)
        if ok:
            pk_call("PrinterSetEnabled", "sb", name, "true")
            pk_call("PrinterSetAcceptJobs", "sbs", name, "true", "")
            if auto_test:
                meta = meta_fn(name)
                print_test_page(name, mode="standard", info=meta)
        return {"ok": ok, "addedName": name if ok else "", "autoTested": ok and auto_test, "message": msg, "error": "" if ok else msg}

    if op == "set-driver" and len(args) >= 3:
        name, uri, ppd = args[0], args[1], args[2]
        info = args[3] if len(args) > 3 else name
        loc = args[4] if len(args) > 4 else ""
        ppd_exp = os.path.expanduser(ppd)
        if (ppd.startswith("/") or ppd.startswith("~")) and os.path.isfile(ppd_exp):
            ok, msg = pk_call("PrinterAddWithPpdFile", "sssss", name, uri, ppd_exp, info, loc)
        else:
            ok, msg = pk_call("PrinterAdd", "sssss", name, uri, ppd, info, loc)
        return {"ok": ok, "message": "Driver updated" if ok else msg, "error": "" if ok else msg}

    if op == "test-host" and args:
        return probe_network_printer(args[0])

    if op == "set-option" and len(args) >= 3:
        scope = args[3] if len(args) > 3 else "user"
        if scope == "system":
            ok, msg = pk_call("PrinterAddOptionDefault", "ssas", args[0], args[1], "1", args[2])
        else:
            ok, msg = run_cmd(["lpoptions", "-p", args[0], "-o", f"{args[1]}={args[2]}"])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "reset-options" and args:
        return reset_user_options(args[0])

    if op == "test-page" and args:
        meta = meta_fn(args[0])
        return print_test_page(args[0], mode="standard", info=meta)

    if op == "preview-pdf":
        meta = meta_fn(args[0] if args else "")
        pdf_path = build_test_pdf_file(info=meta)
        return {"ok": True, "path": pdf_path, "message": f"Generated {pdf_path}"}

    if op == "nozzle-check" and args:
        return print_test_page(args[0], mode="nozzle")

    if op == "head-clean" and args:
        meta = meta_fn(args[0]) if meta_fn else {}
        return run_head_clean(str(meta.get("brand") or ""), str(meta.get("uri") or ""))

    if op == "head-align" and args:
        meta = meta_fn(args[0]) if meta_fn else {}
        return run_head_align(str(meta.get("brand") or ""), str(meta.get("uri") or ""))

    if op == "check-ink" and args:
        meta = meta_fn(args[0]) if meta_fn else {}
        brand, uri = str(meta.get("brand") or ""), str(meta.get("uri") or "")
        model = f"{meta.get('info', '')} {meta.get('makeModel', '')} {args[0]}"
        markers = list(meta.get("markers") or [])
        if not markers:
            markers = read_usb_ink_levels(brand, uri)
        net_m, _, _, _ = read_network_telemetry(brand, uri, model, force=True)
        if not markers and net_m:
            markers = net_m
        if markers:
            return {"ok": True, "markers": markers, "message": f"Updated {len(markers)} supply level(s)"}
        return {"ok": True, "markers": [], "message": "No electronic ink sensor detected on this printer"}

    if op == "print-clipboard" and args:
        return print_clipboard(args[0])

    if op == "print-file" and len(args) >= 2:
        printer = args[0]
        files = []
        cmd = ["lp", "-d", printer]
        i = 1
        while i < len(args):
            a = args[i]
            if a == "--copies" and i + 1 < len(args) and args[i + 1].isdigit() and int(args[i + 1]) > 0:
                cmd += ["-n", args[i + 1]]
                i += 2
            elif a == "--pages" and i + 1 < len(args) and re.match(r"^[0-9,\-\s]+$", args[i + 1]):
                cmd += ["-P", args[i + 1].replace(" ", "")]
                i += 2
            elif a == "--option" and i + 1 < len(args) and ("=" in args[i + 1] or re.match(r"^[A-Za-z0-9_-]+$", args[i + 1])):
                cmd += ["-o", args[i + 1]]
                i += 2
            elif a == "--file" and i + 1 < len(args):
                files.append(os.path.expanduser(args[i + 1]))
                i += 2
            else:
                files.append(os.path.expanduser(a))
                i += 1
        missing = [f for f in files if not os.path.isfile(f)]
        if not files:
            return {"ok": False, "error": "No files specified"}
        if missing:
            return {"ok": False, "error": f"File not found: {missing[0]}"}
        cmd += ["--"] + files
        ok, msg = run_cmd(cmd)
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "job-cancel" and args:
        ok, msg = run_cmd(["cancel", args[0]])
        if not ok and args[0].isdigit():
            ok, msg = pk_call("JobCancelPurge", "ib", args[0], "false")
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op in ("job-hold", "job-release") and args:
        ok, msg = run_cmd(["lp", "-i", args[0], "-H", "hold" if op == "job-hold" else "resume"])
        if not ok and args[0].isdigit():
            ok, msg = pk_call("JobSetHoldUntil", "is", args[0], "indefinite" if op == "job-hold" else "no-hold")
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "job-restart" and args and args[0].isdigit():
        ok, msg = pk_call("JobRestart", "i", args[0])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "job-move" and len(args) >= 2:
        ok, msg = run_cmd(["lpmove", args[0], args[1]])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "purge" and args:
        ok, msg = run_cmd(["cancel", "-a", args[0]])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "scan-devices":
        if not shutil.which("scanimage"):
            return {"ok": False, "error": "scanimage not found (install sane-backends)", "scanners": []}
        try:
            res = subprocess.run(
                ["scanimage", "-L"],
                capture_output=True,
                text=True,
                timeout=30,
                check=False,
                env=dict(os.environ, LC_ALL="C"),
            )
            return {"ok": True, "scanners": parse_scanimage_list(res.stdout)}
        except subprocess.TimeoutExpired:
            return {"ok": False, "error": "Scanner discovery timed out (check USB/Wi-Fi connection)", "scanners": []}

    if op == "scan-caps":
        dev = args[0] if len(args) > 0 else ""
        return probe_scanner_caps(dev)

    if op == "scan-preview":
        mode = args[0] if len(args) > 0 else "Color"
        br = int(args[1]) if len(args) > 1 and re.match(r"^-?\d+$", args[1]) else 0
        ct = int(args[2]) if len(args) > 2 and re.match(r"^-?\d+$", args[2]) else 0
        dev = args[3] if len(args) > 3 else ""
        return scan_preview(mode=mode, brightness=br, contrast=ct, device=dev)

    if op in ("quick-scan", "scan-add-page", "scan-build-pdf"):
        pos, opts = [], {}
        idx = 0
        while idx < len(args):
            a = args[idx]
            if a in ("--brightness", "--contrast", "--ocr-lang", "--device") and idx + 1 < len(args):
                opts[a] = args[idx + 1]
                idx += 2
            elif a in ("--ocr", "--compact"):
                opts[a] = True
                idx += 1
            else:
                pos.append(a)
                idx += 1

        def _int_opt(k: str) -> int:
            raw = str(opts.get(k, "0"))
            return int(raw) if re.match(r"^-?\d+$", raw) else 0

        if op == "quick-scan":
            dpi = pos[0] if len(pos) > 0 else "150"
            mode = pos[1] if len(pos) > 1 else "Color"
            fmt = pos[2] if len(pos) > 2 else "pdf"
            paper = pos[3] if len(pos) > 3 else "full"
            source = pos[4] if len(pos) > 4 else "auto"
            dev = str(opts.get("--device") or (pos[5] if len(pos) > 5 else ""))
            return scan_document(
                dpi,
                mode,
                fmt,
                paper=paper,
                source=source,
                device=dev,
                brightness=_int_opt("--brightness"),
                contrast=_int_opt("--contrast"),
                ocr=bool(opts.get("--ocr", False)),
                ocr_lang=str(opts.get("--ocr-lang") or "eng"),
                compact=bool(opts.get("--compact", False)),
            )

        if op == "scan-add-page":
            dpi = pos[0] if len(pos) > 0 else "150"
            mode = pos[1] if len(pos) > 1 else "Color"
            paper = pos[2] if len(pos) > 2 else "full"
            source = pos[3] if len(pos) > 3 else "auto"
            dev = str(opts.get("--device") or (pos[4] if len(pos) > 4 else ""))
            return scan_batch_page(
                dpi,
                mode,
                paper=paper,
                source=source,
                device=dev,
                brightness=_int_opt("--brightness"),
                contrast=_int_opt("--contrast"),
            )

        if op == "scan-build-pdf" and len(pos) >= 2:
            return combine_batch_pdf(
                pos[1:],
                paper=pos[0],
                ocr=bool(opts.get("--ocr", False)),
                ocr_lang=str(opts.get("--ocr-lang") or "eng"),
                compact=bool(opts.get("--compact", False)),
            )

    if op == "class-add" and len(args) >= 2:
        cname, pname = args[0], args[1]
        if not re.match(r"^[A-Za-z0-9._-]{1,64}$", cname):
            return {"ok": False, "error": "Invalid class name"}
        ok, msg = pk_call("ClassAddPrinter", "ss", cname, pname)
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "class-remove" and len(args) >= 2:
        ok, msg = pk_call("ClassDeletePrinter", "ss", args[0], args[1])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "class-delete" and args:
        ok, msg = pk_call("ClassDelete", "s", args[0])
        return {"ok": ok, "message": msg, "error": "" if ok else msg}

    if op == "cups-logs":
        return read_cups_logs()

    if op == "server-get":
        return get_server_settings()

    if op == "server-set" and len(args) >= 2:
        updates = {}
        i = 0
        while i + 1 < len(args):
            updates[args[i]] = args[i + 1]
            i += 2
        return set_server_settings(updates)

    return {"ok": False, "error": f"Unknown action: {op}"}
