#!/usr/bin/env python3
"""RFC 5545 ICS/iCalendar parser and serializer (Python stdlib only)."""

from __future__ import annotations

import calendar
import datetime as dt
import re
import urllib.error
import urllib.request
from typing import Any
from zoneinfo import ZoneInfo

USER_AGENT = "iNiRCalendar/1.0 (+https://github.com/snowarch/inir-hub)"
WEEKDAY_MAP = {"MO": 0, "TU": 1, "WE": 2, "TH": 3, "FR": 4, "SA": 5, "SU": 6}


def _unescape(text: str) -> str:
    return (
        text.replace("\\n", "\n")
        .replace("\\N", "\n")
        .replace("\\,", ",")
        .replace("\\;", ";")
        .replace("\\\\", "\\")
    )


def _escape(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace(";", "\\;")
        .replace(",", "\\,")
        .replace("\r\n", "\\n")
        .replace("\n", "\\n")
    )


def _unfold_lines(raw: str) -> list[str]:
    normalized = raw.replace("\r\n", "\n").replace("\r", "\n")
    out: list[str] = []
    for line in normalized.split("\n"):
        if line.startswith((" ", "\t")) and out:
            out[-1] += line[1:]
        else:
            out.append(line)
    return out


def _parse_ics_date(value: str, params: str) -> tuple[dt.datetime, bool] | None:
    val = value.strip()
    upper_params = params.upper()
    if "VALUE=DATE" in upper_params or (len(val) == 8 and val.isdigit()):
        try:
            d = dt.datetime.strptime(val[:8], "%Y%m%d")
            return d, True
        except ValueError:
            return None

    tz_match = re.search(r"TZID=([^;:]+)", params)
    tz_name = tz_match.group(1).strip('"') if tz_match else ""

    try:
        if val.endswith("Z") and len(val) >= 16:
            parsed = dt.datetime.strptime(val[:15], "%Y%m%dT%H%M%S").replace(tzinfo=dt.timezone.utc)
            return parsed.astimezone().replace(tzinfo=None), False
        if "T" in val and len(val) >= 15:
            parsed = dt.datetime.strptime(val[:15], "%Y%m%dT%H%M%S")
            if tz_name:
                try:
                    parsed = parsed.replace(tzinfo=ZoneInfo(tz_name)).astimezone().replace(tzinfo=None)
                except Exception:
                    pass
            return parsed, False
    except ValueError:
        return None
    return None


def _add_months(value: dt.datetime, months: int) -> dt.datetime:
    m = (value.month - 1) + months
    year = value.year + m // 12
    month = m % 12 + 1
    last_day = calendar.monthrange(year, month)[1]
    return value.replace(year=year, month=month, day=min(value.day, last_day))


def _expand_rrule(
    start_dt: dt.datetime,
    duration: dt.timedelta,
    rrule: str,
    window_start: dt.datetime,
    window_end: dt.datetime,
    exdates: set[str],
) -> list[tuple[dt.datetime, dt.datetime]]:
    parts: dict[str, str] = {}
    for chunk in rrule.split(";"):
        if "=" in chunk:
            k, v = chunk.split("=", 1)
            parts[k.upper()] = v.strip()

    freq = parts.get("FREQ", "").upper()
    if freq not in ("DAILY", "WEEKLY", "MONTHLY", "YEARLY"):
        return [(start_dt, start_dt + duration)]

    interval = max(1, int(parts.get("INTERVAL", "1") or "1"))
    max_count = int(parts.get("COUNT", "0") or "0")
    until_dt = None
    if "UNTIL" in parts:
        parsed_until = _parse_ics_date(parts["UNTIL"], "")
        if parsed_until:
            until_dt = parsed_until[0]
            if parsed_until[1]:
                until_dt = until_dt.replace(hour=23, minute=59, second=59)

    byday = [WEEKDAY_MAP[d[-2:]] for d in parts.get("BYDAY", "").split(",") if d[-2:] in WEEKDAY_MAP]
    limit = min(window_end, until_dt) if until_dt else window_end
    results: list[tuple[dt.datetime, dt.datetime]] = []
    seen_count = 0

    def emit(candidate: dt.datetime) -> bool:
        nonlocal seen_count
        if candidate < start_dt:
            return True
        if candidate > limit:
            return False
        seen_count += 1
        if max_count and seen_count > max_count:
            return False
        key = candidate.strftime("%Y%m%dT%H%M")
        day_key = candidate.strftime("%Y%m%d")
        if key not in exdates and day_key not in exdates:
            end_c = candidate + duration
            if end_c >= window_start and candidate <= window_end:
                results.append((candidate, end_c))
        return len(results) < 500

    cur = start_dt
    guard = 0
    while cur <= limit and guard < 1500:
        guard += 1
        if freq == "WEEKLY" and byday:
            week_mon = cur - dt.timedelta(days=cur.weekday())
            for wd in sorted(set(byday)):
                cand = (week_mon + dt.timedelta(days=wd)).replace(
                    hour=start_dt.hour, minute=start_dt.minute, second=start_dt.second
                )
                if not emit(cand):
                    return results
            cur = cur + dt.timedelta(weeks=interval)
            continue

        if not emit(cur):
            break

        if freq == "DAILY":
            cur = cur + dt.timedelta(days=interval)
        elif freq == "WEEKLY":
            cur = cur + dt.timedelta(weeks=interval)
        elif freq == "MONTHLY":
            cur = _add_months(cur, interval)
        elif freq == "YEARLY":
            cur = _add_months(cur, 12 * interval)

    return results


def parse_ics(
    ics_text: str,
    calendar_id: str,
    calendar_name: str,
    color: str,
    window_start: dt.datetime,
    window_end: dt.datetime,
    provider: str = "ics",
    writable: bool = False,
) -> list[dict[str, Any]]:
    lines = _unfold_lines(ics_text)
    raw_events: list[dict[str, Any]] = []
    cur: dict[str, Any] | None = None

    for line in lines:
        stripped = line.strip()
        if stripped == "BEGIN:VEVENT":
            cur = {"EXDATE": []}
            continue
        if stripped == "END:VEVENT" and cur is not None:
            raw_events.append(cur)
            cur = None
            continue
        if cur is None or ":" not in line:
            continue
        prop_part, val = line.split(":", 1)
        if ";" in prop_part:
            name, params = prop_part.split(";", 1)
        else:
            name, params = prop_part, ""
        name = name.upper().strip()
        if name in ("DTSTART", "DTEND", "RECURRENCE-ID"):
            cur[name] = (val.strip(), params)
        elif name == "EXDATE":
            for item in val.split(","):
                parsed = _parse_ics_date(item.strip(), params)
                if parsed:
                    cur["EXDATE"].append(parsed[0])
        elif name in ("SUMMARY", "DESCRIPTION", "LOCATION", "UID", "RRULE", "STATUS"):
            cur[name] = _unescape(val.strip())

    override_keys: set[tuple[str, str]] = set()
    for ev in raw_events:
        if "RECURRENCE-ID" in ev and ev.get("UID"):
            parsed = _parse_ics_date(*ev["RECURRENCE-ID"])
            if parsed:
                override_keys.add((ev["UID"], parsed[0].strftime("%Y%m%dT%H%M")))
                override_keys.add((ev["UID"], parsed[0].strftime("%Y%m%d")))

    output: list[dict[str, Any]] = []
    for idx, ev in enumerate(raw_events):
        if str(ev.get("STATUS", "")).upper() == "CANCELLED":
            continue
        if "DTSTART" not in ev:
            continue
        parsed_start = _parse_ics_date(*ev["DTSTART"])
        if not parsed_start:
            continue
        start_dt, all_day = parsed_start
        if "DTEND" in ev:
            parsed_end = _parse_ics_date(*ev["DTEND"])
            end_dt = parsed_end[0] if parsed_end else start_dt + dt.timedelta(hours=1)
        else:
            end_dt = start_dt + (dt.timedelta(days=1) if all_day else dt.timedelta(hours=1))
        if end_dt <= start_dt:
            end_dt = start_dt + (dt.timedelta(days=1) if all_day else dt.timedelta(hours=1))

        uid = ev.get("UID") or f"{calendar_id}_{idx}"
        rrule = ev.get("RRULE", "")
        recurrence = "none"
        if rrule:
            m = re.search(r"FREQ=(DAILY|WEEKLY|MONTHLY|YEARLY)", rrule, re.IGNORECASE)
            if m:
                recurrence = m.group(1).lower()

        exdates: set[str] = set()
        for ex in ev.get("EXDATE", []):
            exdates.add(ex.strftime("%Y%m%dT%H%M"))
            exdates.add(ex.strftime("%Y%m%d"))
        for o_uid, o_key in override_keys:
            if o_uid == uid:
                exdates.add(o_key)

        if rrule and "RECURRENCE-ID" not in ev:
            instances = _expand_rrule(start_dt, end_dt - start_dt, rrule, window_start, window_end, exdates)
        else:
            instances = [(start_dt, end_dt)] if (end_dt >= window_start and start_dt <= window_end) else []

        for occ_start, occ_end in instances:
            output.append(
                {
                    "id": f"{calendar_id}:{uid}@{occ_start.strftime('%Y%m%dT%H%M')}",
                    "masterId": uid,
                    "uid": uid,
                    "calendarId": calendar_id,
                    "calendarName": calendar_name,
                    "provider": provider,
                    "writable": writable,
                    "title": ev.get("SUMMARY") or "(No title)",
                    "description": ev.get("DESCRIPTION", ""),
                    "location": ev.get("LOCATION", ""),
                    "start": occ_start.strftime("%Y-%m-%d") if all_day else occ_start.strftime("%Y-%m-%dT%H:%M:%S"),
                    "end": occ_end.strftime("%Y-%m-%d") if all_day else occ_end.strftime("%Y-%m-%dT%H:%M:%S"),
                    "allDay": all_day,
                    "color": color,
                    "recurrence": recurrence,
                    "recurrenceUntil": "",
                    "reminderMinutes": 0,
                }
            )
    return output


def fetch_ics_url(url: str, timeout: int = 20) -> str:
    req = urllib.request.Request(
        url,
        headers={
            "User-Agent": USER_AGENT,
            "Accept": "text/calendar, text/plain;q=0.9, */*;q=0.5",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read()
            charset = resp.headers.get_content_charset() or "utf-8"
            return raw.decode(charset, errors="replace")
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f"HTTP {exc.code}: {exc.reason}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Network error: {exc.reason}") from exc


def export_ics(events: list[dict[str, Any]], calendar_name: str = "iNiRCalendar") -> str:
    now_stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//iNiR//iNiRCalendar 1.0//EN",
        f"X-WR-CALNAME:{_escape(calendar_name)}",
    ]
    freq_map = {"daily": "DAILY", "weekly": "WEEKLY", "monthly": "MONTHLY", "yearly": "YEARLY"}
    for ev in events:
        uid = ev.get("uid") or ev.get("id") or "event@inircalendar"
        all_day = bool(ev.get("allDay", False))
        start_raw = str(ev.get("start", ""))
        end_raw = str(ev.get("end", ""))
        lines.append("BEGIN:VEVENT")
        lines.append(f"UID:{uid}")
        lines.append(f"DTSTAMP:{now_stamp}")
        if all_day:
            s = start_raw[:10].replace("-", "")
            e = end_raw[:10].replace("-", "") or s
            lines.append(f"DTSTART;VALUE=DATE:{s}")
            lines.append(f"DTEND;VALUE=DATE:{e}")
        else:
            s = start_raw[:19].replace("-", "").replace(":", "")
            e = end_raw[:19].replace("-", "").replace(":", "") or s
            lines.append(f"DTSTART:{s}")
            lines.append(f"DTEND:{e}")
        lines.append(f"SUMMARY:{_escape(str(ev.get('title', '(No title)')))}")
        if ev.get("location"):
            lines.append(f"LOCATION:{_escape(str(ev['location']))}")
        if ev.get("description"):
            lines.append(f"DESCRIPTION:{_escape(str(ev['description']))}")
        rec = str(ev.get("recurrence", "none")).lower()
        if rec in freq_map:
            rrule = f"FREQ={freq_map[rec]}"
            if ev.get("recurrenceUntil"):
                u = str(ev["recurrenceUntil"])[:10].replace("-", "")
                rrule += f";UNTIL={u}T235959Z"
            lines.append(f"RRULE:{rrule}")
        lines.append("END:VEVENT")
    lines.append("END:VCALENDAR")
    return "\r\n".join(lines) + "\r\n"


def sync_ics_store_feeds(ics_store: dict[str, Any], win_start: dt.datetime, win_end: dt.datetime, fallback_color: str) -> list[str]:
    feeds = ics_store.get("feeds", [])
    statuses = ics_store.get("statuses", {})
    prev_events = ics_store.get("events", [])
    merged: list[dict[str, Any]] = []
    errors: list[str] = []
    stamp = dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S")
    for feed in feeds:
        fid = feed["id"]
        try:
            raw = fetch_ics_url(feed["url"])
            parsed = parse_ics(raw, fid, feed.get("name", "ICS"), feed.get("color", fallback_color), win_start, win_end)
            merged.extend(parsed)
            statuses[fid] = {"lastSync": stamp, "error": "", "count": len(parsed)}
        except Exception as exc:
            err = str(exc)
            errors.append(f"{feed.get('name', fid)}: {err}")
            statuses[fid] = {"lastSync": stamp, "error": err}
            merged.extend([e for e in prev_events if e.get("calendarId") == fid])
    ics_store["events"] = merged
    ics_store["statuses"] = statuses
    return errors


def import_ics_into_local(path_str: str, cal_id: str, local_store: dict[str, Any], new_id_fn: Any) -> int:
    from pathlib import Path
    path = Path(path_str).expanduser()
    if not path.is_file():
        raise RuntimeError(f"File not found: {path}")
    text = path.read_text(encoding="utf-8", errors="replace")
    cal = next((c for c in local_store["calendars"] if c["id"] == cal_id), local_store["calendars"][0])
    parsed = parse_ics(text, cal["id"], cal["name"], cal["color"], dt.datetime(1970, 1, 1), dt.datetime(2100, 1, 1), provider="local", writable=True)
    for item in parsed:
        mid = new_id_fn("evt")
        local_store["events"].append({
            "id": mid,
            "uid": item.get("uid") or f"{mid}@inircalendar",
            "calendarId": cal["id"],
            "title": item["title"],
            "description": item["description"],
            "location": item["location"],
            "start": item["start"],
            "end": item["end"],
            "allDay": item["allDay"],
            "color": "",
            "recurrence": "none",
            "recurrenceUntil": "",
            "reminderMinutes": 0,
        })
    return len(parsed)


def export_local_to_ics(path_str: str, cal_id: str, local_store: dict[str, Any]) -> dict[str, Any]:
    from pathlib import Path
    out_path = Path(path_str).expanduser()
    events = local_store["events"]
    name = "iNiRCalendar"
    if cal_id:
        events = [e for e in events if e.get("calendarId") == cal_id]
        cal = next((c for c in local_store["calendars"] if c["id"] == cal_id), None)
        if cal:
            name = cal["name"]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(export_ics(events, name), encoding="utf-8")
    return {"ok": True, "path": str(out_path), "count": len(events)}
