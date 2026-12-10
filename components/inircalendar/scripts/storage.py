#!/usr/bin/env python3
"""Local storage, caching, palette, and recurrence expansion for iNiRCalendar."""

from __future__ import annotations

import calendar
import datetime as dt
import json
import os
import re
import stat
import uuid
from pathlib import Path
from typing import Any

PRESET_COLORS = [
    {"id": "11", "name": "Tomato", "hex": "#D50000"},
    {"id": "4", "name": "Flamingo", "hex": "#E67C73"},
    {"id": "6", "name": "Tangerine", "hex": "#F4511E"},
    {"id": "5", "name": "Banana", "hex": "#F6BF26"},
    {"id": "2", "name": "Sage", "hex": "#33B679"},
    {"id": "10", "name": "Basil", "hex": "#0B8043"},
    {"id": "7", "name": "Peacock", "hex": "#039BE5"},
    {"id": "9", "name": "Blueberry", "hex": "#3F51B5"},
    {"id": "1", "name": "Lavender", "hex": "#7986CB"},
    {"id": "3", "name": "Grape", "hex": "#8E24AA"},
    {"id": "8", "name": "Graphite", "hex": "#616161"},
    {"id": "cobalt", "name": "Cobalt", "hex": "#3584E4"},
]

GOOGLE_COLOR_ID_BY_HEX = {c["hex"].upper(): c["id"] for c in PRESET_COLORS if c["id"].isdigit()}
GOOGLE_HEX_BY_COLOR_ID = {c["id"]: c["hex"] for c in PRESET_COLORS if c["id"].isdigit()}


def state_dir() -> Path:
    base = os.environ.get("XDG_STATE_HOME") or os.path.join(os.path.expanduser("~"), ".local", "state")
    path = Path(base) / "inir"
    path.mkdir(parents=True, exist_ok=True)
    return path


def local_store_path() -> Path:
    return state_dir() / "inircalendar-local.json"


def ics_store_path() -> Path:
    return state_dir() / "inircalendar-ics.json"


def google_auth_path() -> Path:
    return state_dir() / "inircalendar-google-auth.json"


def google_cache_path() -> Path:
    return state_dir() / "inircalendar-google-cache.json"


def widget_feed_path() -> Path:
    return state_dir() / "inircalendar-widget.json"


_MEET_RE = re.compile(
    r"https?://(?:meet\.google\.com/[a-z0-9-]+|[a-z0-9.-]*zoom\.us/[jw]/[^\s<>\")]+|teams\.microsoft\.com/l/meetup-join/[^\s<>\")]+|teams\.live\.com/meet/[^\s<>\")]+|meet\.jit\.si/[^\s<>\")]+)",
    re.IGNORECASE,
)


def write_widget_feed(calendars: list[dict[str, Any]], events: list[dict[str, Any]], tasks: list[dict[str, Any]]) -> None:
    vis_map = {str(c.get("id", "")): c.get("visible", True) is not False for c in calendars}
    today_key = dt.datetime.now().strftime("%Y-%m-%d")
    upcoming: list[dict[str, Any]] = []
    today_count = 0
    for ev in events:
        if vis_map.get(str(ev.get("calendarId", "")), True) is False:
            continue
        s = str(ev.get("start") or "")
        e = str(ev.get("end") or s)
        s_day = s[:10]
        e_day = e[:10]
        if len(s_day) < 10:
            continue
        if ev.get("allDay"):
            if e_day <= today_key and s_day < today_key:
                continue
        elif e_day < today_key and s_day < today_key:
            continue
        if s_day == today_key or (ev.get("allDay") and s_day <= today_key < e_day):
            today_count += 1
        if len(upcoming) < 14:
            m = _MEET_RE.search(f"{ev.get('location', '')} {ev.get('description', '')}")
            upcoming.append({
                "id": str(ev.get("id") or ""),
                "title": str(ev.get("title") or "(No title)"),
                "start": s,
                "end": e,
                "allDay": bool(ev.get("allDay", False)),
                "color": str(ev.get("color") or ""),
                "location": str(ev.get("location") or ""),
                "calendarName": str(ev.get("calendarName") or ""),
                "meetLink": m.group(0) if m else "",
            })
    pending = [t for t in tasks if not t.get("completed")]
    slim_tasks = [
        {
            "id": str(t.get("id") or ""),
            "title": str(t.get("title") or "(No title)"),
            "dueDate": str(t.get("dueDate") or ""),
            "dueTime": str(t.get("dueTime") or ""),
            "priority": str(t.get("priority") or "normal"),
            "color": str(t.get("color") or ""),
            "listName": str(t.get("listName") or ""),
        }
        for t in pending[:10]
    ]
    write_json(widget_feed_path(), {
        "updatedAt": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
        "todayEventCount": today_count,
        "pendingTaskCount": len(pending),
        "upcoming": upcoming,
        "pendingTasks": slim_tasks,
    })


def broker_config_path() -> Path:
    return state_dir() / "inircalendar-broker.json"


def load_broker_config() -> dict[str, Any]:
    env_url = os.environ.get("INIRCALENDAR_BROKER_URL", "").strip().rstrip("/")
    data = read_json(broker_config_path(), None)
    if not isinstance(data, dict):
        data = {"url": "", "googleReady": False, "microsoftReady": False}
    url = str(data.get("url") or env_url).strip().rstrip("/")
    return {
        "url": url,
        "googleReady": bool(data.get("googleReady", bool(url))),
        "microsoftReady": bool(data.get("microsoftReady", bool(url))),
    }


def save_broker_config(data: dict[str, Any]) -> None:
    write_json(broker_config_path(), data)


def read_json(path: Path, default: Any) -> Any:
    if not path.is_file():
        return default
    try:
        with path.open("r", encoding="utf-8") as fh:
            return json.load(fh)
    except Exception:
        return default


def write_json(path: Path, payload: Any, private: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    with tmp.open("w", encoding="utf-8") as fh:
        json.dump(payload, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    if private:
        os.chmod(tmp, stat.S_IRUSR | stat.S_IWUSR)
    os.replace(tmp, path)
    if private:
        os.chmod(path, stat.S_IRUSR | stat.S_IWUSR)


def default_local_store() -> dict[str, Any]:
    return {
        "version": 1,
        "calendars": [
            {
                "id": "local_personal",
                "name": "Personal",
                "color": PRESET_COLORS[0]["hex"],
                "provider": "local",
                "writable": True,
                "visible": True,
            }
        ],
        "events": [],
    }


def load_local_store() -> dict[str, Any]:
    data = read_json(local_store_path(), None)
    if not isinstance(data, dict) or not isinstance(data.get("calendars"), list):
        data = default_local_store()
        write_json(local_store_path(), data)
    if not data["calendars"]:
        data["calendars"] = default_local_store()["calendars"]
    if not isinstance(data.get("events"), list):
        data["events"] = []
    return data


def save_local_store(data: dict[str, Any]) -> None:
    write_json(local_store_path(), data)


def load_ics_store() -> dict[str, Any]:
    data = read_json(ics_store_path(), None)
    if not isinstance(data, dict):
        data = {"version": 1, "feeds": [], "events": [], "statuses": {}}
    data.setdefault("feeds", [])
    data.setdefault("events", [])
    data.setdefault("statuses", {})
    return data


def save_ics_store(data: dict[str, Any]) -> None:
    write_json(ics_store_path(), data)


def load_google_auth() -> dict[str, Any]:
    data = read_json(google_auth_path(), None)
    if not isinstance(data, dict):
        return {
            "clientId": "",
            "clientSecret": "",
            "accessToken": "",
            "refreshToken": "",
            "expiresAt": 0,
            "email": "",
            "connected": False,
        }
    return data


def save_google_auth(data: dict[str, Any]) -> None:
    write_json(google_auth_path(), data, private=True)


def load_google_cache() -> dict[str, Any]:
    data = read_json(google_cache_path(), None)
    if not isinstance(data, dict):
        return {"calendars": [], "events": [], "lastSync": "", "error": ""}
    data.setdefault("calendars", [])
    data.setdefault("events", [])
    data.setdefault("lastSync", "")
    data.setdefault("error", "")
    return data


def save_google_cache(data: dict[str, Any]) -> None:
    write_json(google_cache_path(), data)


def new_id(prefix: str) -> str:
    return f"{prefix}_{uuid.uuid4().hex[:12]}"


def local_tz_name() -> str:
    try:
        target = os.path.realpath("/etc/localtime")
        marker = "zoneinfo/"
        if marker in target:
            return target.split(marker, 1)[1]
    except OSError:
        pass
    return ""


def event_tz(name: str) -> dt.tzinfo:
    """tzinfo for an IANA zone name (stdlib zoneinfo); empty name means the system's local zone."""
    clean = (name or "").strip()
    if not clean:
        return dt.datetime.now().astimezone().tzinfo or dt.timezone.utc
    from zoneinfo import ZoneInfo
    try:
        return ZoneInfo(clean)
    except Exception as exc:
        raise RuntimeError(f"Unknown time zone: {clean}") from exc


EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def clean_guests(raw: Any) -> list[dict[str, str]]:
    out: list[dict[str, str]] = []
    seen: set[str] = set()
    for item in raw if isinstance(raw, list) else []:
        if not isinstance(item, dict):
            continue
        email = str(item.get("email") or "").strip()
        if not EMAIL_RE.match(email) or email.lower() in seen:
            continue
        seen.add(email.lower())
        out.append({"email": email, "name": str(item.get("name") or "").strip()})
    return out


def upsert_cache_item(items: list[dict[str, Any]], record: dict[str, Any], key: str = "id") -> list[dict[str, Any]]:
    rid = record.get(key)
    out: list[dict[str, Any]] = []
    replaced = False
    for item in items:
        if item.get(key) == rid:
            out.append(record)
            replaced = True
        else:
            out.append(item)
    if not replaced:
        out.append(record)
    return out


def remove_cache_events(events: list[dict[str, Any]], calendar_id: str, remote_id: str) -> list[dict[str, Any]]:
    return [
        e for e in events
        if not (e.get("calendarId") == calendar_id and (e.get("remoteEventId") == remote_id or e.get("id") == remote_id))
    ]


def parse_iso_dt(value: str) -> dt.datetime | None:
    if not value:
        return None
    raw = value.strip()
    try:
        if len(raw) == 10 and raw[4] == "-" and raw[7] == "-":
            return dt.datetime.strptime(raw, "%Y-%m-%d")
        if raw.endswith("Z"):
            raw = raw[:-1] + "+00:00"
        parsed = dt.datetime.fromisoformat(raw)
        if parsed.tzinfo is not None:
            parsed = parsed.astimezone().replace(tzinfo=None)
        return parsed
    except Exception:
        return None


def fmt_iso_dt(value: dt.datetime, all_day: bool) -> str:
    if all_day:
        return value.strftime("%Y-%m-%d")
    return value.strftime("%Y-%m-%dT%H:%M:%S")


def add_months(value: dt.datetime, months: int) -> dt.datetime:
    zero_month = (value.month - 1) + months
    year = value.year + zero_month // 12
    month = zero_month % 12 + 1
    last_day = calendar.monthrange(year, month)[1]
    return value.replace(year=year, month=month, day=min(value.day, last_day))


def expand_local_events(
    events: list[dict[str, Any]],
    window_start: dt.datetime,
    window_end: dt.datetime,
    cal_map: dict[str, dict[str, Any]],
) -> list[dict[str, Any]]:
    expanded: list[dict[str, Any]] = []
    for ev in events:
        cal = cal_map.get(ev.get("calendarId", ""), {})
        color = ev.get("color") or cal.get("color") or PRESET_COLORS[0]["hex"]
        cal_name = cal.get("name", "Personal")
        start_dt = parse_iso_dt(str(ev.get("start", "")))
        end_dt = parse_iso_dt(str(ev.get("end", "")))
        if not start_dt:
            continue
        all_day = bool(ev.get("allDay", False))
        if not end_dt or end_dt < start_dt:
            end_dt = start_dt + (dt.timedelta(days=1) if all_day else dt.timedelta(hours=1))
        duration = end_dt - start_dt
        repeat = str(ev.get("recurrence", "none") or "none").lower()
        until_dt = parse_iso_dt(str(ev.get("recurrenceUntil", ""))) if ev.get("recurrenceUntil") else None

        base = {
            "id": str(ev.get("id", "")),
            "masterId": str(ev.get("id", "")),
            "uid": str(ev.get("uid") or ev.get("id", "")),
            "calendarId": str(ev.get("calendarId", "local_personal")),
            "calendarName": cal_name,
            "provider": "local",
            "writable": True,
            "title": str(ev.get("title", "(No title)")),
            "description": str(ev.get("description", "")),
            "location": str(ev.get("location", "")),
            "allDay": all_day,
            "color": color,
            "recurrence": repeat,
            "recurrenceUntil": str(ev.get("recurrenceUntil", "")),
            "reminderMinutes": int(ev.get("reminderMinutes", 0) or 0),
        }

        if repeat == "none":
            if end_dt >= window_start and start_dt <= window_end:
                item = dict(base)
                item["start"] = fmt_iso_dt(start_dt, all_day)
                item["end"] = fmt_iso_dt(end_dt, all_day)
                expanded.append(item)
            continue

        cur = start_dt
        limit = min(window_end, until_dt) if until_dt else window_end
        max_instances = 400
        count = 0
        while cur <= limit and count < max_instances:
            occ_end = cur + duration
            if occ_end >= window_start and cur <= window_end:
                item = dict(base)
                item["id"] = f"{base['masterId']}@{cur.strftime('%Y%m%dT%H%M')}"
                item["start"] = fmt_iso_dt(cur, all_day)
                item["end"] = fmt_iso_dt(occ_end, all_day)
                expanded.append(item)
            count += 1
            if repeat == "daily":
                cur = cur + dt.timedelta(days=1)
            elif repeat == "weekly":
                cur = cur + dt.timedelta(weeks=1)
            elif repeat == "monthly":
                cur = add_months(cur, 1)
            elif repeat == "yearly":
                cur = add_months(cur, 12)
            else:
                break
    return expanded
