#!/usr/bin/env python3
"""Main CLI backend for iNiRCalendar (JSON over stdout, stdlib only)."""

from __future__ import annotations

import datetime as dt
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from caldav_client import add_caldav_account, delete_caldav_event, delete_goa_caldav_event, list_goa_caldav_accounts, load_caldav_store, load_goa_caldav_cache, remove_caldav_account, save_caldav_event, save_caldav_store, save_goa_caldav_cache, save_goa_caldav_event, sync_caldav_accounts, sync_goa_caldav_accounts  # noqa: E402
from goa_bridge import find_goa_account_by_id, goa_status, launch_goa_signin, remove_goa_account  # noqa: E402
from google_calendar import delete_google_event, disconnect_google, list_google_accounts, save_google_event, start_oauth_flow, sync_google_calendars  # noqa: E402
from ics_codec import export_local_to_ics, import_ics_into_local, sync_ics_store_feeds  # noqa: E402
from microsoft_calendar import delete_ms_event, disconnect_microsoft, list_ms_accounts, load_ms_auth, load_ms_cache, save_ms_auth, save_ms_cache, save_ms_event, start_ms_oauth, sync_ms_calendars  # noqa: E402
from storage import PRESET_COLORS, expand_local_events, load_broker_config, load_google_auth, load_google_cache, load_ics_store, load_local_store, new_id, parse_iso_dt, save_broker_config, save_google_auth, save_google_cache, save_ics_store, save_local_store, write_widget_feed  # noqa: E402
from tasks_backend import build_tasks_snapshot, delete_local_tasklist, delete_task, save_local_tasklist, save_task, sync_google_tasks, sync_microsoft_todo, toggle_task  # noqa: E402


def _window_bounds(args: dict[str, Any]) -> tuple[dt.datetime, dt.datetime]:
    now = dt.datetime.now()
    start = parse_iso_dt(str(args.get("start", ""))) or (now - dt.timedelta(days=120))
    end = parse_iso_dt(str(args.get("end", ""))) or (now + dt.timedelta(days=400))
    return start, end


def _build_snapshot(args: dict[str, Any]) -> dict[str, Any]:
    win_start, win_end = _window_bounds(args)
    local = load_local_store()
    ics_store = load_ics_store()
    google_auth = load_google_auth()
    google_cache = load_google_cache()
    ms_auth = load_ms_auth()
    ms_cache = load_ms_cache()
    caldav_store = load_caldav_store()

    local_cals = local.get("calendars", [])
    local_map = {c["id"]: c for c in local_cals}
    local_events = expand_local_events(local.get("events", []), win_start, win_end, local_map)

    ics_cals = [
        {
            "id": f["id"], "name": f.get("name", "ICS"), "url": f.get("url", ""),
            "color": f.get("color", PRESET_COLORS[2]["hex"]), "provider": "ics", "writable": False,
            "visible": bool(f.get("visible", True)),
            "lastSync": ics_store.get("statuses", {}).get(f["id"], {}).get("lastSync", ""),
            "error": ics_store.get("statuses", {}).get(f["id"], {}).get("error", ""),
        }
        for f in ics_store.get("feeds", [])
    ]

    caldav_cals = [
        {
            "id": a["id"], "name": a.get("name", "CalDAV"), "url": a.get("url", ""), "username": a.get("username", ""),
            "color": a.get("color", PRESET_COLORS[4]["hex"]), "provider": "caldav", "writable": True,
            "visible": bool(a.get("visible", True)),
            "lastSync": caldav_store.get("statuses", {}).get(a["id"], {}).get("lastSync", ""),
            "error": caldav_store.get("statuses", {}).get(a["id"], {}).get("error", ""),
        }
        for a in caldav_store.get("accounts", [])
    ]

    goa = goa_status()
    google_accounts = list_google_accounts()
    ms_accounts = list_ms_accounts()
    goa_caldav_accounts = list_goa_caldav_accounts()
    google_connected = bool(google_accounts)
    ms_connected = bool(ms_accounts)
    goa_caldav_cache = load_goa_caldav_cache()

    google_cals = google_cache.get("calendars", []) if google_connected else []
    google_events = google_cache.get("events", []) if google_connected else []
    ms_cals = ms_cache.get("calendars", []) if ms_connected else []
    ms_events = ms_cache.get("events", []) if ms_connected else []
    goa_dav_cals = goa_caldav_cache.get("calendars", []) if goa_caldav_accounts else []
    goa_dav_events = goa_caldav_cache.get("events", []) if goa_caldav_accounts else []

    all_events = local_events + google_events + ms_events + goa_dav_events + caldav_store.get("events", []) + ics_store.get("events", [])
    all_events.sort(key=lambda e: (str(e.get("start", "")), str(e.get("title", ""))))

    tasks_snap = build_tasks_snapshot(google_connected, ms_connected)
    broker = load_broker_config()
    all_cals = local_cals + google_cals + ms_cals + goa_dav_cals + caldav_cals + ics_cals
    write_widget_feed(all_cals, all_events, tasks_snap["tasks"])

    return {
        "ok": True,
        "colors": PRESET_COLORS,
        "calendars": all_cals,
        "events": all_events,
        "taskLists": tasks_snap["taskLists"],
        "tasks": tasks_snap["tasks"],
        "goa": {"available": bool(goa["available"])},
        "broker": broker,
        "googleAccounts": google_accounts,
        "microsoftAccounts": ms_accounts,
        "goaCaldavAccounts": goa_caldav_accounts,
        "google": {
            "connected": google_connected,
            "email": str(google_accounts[0]["email"] if google_accounts else ""),
            "count": len(google_accounts),
            "clientId": str(google_auth.get("clientId", "")), "hasClientSecret": bool(google_auth.get("clientSecret", "")),
            "lastSync": str(google_cache.get("lastSync", "")), "error": str(google_cache.get("error", "")),
        },
        "microsoft": {
            "connected": ms_connected,
            "email": str(ms_accounts[0]["email"] if ms_accounts else ""),
            "count": len(ms_accounts),
            "clientId": str(ms_auth.get("clientId", "")),
            "lastSync": str(ms_cache.get("lastSync", "")), "error": str(ms_cache.get("error", "")),
        },
        "icsCount": len(ics_cals),
        "caldavCount": len(caldav_cals) + len(goa_dav_cals),
    }


def _sync_ics_feeds(win_start: dt.datetime, win_end: dt.datetime) -> list[str]:
    ics_store = load_ics_store()
    errors = sync_ics_store_feeds(ics_store, win_start, win_end, PRESET_COLORS[2]["hex"])
    save_ics_store(ics_store)
    return errors


def _sync_cloud_bundle(
    win_start: dt.datetime,
    win_end: dt.datetime,
    sync_cal_fn: Any,
    sync_task_fn: Any,
    load_fn: Any,
    save_fn: Any,
    label: str,
) -> list[str]:
    errs: list[str] = []
    try:
        sync_cal_fn(win_start, win_end)
    except Exception as exc:
        cache = load_fn()
        cache["error"] = str(exc)
        save_fn(cache)
        errs.append(f"{label}: {exc}")
    try:
        sync_task_fn()
    except Exception:
        pass
    return errs


def _cmd_sync(args: dict[str, Any]) -> dict[str, Any]:
    win_start, win_end = _window_bounds(args)
    target = str(args.get("provider", "all"))
    jobs: list[Any] = []

    if target in ("all", "ics"):
        jobs.append(lambda: _sync_ics_feeds(win_start, win_end))
    if target in ("all", "caldav", "owncloud", "webdav"):
        jobs.append(lambda: sync_caldav_accounts(win_start, win_end))
        jobs.append(lambda: sync_goa_caldav_accounts(win_start, win_end))
    if target in ("all", "google") and list_google_accounts(fresh=True):
        jobs.append(lambda: _sync_cloud_bundle(win_start, win_end, sync_google_calendars, sync_google_tasks, load_google_cache, save_google_cache, "Google Calendar"))
    if target in ("all", "microsoft") and list_ms_accounts(fresh=True):
        jobs.append(lambda: _sync_cloud_bundle(win_start, win_end, sync_ms_calendars, sync_microsoft_todo, load_ms_cache, save_ms_cache, "Microsoft Calendar"))

    errors: list[str] = []
    if len(jobs) == 1:
        errors.extend(jobs[0]())
    elif jobs:
        with ThreadPoolExecutor(max_workers=len(jobs)) as pool:
            for chunk in pool.map(lambda fn: fn(), jobs):
                errors.extend(chunk)

    snap = _build_snapshot(args)
    snap["syncErrors"] = errors
    return snap


def _cmd_event_save(args: dict[str, Any]) -> dict[str, Any]:
    ev = args.get("event", {})
    if not isinstance(ev, dict):
        raise RuntimeError("Missing event payload")
    cal_id = str(ev.get("calendarId", "local_personal"))
    win_start, win_end = _window_bounds(args)

    if cal_id.startswith("google:"):
        save_google_event(ev, win_start, win_end)
        return _build_snapshot(args)

    if cal_id.startswith("ms:"):
        save_ms_event(ev)
        return _build_snapshot(args)

    if cal_id.startswith("goacal:"):
        save_goa_caldav_event(ev, win_start, win_end)
        return _build_snapshot(args)

    if cal_id.startswith("caldav_"):
        save_caldav_event(ev, win_start, win_end)
        return _build_snapshot(args)

    local = load_local_store()
    events = local["events"]
    master_id = str(ev.get("masterId") or ev.get("id") or "").strip()
    if "@" in master_id:
        master_id = master_id.split("@", 1)[0]
    if not master_id:
        master_id = new_id("evt")

    record = {
        "id": master_id,
        "uid": str(ev.get("uid") or f"{master_id}@inircalendar"),
        "calendarId": cal_id,
        "title": str(ev.get("title") or "(No title)").strip(),
        "description": str(ev.get("description") or "").strip(),
        "location": str(ev.get("location") or "").strip(),
        "start": str(ev.get("start", "")),
        "end": str(ev.get("end", "")),
        "allDay": bool(ev.get("allDay", False)),
        "color": str(ev.get("color") or ""),
        "recurrence": str(ev.get("recurrence") or "none").lower(),
        "recurrenceUntil": str(ev.get("recurrenceUntil") or ""),
        "reminderMinutes": int(ev.get("reminderMinutes", 0) or 0),
    }

    idx = next((i for i, item in enumerate(events) if item.get("id") == master_id), -1)
    if idx >= 0:
        events[idx] = record
    else:
        events.append(record)
    save_local_store(local)
    return _build_snapshot(args)


def _cmd_event_delete(args: dict[str, Any]) -> dict[str, Any]:
    cal_id = str(args.get("calendarId", ""))
    master_id = str(args.get("masterId") or args.get("id") or "")
    remote_id = str(args.get("remoteEventId") or "")

    if cal_id.startswith("google:"):
        if not remote_id:
            raise RuntimeError("Missing Google event ID")
        delete_google_event(cal_id, remote_id)
        return _build_snapshot(args)

    if cal_id.startswith("ms:"):
        if not remote_id:
            raise RuntimeError("Missing Microsoft event ID")
        delete_ms_event(cal_id, remote_id)
        return _build_snapshot(args)

    if cal_id.startswith("goacal:"):
        delete_goa_caldav_event(cal_id, remote_id)
        return _build_snapshot(args)

    if cal_id.startswith("caldav_"):
        delete_caldav_event(cal_id, remote_id)
        return _build_snapshot(args)

    if "@" in master_id:
        master_id = master_id.split("@", 1)[0]
    local = load_local_store()
    local["events"] = [e for e in local["events"] if e.get("id") != master_id]
    save_local_store(local)
    return _build_snapshot(args)


def _cmd_cal_save(args: dict[str, Any]) -> dict[str, Any]:
    local = load_local_store()
    cal_id = str(args.get("id") or "").strip() or new_id("local")
    name = str(args.get("name") or "Calendar").strip()
    color = str(args.get("color") or PRESET_COLORS[0]["hex"]).strip()
    visible = bool(args.get("visible", True))

    cals = local["calendars"]
    idx = next((i for i, c in enumerate(cals) if c.get("id") == cal_id), -1)
    record = {"id": cal_id, "name": name, "color": color, "provider": "local", "writable": True, "visible": visible}
    if idx >= 0:
        cals[idx] = record
    else:
        cals.append(record)
    save_local_store(local)
    return _build_snapshot(args)


def _set_cals_visibility(ids: set[str], visible: bool) -> None:
    if any(i.startswith("google:") for i in ids):
        cache = load_google_cache()
        for c in cache.get("calendars", []):
            if c.get("id") in ids:
                c["visible"] = visible
        save_google_cache(cache)
    if any(i.startswith("ms:") for i in ids):
        cache = load_ms_cache()
        for c in cache.get("calendars", []):
            if c.get("id") in ids:
                c["visible"] = visible
        save_ms_cache(cache)
    if any(i.startswith("goacal:") for i in ids):
        cache = load_goa_caldav_cache()
        for c in cache.get("calendars", []):
            if c.get("id") in ids:
                c["visible"] = visible
        save_goa_caldav_cache(cache)
    if any(i.startswith("caldav_") for i in ids):
        store = load_caldav_store()
        for a in store.get("accounts", []):
            if a.get("id") in ids:
                a["visible"] = visible
        save_caldav_store(store)
    if any(i.startswith("ics_") for i in ids):
        ics = load_ics_store()
        for f in ics.get("feeds", []):
            if f.get("id") in ids:
                f["visible"] = visible
        save_ics_store(ics)
    if any(not i.startswith(("google:", "ms:", "goacal:", "caldav_", "ics_")) for i in ids):
        local = load_local_store()
        for c in local.get("calendars", []):
            if c.get("id") in ids:
                c["visible"] = visible
        save_local_store(local)


def _cmd_cal_toggle(args: dict[str, Any]) -> dict[str, Any]:
    raw_ids = args.get("ids")
    ids = {str(x) for x in raw_ids} if isinstance(raw_ids, list) else {str(args.get("id", ""))}
    _set_cals_visibility({i for i in ids if i}, bool(args.get("visible", True)))
    return _build_snapshot(args)


def _cmd_cal_delete(args: dict[str, Any]) -> dict[str, Any]:
    cal_id = str(args.get("id", ""))
    local = load_local_store()
    if len(local["calendars"]) <= 1:
        raise RuntimeError("At least one local calendar must remain")
    local["calendars"] = [c for c in local["calendars"] if c.get("id") != cal_id]
    local["events"] = [e for e in local["events"] if e.get("calendarId") != cal_id]
    save_local_store(local)
    return _build_snapshot(args)


def _cmd_ics_add(args: dict[str, Any]) -> dict[str, Any]:
    url = str(args.get("url") or "").strip()
    name = str(args.get("name") or "Subscribed Calendar").strip()
    color = str(args.get("color") or PRESET_COLORS[2]["hex"]).strip()
    if not url.startswith(("https://", "http://")):
        raise RuntimeError("ICS URL must start with https:// or http://")
    ics_store = load_ics_store()
    ics_store["feeds"].append({"id": new_id("ics"), "name": name, "url": url, "color": color, "visible": True})
    save_ics_store(ics_store)
    win_start, win_end = _window_bounds(args)
    errors = _sync_ics_feeds(win_start, win_end)
    snap = _build_snapshot(args)
    snap["syncErrors"] = errors
    return snap


def _cmd_ics_remove(args: dict[str, Any]) -> dict[str, Any]:
    fid = str(args.get("id", ""))
    ics_store = load_ics_store()
    ics_store["feeds"] = [f for f in ics_store["feeds"] if f.get("id") != fid]
    ics_store["events"] = [e for e in ics_store["events"] if e.get("calendarId") != fid]
    ics_store.get("statuses", {}).pop(fid, None)
    save_ics_store(ics_store)
    return _build_snapshot(args)


def _cmd_ics_import(args: dict[str, Any]) -> dict[str, Any]:
    local = load_local_store()
    added = import_ics_into_local(str(args.get("path", "")), str(args.get("calendarId") or "local_personal"), local, new_id)
    save_local_store(local)
    snap = _build_snapshot(args)
    snap["importedCount"] = added
    return snap


def _cmd_ics_export(args: dict[str, Any]) -> dict[str, Any]:
    return export_local_to_ics(str(args.get("path", "")), str(args.get("calendarId") or ""), load_local_store())


def _cmd_google_save_creds(args: dict[str, Any]) -> dict[str, Any]:
    auth = load_google_auth()
    auth["clientId"] = str(args.get("clientId") or "").strip()
    if "clientSecret" in args:
        auth["clientSecret"] = str(args.get("clientSecret") or "").strip()
    save_google_auth(auth)
    return _build_snapshot(args)


def _cmd_broker_save(args: dict[str, Any]) -> dict[str, Any]:
    import urllib.request
    url = str(args.get("url") or "").strip().rstrip("/")
    if not url:
        save_broker_config({"url": "", "googleReady": False, "microsoftReady": False})
        return _build_snapshot(args)
    if not url.startswith(("https://", "http://")):
        raise RuntimeError("OAuth Broker URL must start with https://")
    req = urllib.request.Request(f"{url}/health", headers={"User-Agent": "iNiRCalendar/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            info = json.loads(resp.read().decode("utf-8", errors="replace"))
    except Exception as exc:
        raise RuntimeError(f"Could not reach OAuth Broker ({url}/health): {exc}") from exc
    if not info.get("ok"):
        raise RuntimeError("OAuth Broker health check returned not ok")
    provs = info.get("providers") or {}
    save_broker_config({
        "url": url,
        "googleReady": bool(provs.get("google", False)),
        "microsoftReady": bool(provs.get("microsoft", False)),
    })
    return _build_snapshot(args)


def _cmd_google_connect(args: dict[str, Any]) -> dict[str, Any]:
    auth = load_google_auth()
    cid = str(args.get("clientId") or auth.get("clientId") or "").strip()
    csec = str(args.get("clientSecret") if "clientSecret" in args else auth.get("clientSecret") or "").strip()
    burl = str(args.get("brokerUrl") or load_broker_config().get("url") or "").strip()
    start_oauth_flow(cid, csec, burl)
    win_start, win_end = _window_bounds(args)
    sync_google_calendars(win_start, win_end)
    try:
        sync_google_tasks()
    except Exception:
        pass
    return _build_snapshot(args)


def _disconnect_provider(provider: str, args: dict[str, Any]) -> dict[str, Any]:
    acct_id = str(args.get("accountId") or "").strip()
    acct_path = str(args.get("accountPath") or "").strip()
    is_google = provider == "google"
    list_fn = list_google_accounts if is_google else list_ms_accounts
    if acct_path or (acct_id and acct_id != "oauth"):
        path = acct_path or str((find_goa_account_by_id(acct_id, fresh=True) or {}).get("path") or "")
        if path:
            remove_goa_account(path)
    elif acct_id == "oauth":
        disconnect_google() if is_google else disconnect_microsoft()
    else:
        for a in list_fn(fresh=True):
            if a.get("path"):
                remove_goa_account(a["path"])
        disconnect_google() if is_google else disconnect_microsoft()

    win_start, win_end = _window_bounds(args)
    if list_fn(fresh=True):
        try:
            sync_google_calendars(win_start, win_end) if is_google else sync_ms_calendars(win_start, win_end)
        except Exception:
            pass
        try:
            sync_google_tasks() if is_google else sync_microsoft_todo()
        except Exception:
            pass
    else:
        (save_google_cache if is_google else save_ms_cache)({"calendars": [], "events": [], "lastSync": "", "error": ""})
    return _build_snapshot(args)


def _cmd_google_disconnect(args: dict[str, Any]) -> dict[str, Any]:
    return _disconnect_provider("google", args)


def _cmd_ms_disconnect(args: dict[str, Any]) -> dict[str, Any]:
    return _disconnect_provider("microsoft", args)


def _cmd_goa_signin(args: dict[str, Any]) -> dict[str, Any]:
    provider = str(args.get("provider") or "google").lower()
    launch_goa_signin(provider)
    win_start, win_end = _window_bounds(args)
    if provider == "google":
        sync_google_calendars(win_start, win_end)
        try:
            sync_google_tasks()
        except Exception:
            pass
    elif provider in ("microsoft", "ms_graph"):
        sync_ms_calendars(win_start, win_end)
        try:
            sync_microsoft_todo()
        except Exception:
            pass
    elif provider in ("owncloud", "nextcloud", "webdav"):
        sync_goa_caldav_accounts(win_start, win_end)
    return _build_snapshot(args)


def _cmd_ms_save_creds(args: dict[str, Any]) -> dict[str, Any]:
    auth = load_ms_auth()
    auth["clientId"] = str(args.get("clientId") or "").strip()
    save_ms_auth(auth)
    return _build_snapshot(args)


def _cmd_ms_connect(args: dict[str, Any]) -> dict[str, Any]:
    auth = load_ms_auth()
    cid = str(args.get("clientId") or auth.get("clientId") or "").strip()
    burl = str(args.get("brokerUrl") or load_broker_config().get("url") or "").strip()
    start_ms_oauth(cid, burl)
    win_start, win_end = _window_bounds(args)
    sync_ms_calendars(win_start, win_end)
    try:
        sync_microsoft_todo()
    except Exception:
        pass
    return _build_snapshot(args)


def _cmd_caldav_add(args: dict[str, Any]) -> dict[str, Any]:
    add_caldav_account(str(args.get("name") or "CalDAV"), str(args.get("url") or ""), str(args.get("username") or ""), str(args.get("password") or ""), str(args.get("color") or PRESET_COLORS[4]["hex"]))
    win_start, win_end = _window_bounds(args)
    errors = sync_caldav_accounts(win_start, win_end)
    snap = _build_snapshot(args)
    snap["syncErrors"] = errors
    return snap

def _cmd_caldav_remove(args: dict[str, Any]) -> dict[str, Any]:
    cid = str(args.get("id") or "")
    if cid.startswith("/org/gnome/OnlineAccounts/") or cid.startswith("account_"):
        path = cid if cid.startswith("/") else str((find_goa_account_by_id(cid, fresh=True) or {}).get("path") or "")
        if path:
            remove_goa_account(path)
        win_start, win_end = _window_bounds(args)
        sync_goa_caldav_accounts(win_start, win_end)
        return _build_snapshot(args)
    remove_caldav_account(cid)
    return _build_snapshot(args)


def _cmd_task_save(args: dict[str, Any]) -> dict[str, Any]:
    save_task(args.get("task", {}))
    return _build_snapshot(args)

def _cmd_task_toggle(args: dict[str, Any]) -> dict[str, Any]:
    toggle_task(str(args.get("listId") or ""), str(args.get("id") or ""), str(args.get("remoteTaskId") or ""), bool(args.get("completed", False)))
    return _build_snapshot(args)

def _cmd_task_delete(args: dict[str, Any]) -> dict[str, Any]:
    delete_task(str(args.get("listId") or ""), str(args.get("id") or ""), str(args.get("remoteTaskId") or ""))
    return _build_snapshot(args)

def _cmd_tasklist_save(args: dict[str, Any]) -> dict[str, Any]:
    save_local_tasklist(str(args.get("name") or "Tasks"), str(args.get("color") or PRESET_COLORS[6]["hex"]))
    return _build_snapshot(args)

def _cmd_tasklist_delete(args: dict[str, Any]) -> dict[str, Any]:
    delete_local_tasklist(str(args.get("id") or ""))
    return _build_snapshot(args)


DISPATCH = {
    "load": _build_snapshot, "sync": _cmd_sync, "event_save": _cmd_event_save, "event_delete": _cmd_event_delete,
    "cal_save": _cmd_cal_save, "cal_toggle": _cmd_cal_toggle, "cal_delete": _cmd_cal_delete,
    "ics_add": _cmd_ics_add, "ics_remove": _cmd_ics_remove, "ics_import": _cmd_ics_import, "ics_export": _cmd_ics_export,
    "broker_save": _cmd_broker_save, "goa_signin": _cmd_goa_signin, "caldav_add": _cmd_caldav_add, "caldav_remove": _cmd_caldav_remove,
    "google_save_creds": _cmd_google_save_creds, "google_connect": _cmd_google_connect, "google_disconnect": _cmd_google_disconnect,
    "ms_save_creds": _cmd_ms_save_creds, "ms_connect": _cmd_ms_connect, "ms_disconnect": _cmd_ms_disconnect,
    "task_save": _cmd_task_save, "task_toggle": _cmd_task_toggle, "task_delete": _cmd_task_delete,
    "tasklist_save": _cmd_tasklist_save, "tasklist_delete": _cmd_tasklist_delete,
}


def main() -> int:
    if len(sys.argv) < 2:
        print(json.dumps({"ok": False, "error": "Missing command"}), file=sys.stderr)
        return 1
    cmd = sys.argv[1]
    raw_payload = sys.argv[2] if len(sys.argv) > 2 else "{}"
    try:
        args = json.loads(raw_payload) if raw_payload.strip() else {}
    except json.JSONDecodeError as exc:
        print(json.dumps({"ok": False, "error": f"Invalid JSON payload: {exc}"}), file=sys.stderr)
        return 1

    handler = DISPATCH.get(cmd)
    if not handler:
        print(json.dumps({"ok": False, "error": f"Unknown command: {cmd}"}), file=sys.stderr)
        return 1

    try:
        result = handler(args)
        print(json.dumps(result, ensure_ascii=False))
        return 0
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
