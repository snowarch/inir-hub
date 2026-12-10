#!/usr/bin/env python3
"""Universal bidirectional CalDAV client (Nextcloud, Apple iCloud, Fastmail, Radicale) — stdlib only."""

from __future__ import annotations

import base64
import datetime as dt
import hashlib
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

from goa_bridge import find_all_goa_caldav_accounts, find_goa_account_by_id, get_goa_password
from ics_codec import export_ics, parse_ics
from storage import PRESET_COLORS, new_id, parse_iso_dt, read_json, remove_cache_events, state_dir, write_json

USER_AGENT = "iNiRCalendar/1.0 (+https://github.com/snowarch/inir-hub)"


def caldav_store_path() -> Path:
    return state_dir() / "inircalendar-caldav.json"


def load_caldav_store() -> dict[str, Any]:
    data = read_json(caldav_store_path(), None)
    if not isinstance(data, dict):
        return {"accounts": [], "events": [], "statuses": {}}
    data.setdefault("accounts", [])
    data.setdefault("events", [])
    data.setdefault("statuses", {})
    return data


def save_caldav_store(data: dict[str, Any]) -> None:
    write_json(caldav_store_path(), data, private=True)


def _auth_header(username: str, password: str) -> str:
    raw = f"{username}:{password}".encode("utf-8")
    return "Basic " + base64.b64encode(raw).decode("ascii")


def _dav_request(
    url: str,
    method: str,
    username: str,
    password: str,
    body: bytes | None = None,
    extra_headers: dict[str, str] | None = None,
    timeout: int = 25,
) -> tuple[int, bytes]:
    headers = {
        "User-Agent": USER_AGENT,
        "Authorization": _auth_header(username, password),
    }
    if extra_headers:
        headers.update(extra_headers)
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")[:220]
        raise RuntimeError(f"CalDAV HTTP {exc.code}: {detail or exc.reason}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"CalDAV network error: {exc.reason}") from exc


def _extract_dav_events(xml_bytes: bytes) -> list[tuple[str, str]]:
    root = ET.fromstring(xml_bytes)
    results: list[tuple[str, str]] = []
    for resp in root.iter():
        if not resp.tag.endswith("}response") and resp.tag != "response":
            continue
        href = ""
        cal_data = ""
        for elem in resp.iter():
            tag = elem.tag.split("}")[-1]
            if tag == "href" and elem.text and not href:
                href = elem.text.strip()
            elif tag == "calendar-data" and elem.text:
                cal_data = elem.text
        if cal_data:
            results.append((href, cal_data))
    return results


def sync_caldav_accounts(window_start: dt.datetime, window_end: dt.datetime) -> list[str]:
    store = load_caldav_store()
    accounts = store.get("accounts", [])
    statuses = store.get("statuses", {})
    prev_events = store.get("events", [])
    merged: list[dict[str, Any]] = []
    errors: list[str] = []
    stamp = dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S")

    start_utc = window_start.astimezone(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    end_utc = window_end.astimezone(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    report_xml = (
        '<?xml version="1.0" encoding="utf-8"?>'
        '<C:calendar-query xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav">'
        "<D:prop><D:getetag/><C:calendar-data/></D:prop>"
        "<C:filter><C:comp-filter name=\"VCALENDAR\">"
        f'<C:comp-filter name="VEVENT"><C:time-range start="{start_utc}" end="{end_utc}"/></C:comp-filter>'
        "</C:comp-filter></C:filter></C:calendar-query>"
    ).encode("utf-8")

    for acct in accounts:
        aid = acct["id"]
        try:
            _, raw_xml = _dav_request(
                acct["url"],
                "REPORT",
                acct["username"],
                acct["password"],
                body=report_xml,
                extra_headers={"Depth": "1", "Content-Type": "application/xml; charset=utf-8"},
            )
            items = _extract_dav_events(raw_xml)
            count = 0
            for href, ics_text in items:
                full_href = urllib.parse.urljoin(acct["url"], href) if href else ""
                parsed = parse_ics(
                    ics_text,
                    calendar_id=aid,
                    calendar_name=acct.get("name", "CalDAV"),
                    color=acct.get("color", PRESET_COLORS[4]["hex"]),
                    window_start=window_start,
                    window_end=window_end,
                    provider="caldav",
                    writable=True,
                )
                for ev in parsed:
                    ev["remoteEventId"] = full_href
                merged.extend(parsed)
                count += len(parsed)
            statuses[aid] = {"lastSync": stamp, "error": "", "count": count}
        except Exception as exc:
            err = str(exc)
            errors.append(f"{acct.get('name', aid)}: {err}")
            statuses[aid] = {"lastSync": stamp, "error": err}
            merged.extend([e for e in prev_events if e.get("calendarId") == aid])

    store["events"] = merged
    store["statuses"] = statuses
    save_caldav_store(store)
    return errors


def add_caldav_account(name: str, url: str, username: str, password: str, color: str) -> str:
    clean_url = url.strip()
    if not clean_url.startswith(("https://", "http://")):
        raise RuntimeError("CalDAV collection URL must start with https:// or http://")
    if not clean_url.endswith("/"):
        clean_url += "/"
    store = load_caldav_store()
    aid = new_id("caldav")
    store["accounts"].append(
        {
            "id": aid,
            "name": name.strip() or "CalDAV",
            "url": clean_url,
            "username": username.strip(),
            "password": password,
            "color": color or PRESET_COLORS[4]["hex"],
            "visible": True,
        }
    )
    save_caldav_store(store)
    return aid


def remove_caldav_account(account_id: str) -> None:
    store = load_caldav_store()
    store["accounts"] = [a for a in store["accounts"] if a.get("id") != account_id]
    store["events"] = [e for e in store["events"] if e.get("calendarId") != account_id]
    store.get("statuses", {}).pop(account_id, None)
    save_caldav_store(store)


def _event_patch_window(
    ev: dict[str, Any],
    window_start: dt.datetime | None,
    window_end: dt.datetime | None,
) -> tuple[dt.datetime, dt.datetime]:
    """Compute expansion bounds covering both the active view window and the edited event."""
    now = dt.datetime.now()
    win_s = window_start or (now - dt.timedelta(days=180))
    win_e = window_end or (now + dt.timedelta(days=365))
    start_dt = parse_iso_dt(str(ev.get("start", "")))
    end_dt = parse_iso_dt(str(ev.get("end", ""))) or start_dt
    if start_dt and start_dt <= win_s:
        win_s = start_dt - dt.timedelta(days=1)
    if end_dt and end_dt >= win_e:
        win_e = end_dt + dt.timedelta(days=2)
    return win_s, win_e


def _put_dav_event(
    ev: dict[str, Any],
    base_url: str,
    cal_id: str,
    cal_name: str,
    color: str,
    provider: str,
    username: str,
    password: str,
    store_or_cache: dict[str, Any],
    save_fn: Any,
    window_start: dt.datetime | None = None,
    window_end: dt.datetime | None = None,
    extra_fields: dict[str, Any] | None = None,
) -> None:
    """Upload a VEVENT via HTTP PUT and patch the cached event list in place."""
    uid = str(ev.get("uid") or "").strip() or f"{new_id('dav')}@inircalendar"
    ev_copy = dict(ev)
    ev_copy["uid"] = uid
    ics_text = export_ics([ev_copy], cal_name)

    remote_href = str(ev.get("remoteEventId") or "").strip()
    if remote_href and remote_href.startswith(("http://", "https://")):
        target_url = remote_href
    else:
        safe_name = urllib.parse.quote(uid.replace("/", "_"), safe="")
        target_url = urllib.parse.urljoin(base_url, f"{safe_name}.ics")

    _dav_request(
        target_url,
        "PUT",
        username,
        password,
        body=ics_text.encode("utf-8"),
        extra_headers={"Content-Type": "text/calendar; charset=utf-8"},
    )
    win_s, win_e = _event_patch_window(ev_copy, window_start, window_end)
    events = remove_cache_events(store_or_cache.get("events", []), cal_id, target_url)
    if remote_href and remote_href != target_url:
        events = remove_cache_events(events, cal_id, remote_href)
    parsed = parse_ics(
        ics_text,
        calendar_id=cal_id,
        calendar_name=cal_name,
        color=color,
        window_start=win_s,
        window_end=win_e,
        provider=provider,
        writable=True,
    )
    for item in parsed:
        item["remoteEventId"] = target_url
        if extra_fields:
            item.update(extra_fields)
    events.extend(parsed)
    store_or_cache["events"] = events
    save_fn(store_or_cache)


def save_caldav_event(
    ev: dict[str, Any],
    window_start: dt.datetime | None = None,
    window_end: dt.datetime | None = None,
) -> None:
    store = load_caldav_store()
    cal_id = str(ev.get("calendarId", ""))
    acct = next((a for a in store["accounts"] if a.get("id") == cal_id), None)
    if not acct:
        raise RuntimeError("CalDAV calendar not found")
    _put_dav_event(
        ev,
        base_url=acct["url"],
        cal_id=cal_id,
        cal_name=acct.get("name", "CalDAV"),
        color=acct.get("color", PRESET_COLORS[4]["hex"]),
        provider="caldav",
        username=acct["username"],
        password=acct["password"],
        store_or_cache=store,
        save_fn=save_caldav_store,
        window_start=window_start,
        window_end=window_end,
    )


def delete_caldav_event(calendar_id: str, remote_href: str) -> None:
    store = load_caldav_store()
    acct = next((a for a in store["accounts"] if a.get("id") == calendar_id), None)
    if not acct:
        raise RuntimeError("CalDAV calendar not found")
    if not remote_href or not remote_href.startswith(("http://", "https://")):
        raise RuntimeError("Missing CalDAV event URL")
    _dav_request(remote_href, "DELETE", acct["username"], acct["password"])
    store["events"] = remove_cache_events(store.get("events", []), calendar_id, remote_href)
    save_caldav_store(store)


# --- CalDAV PROPFIND collection auto-discovery & GOA (Nextcloud / WebDAV) sync ---

_PROPFIND_META_XML = (
    '<?xml version="1.0" encoding="utf-8"?>'
    '<D:propfind xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav" xmlns:A="http://apple.com/ns/ical/">'
    "<D:prop>"
    "<D:resourcetype/><D:displayname/><D:current-user-principal/>"
    "<C:calendar-home-set/><C:supported-calendar-component-set/><A:calendar-color/>"
    "</D:prop></D:propfind>"
).encode("utf-8")


def _normalize_dav_color(raw: str, fallback: str) -> str:
    s = (raw or "").strip()
    if s.startswith("#") and len(s) >= 7:
        return s[:7]
    if s.startswith("#") and len(s) == 4:
        return s
    return fallback


def _parse_propfind_responses(xml_bytes: bytes, base_url: str) -> list[dict[str, Any]]:
    root = ET.fromstring(xml_bytes)
    out: list[dict[str, Any]] = []
    for resp in root.iter():
        if resp.tag.split("}")[-1] != "response":
            continue
        href = ""
        name = ""
        color = ""
        principal = ""
        home_set = ""
        is_calendar = False
        comps: set[str] = set()
        for elem in resp.iter():
            tag = elem.tag.split("}")[-1]
            if tag == "href" and elem.text and not href:
                href = urllib.parse.urljoin(base_url, elem.text.strip())
            elif tag == "displayname" and elem.text and not name:
                name = elem.text.strip()
            elif tag == "calendar-color" and elem.text and not color:
                color = elem.text.strip()
            elif tag == "calendar":
                is_calendar = True
            elif tag == "comp" and elem.attrib.get("name"):
                comps.add(elem.attrib["name"].upper())
            elif tag == "current-user-principal":
                for sub in elem.iter():
                    if sub.tag.split("}")[-1] == "href" and sub.text:
                        principal = urllib.parse.urljoin(base_url, sub.text.strip())
                        break
            elif tag == "calendar-home-set":
                for sub in elem.iter():
                    if sub.tag.split("}")[-1] == "href" and sub.text:
                        home_set = urllib.parse.urljoin(base_url, sub.text.strip())
                        break
        out.append({
            "href": href,
            "name": name,
            "color": color,
            "principal": principal,
            "homeSet": home_set,
            "isCalendar": is_calendar,
            "supportsEvents": (not comps) or ("VEVENT" in comps),
        })
    return out


def discover_caldav_collections(base_url: str, username: str, password: str) -> list[dict[str, Any]]:
    url = base_url.strip()
    if not url.endswith("/"):
        url += "/"
    try:
        _, raw0 = _dav_request(url, "PROPFIND", username, password, body=_PROPFIND_META_XML, extra_headers={"Depth": "0", "Content-Type": "application/xml; charset=utf-8"})
        r0 = _parse_propfind_responses(raw0, url)
    except Exception:
        return [{"url": url, "name": "Calendar", "color": ""}]

    if r0 and r0[0]["isCalendar"] and r0[0]["supportsEvents"]:
        return [{"url": r0[0]["href"] or url, "name": r0[0]["name"] or "Calendar", "color": r0[0]["color"]}]

    home_url = r0[0]["homeSet"] if r0 else ""
    if not home_url and r0 and r0[0]["principal"]:
        try:
            _, rp = _dav_request(r0[0]["principal"], "PROPFIND", username, password, body=_PROPFIND_META_XML, extra_headers={"Depth": "0", "Content-Type": "application/xml; charset=utf-8"})
            parsed_p = _parse_propfind_responses(rp, r0[0]["principal"])
            if parsed_p and parsed_p[0]["homeSet"]:
                home_url = parsed_p[0]["homeSet"]
        except Exception:
            pass

    scan_url = home_url or url
    try:
        _, raw1 = _dav_request(scan_url, "PROPFIND", username, password, body=_PROPFIND_META_XML, extra_headers={"Depth": "1", "Content-Type": "application/xml; charset=utf-8"})
        items = _parse_propfind_responses(raw1, scan_url)
    except Exception:
        return [{"url": url, "name": "Calendar", "color": ""}]

    found = [
        {"url": it["href"], "name": it["name"] or it["href"].rstrip("/").rsplit("/", 1)[-1] or "Calendar", "color": it["color"]}
        for it in items
        if it["isCalendar"] and it["supportsEvents"] and it["href"]
    ]
    return found or [{"url": url, "name": "Calendar", "color": ""}]


def goa_caldav_cache_path() -> Path:
    return state_dir() / "inircalendar-goa-caldav.json"


def load_goa_caldav_cache() -> dict[str, Any]:
    data = read_json(goa_caldav_cache_path(), None)
    if not isinstance(data, dict):
        return {"calendars": [], "events": [], "lastSync": "", "error": ""}
    data.setdefault("calendars", [])
    data.setdefault("events", [])
    data.setdefault("lastSync", "")
    data.setdefault("error", "")
    return data


def save_goa_caldav_cache(data: dict[str, Any]) -> None:
    write_json(goa_caldav_cache_path(), data)


def list_goa_caldav_accounts(fresh: bool = False) -> list[dict[str, Any]]:
    return [
        {
            "accountId": str(a["id"]),
            "email": str(a.get("email") or a.get("identity") or ""),
            "providerType": str(a.get("providerType") or "webdav"),
            "calendarUri": str(a.get("calendarUri") or ""),
            "path": str(a["path"]),
        }
        for a in find_all_goa_caldav_accounts(fresh=fresh)
    ]


def sync_goa_caldav_accounts(window_start: dt.datetime, window_end: dt.datetime) -> list[str]:
    accounts = find_all_goa_caldav_accounts(fresh=True)
    if not accounts:
        save_goa_caldav_cache({"calendars": [], "events": [], "lastSync": "", "error": ""})
        return []

    prev = load_goa_caldav_cache()
    prev_vis = {c["id"]: c.get("visible", True) for c in prev.get("calendars", []) if "id" in c}
    calendars: list[dict[str, Any]] = []
    events: list[dict[str, Any]] = []
    errors: list[str] = []

    start_utc = window_start.astimezone(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    end_utc = window_end.astimezone(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    report_xml = (
        '<?xml version="1.0" encoding="utf-8"?>'
        '<C:calendar-query xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav">'
        "<D:prop><D:getetag/><C:calendar-data/></D:prop>"
        "<C:filter><C:comp-filter name=\"VCALENDAR\">"
        f'<C:comp-filter name="VEVENT"><C:time-range start="{start_utc}" end="{end_utc}"/></C:comp-filter>'
        "</C:comp-filter></C:filter></C:calendar-query>"
    ).encode("utf-8")

    for acct in accounts:
        aid = str(acct["id"])
        prov = str(acct.get("providerType") or "webdav")
        username = str(acct.get("identity") or acct.get("email") or "")
        label = str(acct.get("email") or username or prov)
        try:
            password = get_goa_password(acct["path"])
            cols = discover_caldav_collections(str(acct["calendarUri"]), username, password)
        except Exception as exc:
            errors.append(f"{label}: {exc}")
            continue

        for idx, col in enumerate(cols):
            col_url = col["url"]
            digest = hashlib.sha1(col_url.encode("utf-8")).hexdigest()[:10]
            cal_id = f"goacal:{aid}:{digest}"
            color = _normalize_dav_color(col.get("color", ""), PRESET_COLORS[(idx + 4) % len(PRESET_COLORS)]["hex"])
            cal_name = str(col.get("name") or "Calendar")
            calendars.append({
                "id": cal_id,
                "collectionUrl": col_url,
                "accountId": aid,
                "accountEmail": label,
                "name": cal_name,
                "color": color,
                "provider": prov,
                "writable": True,
                "visible": prev_vis.get(cal_id, True),
            })
            try:
                _, raw_xml = _dav_request(col_url, "REPORT", username, password, body=report_xml, extra_headers={"Depth": "1", "Content-Type": "application/xml; charset=utf-8"})
                for href, ics_text in _extract_dav_events(raw_xml):
                    full_href = urllib.parse.urljoin(col_url, href) if href else ""
                    parsed = parse_ics(ics_text, calendar_id=cal_id, calendar_name=cal_name, color=color, window_start=window_start, window_end=window_end, provider=prov, writable=True)
                    for ev in parsed:
                        ev["remoteEventId"] = full_href
                        ev["accountId"] = aid
                        ev["accountEmail"] = label
                    events.extend(parsed)
            except Exception as exc:
                errors.append(f"{cal_name}: {exc}")

    save_goa_caldav_cache({
        "calendars": calendars,
        "events": events,
        "lastSync": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
        "error": "; ".join(errors),
    })
    return errors


def _resolve_goa_caldav(calendar_id: str) -> tuple[dict[str, Any], str, str]:
    cache = load_goa_caldav_cache()
    cal = next((c for c in cache.get("calendars", []) if c.get("id") == calendar_id), None)
    if not cal:
        raise RuntimeError("GOA CalDAV calendar not found")
    acct = find_goa_account_by_id(str(cal.get("accountId") or ""), fresh=True)
    if not acct:
        raise RuntimeError("GOA account not found")
    username = str(acct.get("identity") or acct.get("email") or "")
    password = get_goa_password(acct["path"])
    return cal, username, password


def save_goa_caldav_event(
    ev: dict[str, Any],
    window_start: dt.datetime | None = None,
    window_end: dt.datetime | None = None,
) -> None:
    cal_id = str(ev.get("calendarId", ""))
    cal, username, password = _resolve_goa_caldav(cal_id)
    cache = load_goa_caldav_cache()
    extra = {"accountId": str(cal.get("accountId") or ""), "accountEmail": str(cal.get("accountEmail") or "")}
    _put_dav_event(
        ev,
        base_url=cal["collectionUrl"],
        cal_id=cal_id,
        cal_name=str(cal.get("name") or "Calendar"),
        color=str(cal.get("color") or PRESET_COLORS[4]["hex"]),
        provider=str(cal.get("provider") or "webdav"),
        username=username,
        password=password,
        store_or_cache=cache,
        save_fn=save_goa_caldav_cache,
        window_start=window_start,
        window_end=window_end,
        extra_fields=extra,
    )


def delete_goa_caldav_event(calendar_id: str, remote_href: str) -> None:
    _, username, password = _resolve_goa_caldav(calendar_id)
    if not remote_href or not remote_href.startswith(("http://", "https://")):
        raise RuntimeError("Missing CalDAV event URL")
    _dav_request(remote_href, "DELETE", username, password)
    cache = load_goa_caldav_cache()
    cache["events"] = remove_cache_events(cache.get("events", []), calendar_id, remote_href)
    save_goa_caldav_cache(cache)
