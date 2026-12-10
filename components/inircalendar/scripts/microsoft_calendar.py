#!/usr/bin/env python3
"""Microsoft Outlook / 365 Calendar bidirectional sync via Microsoft Graph API v1.0 (stdlib only)."""

from __future__ import annotations

import base64
from concurrent.futures import ThreadPoolExecutor
import datetime as dt
import hashlib
import http.server
import json
import secrets
import subprocess
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

from goa_bridge import find_all_goa_accounts, find_goa_account_by_id, get_goa_access_token
from storage import (
    PRESET_COLORS,
    clean_guests,
    event_tz,
    load_broker_config,
    parse_iso_dt,
    read_json,
    remove_cache_events,
    state_dir,
    upsert_cache_item,
    write_json,
)

USER_AGENT = "iNiRCalendar/1.0 (+https://github.com/snowarch/inir-hub)"
AUTH_ENDPOINT = "https://login.microsoftonline.com/common/oauth2/v2.0/authorize"
TOKEN_ENDPOINT = "https://login.microsoftonline.com/common/oauth2/v2.0/token"
GRAPH_BASE = "https://graph.microsoft.com/v1.0"
SCOPES = "offline_access User.Read Calendars.ReadWrite Tasks.ReadWrite"


def ms_auth_path() -> Path:
    return state_dir() / "inircalendar-microsoft-auth.json"


def ms_cache_path() -> Path:
    return state_dir() / "inircalendar-microsoft-cache.json"


def load_ms_auth() -> dict[str, Any]:
    data = read_json(ms_auth_path(), None)
    if not isinstance(data, dict):
        return {
            "clientId": "",
            "tenant": "common",
            "accessToken": "",
            "refreshToken": "",
            "expiresAt": 0,
            "email": "",
            "connected": False,
        }
    return data


def save_ms_auth(data: dict[str, Any]) -> None:
    write_json(ms_auth_path(), data, private=True)


def load_ms_cache() -> dict[str, Any]:
    data = read_json(ms_cache_path(), None)
    if not isinstance(data, dict):
        return {"calendars": [], "events": [], "lastSync": "", "error": ""}
    data.setdefault("calendars", [])
    data.setdefault("events", [])
    data.setdefault("lastSync", "")
    data.setdefault("error", "")
    return data


def save_ms_cache(data: dict[str, Any]) -> None:
    write_json(ms_cache_path(), data)


def _http_json(
    url: str,
    method: str = "GET",
    headers: dict[str, str] | None = None,
    body: bytes | None = None,
    timeout: int = 20,
) -> dict[str, Any]:
    req_headers = {"User-Agent": USER_AGENT}
    if headers:
        req_headers.update(headers)
    req = urllib.request.Request(url, data=body, headers=req_headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace").strip()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")[:320]
        try:
            parsed = json.loads(detail)
            err = parsed.get("error_description") or parsed.get("error", {}).get("message") or str(parsed.get("error"))
            raise RuntimeError(f"Microsoft Graph HTTP {exc.code}: {err}") from exc
        except json.JSONDecodeError:
            raise RuntimeError(f"Microsoft Graph HTTP {exc.code}: {detail or exc.reason}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Network error: {exc.reason}") from exc


def _pkce_pair() -> tuple[str, str]:
    verifier = secrets.token_urlsafe(64)[:96]
    digest = hashlib.sha256(verifier.encode("ascii")).digest()
    challenge = base64.urlsafe_b64encode(digest).decode("ascii").rstrip("=")
    return verifier, challenge


MS_GOA_TYPES = ("ms_graph", "windows_live", "exchange")


def list_ms_accounts(fresh: bool = False) -> list[dict[str, Any]]:
    accounts: list[dict[str, Any]] = [
        {
            "accountId": str(a["id"]),
            "email": str(a.get("email") or ""),
            "source": "goa",
            "path": str(a["path"]),
        }
        for a in find_all_goa_accounts(MS_GOA_TYPES, fresh=fresh)
    ]
    auth = load_ms_auth()
    if auth.get("connected"):
        accounts.append({
            "accountId": "oauth",
            "email": str(auth.get("email") or ""),
            "source": str(auth.get("authMode") or "oauth"),
            "path": "",
        })
    return accounts


def split_ms_cal_id(cal_id: str) -> tuple[str, str]:
    rest = cal_id[len("ms:"):] if cal_id.startswith("ms:") else cal_id
    if ":" in rest:
        cand, raw = rest.split(":", 1)
        if cand == "oauth" or cand.startswith("account_") or find_goa_account_by_id(cand):
            return cand, raw
    return "", rest


def ensure_ms_token(auth: dict[str, Any] | None = None, account_id: str = "") -> str:
    if account_id and account_id != "oauth":
        goa_acct = find_goa_account_by_id(account_id)
        if goa_acct:
            return get_goa_access_token(goa_acct["path"])
        raise RuntimeError(f"Microsoft account not found: {account_id}")
    if not account_id:
        goa_list = find_all_goa_accounts(MS_GOA_TYPES)
        if goa_list:
            return get_goa_access_token(goa_list[0]["path"])
    data = auth if auth is not None else load_ms_auth()
    broker_url = str(data.get("brokerUrl") or load_broker_config().get("url") or "").strip().rstrip("/")
    use_broker = data.get("authMode") == "broker" and bool(broker_url)
    if not data.get("connected") or (not use_broker and not data.get("clientId")):
        raise RuntimeError("Microsoft Calendar is not connected")
    now = int(time.time())
    if data.get("accessToken") and int(data.get("expiresAt", 0)) > now + 90:
        return str(data["accessToken"])
    refresh_token = str(data.get("refreshToken", ""))
    if not refresh_token:
        raise RuntimeError("Microsoft session expired; please sign in again")

    if use_broker:
        resp = _http_json(
            f"{broker_url}/microsoft/refresh",
            method="POST",
            headers={"Content-Type": "application/json"},
            body=json.dumps({"refresh_token": refresh_token}).encode("utf-8"),
        )
    else:
        form = urllib.parse.urlencode(
            {
                "client_id": data["clientId"],
                "refresh_token": refresh_token,
                "grant_type": "refresh_token",
                "scope": SCOPES,
            }
        ).encode("utf-8")
        resp = _http_json(
            TOKEN_ENDPOINT,
            method="POST",
            headers={"Content-Type": "application/x-www-form-urlencoded"},
            body=form,
        )
    access_token = str(resp.get("access_token", ""))
    if not access_token:
        raise RuntimeError("Failed to refresh Microsoft access token")
    data["accessToken"] = access_token
    if resp.get("refresh_token"):
        data["refreshToken"] = str(resp["refresh_token"])
    data["expiresAt"] = now + int(resp.get("expires_in", 3500))
    save_ms_auth(data)
    return access_token


def start_ms_oauth(client_id: str = "", broker_url: str = "", timeout_sec: int = 180) -> dict[str, Any]:
    cid = client_id.strip()
    burl = (broker_url or load_broker_config().get("url") or "").strip().rstrip("/")
    use_broker = bool(burl) and not cid
    if not use_broker and not cid:
        raise RuntimeError("Configure an OAuth Broker URL or a Microsoft Application (Client) ID first")

    verifier, challenge = _pkce_pair()
    state_token = secrets.token_urlsafe(24)
    result: dict[str, str] = {}

    class CallbackHandler(http.server.BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlparse(self.path)
            qs = urllib.parse.parse_qs(parsed.query)
            if "error" in qs:
                result["error"] = qs.get("error_description", qs["error"])[0]
            elif qs.get("state", [""])[0] != state_token:
                result["error"] = "OAuth state mismatch"
            elif "code" in qs:
                result["code"] = qs["code"][0]
            else:
                result["error"] = "Missing authorization code"

            ok = "code" in result
            body = (
                "<!doctype html><html><body style='font-family:sans-serif;padding:2rem;text-align:center'>"
                f"<h2>{'Microsoft Calendar connected' if ok else 'Authorization failed'}</h2>"
                "<p>You can close this tab and return to iNiRCalendar.</p></body></html>"
            ).encode("utf-8")
            self.send_response(200 if ok else 400)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            return

    server = http.server.HTTPServer(("127.0.0.1", 0), CallbackHandler)
    port = server.server_address[1]
    redirect_uri = f"http://localhost:{port}/callback"

    if use_broker:
        params = urllib.parse.urlencode({"redirect_uri": redirect_uri, "state": state_token, "code_challenge": challenge})
        auth_url = f"{burl}/microsoft/start?{params}"
    else:
        params = urllib.parse.urlencode(
            {
                "client_id": cid,
                "response_type": "code",
                "redirect_uri": redirect_uri,
                "response_mode": "query",
                "scope": SCOPES,
                "state": state_token,
                "code_challenge": challenge,
                "code_challenge_method": "S256",
            }
        )
        auth_url = f"{AUTH_ENDPOINT}?{params}"

    opened = False
    for launcher in (["xdg-open", auth_url], ["gio", "open", auth_url]):
        try:
            subprocess.Popen(launcher, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            opened = True
            break
        except Exception:
            continue
    if not opened:
        raise RuntimeError(f"Could not launch browser automatically. Open this URL manually: {auth_url}")

    deadline = time.time() + timeout_sec
    server.timeout = 1.0
    try:
        while time.time() < deadline and not result:
            server.handle_request()
    finally:
        server.server_close()

    if "error" in result:
        raise RuntimeError(f"Microsoft sign-in failed: {result['error']}")
    if "code" not in result:
        raise RuntimeError("Timed out waiting for Microsoft sign-in in browser")

    if use_broker:
        tokens = _http_json(
            f"{burl}/microsoft/exchange",
            method="POST",
            headers={"Content-Type": "application/json"},
            body=json.dumps({"code": result["code"], "code_verifier": verifier, "redirect_uri": redirect_uri}).encode("utf-8"),
        )
    else:
        form = urllib.parse.urlencode(
            {
                "client_id": cid,
                "scope": SCOPES,
                "code": result["code"],
                "redirect_uri": redirect_uri,
                "grant_type": "authorization_code",
                "code_verifier": verifier,
            }
        ).encode("utf-8")
        tokens = _http_json(TOKEN_ENDPOINT, method="POST", headers={"Content-Type": "application/x-www-form-urlencoded"}, body=form)

    access_token = str(tokens.get("access_token", ""))
    if not access_token:
        raise RuntimeError("Microsoft did not return an access token")

    email = ""
    try:
        me = _http_json(f"{GRAPH_BASE}/me", headers={"Authorization": f"Bearer {access_token}"})
        email = str(me.get("mail") or me.get("userPrincipalName") or "")
    except Exception:
        email = ""

    prev = load_ms_auth()
    save_ms_auth(
        {
            "authMode": "broker" if use_broker else "direct",
            "brokerUrl": burl if use_broker else "",
            "clientId": cid,
            "tenant": "common",
            "accessToken": access_token,
            "refreshToken": str(tokens.get("refresh_token") or prev.get("refreshToken", "")),
            "expiresAt": int(time.time()) + int(tokens.get("expires_in", 3500)),
            "email": email,
            "connected": True,
        }
    )
    return {"connected": True, "email": email}


def disconnect_microsoft() -> None:
    auth = load_ms_auth()
    auth.update({"accessToken": "", "refreshToken": "", "expiresAt": 0, "email": "", "connected": False})
    save_ms_auth(auth)
    save_ms_cache({"calendars": [], "events": [], "lastSync": "", "error": ""})


def _local_tz_name() -> str:
    return time.tzname[0] if time.tzname else "UTC"


_MS_STATUS_MAP = {"accepted": "accepted", "declined": "declined", "tentativelyaccepted": "tentative"}


def _normalize_ms_event(ev: dict[str, Any], cal: dict[str, Any]) -> dict[str, Any] | None:
    if ev.get("isCancelled"):
        return None
    all_day = bool(ev.get("isAllDay", False))
    s_raw = str(ev.get("start", {}).get("dateTime", ""))
    e_raw = str(ev.get("end", {}).get("dateTime", ""))
    if all_day:
        start_str = s_raw[:10]
        end_str = e_raw[:10] or start_str
    else:
        s_dt = parse_iso_dt(s_raw + "Z" if not s_raw.endswith("Z") and "+" not in s_raw else s_raw)
        e_dt = parse_iso_dt(e_raw + "Z" if not e_raw.endswith("Z") and "+" not in e_raw else e_raw)
        if not s_dt:
            return None
        if not e_dt:
            e_dt = s_dt + dt.timedelta(hours=1)
        start_str = s_dt.strftime("%Y-%m-%dT%H:%M:%S")
        end_str = e_dt.strftime("%Y-%m-%dT%H:%M:%S")

    loc = ev.get("location", {})
    loc_str = str(loc.get("displayName", "")) if isinstance(loc, dict) else ""
    attendees = []
    for a in (ev.get("attendees") or [])[:15]:
        if not isinstance(a, dict):
            continue
        ea = a.get("emailAddress") or {}
        st_raw = str((a.get("status") or {}).get("response") or "").lower()
        attendees.append({
            "name": str(ea.get("name") or ea.get("address") or ""),
            "email": str(ea.get("address") or ""),
            "status": _MS_STATUS_MAP.get(st_raw, "needsAction"),
            "organizer": False,
        })

    acct_id = cal["accountId"]
    raw_id = cal["remoteId"]
    return {
        "id": f"ms:{acct_id}:{raw_id}:{ev.get('id', '')}",
        "remoteEventId": str(ev.get("id", "")),
        "masterId": str(ev.get("seriesMasterId") or ev.get("id", "")),
        "uid": str(ev.get("iCalUId") or ev.get("id", "")),
        "calendarId": cal["id"],
        "calendarName": cal["name"],
        "accountId": acct_id,
        "accountEmail": cal["accountEmail"],
        "provider": "microsoft",
        "writable": cal["writable"],
        "title": str(ev.get("subject") or "(No title)"),
        "description": str(ev.get("bodyPreview") or (ev.get("body") or {}).get("content") or ""),
        "location": loc_str,
        "start": start_str,
        "end": end_str,
        "allDay": all_day,
        "color": cal["color"],
        "recurrence": "none",
        "recurrenceUntil": "",
        "reminderMinutes": int(ev.get("reminderMinutesBeforeStart", 0) or 0),
        "attendees": attendees,
    }


def sync_ms_calendars(window_start: dt.datetime, window_end: dt.datetime) -> dict[str, Any]:
    accounts = list_ms_accounts(fresh=True)
    if not accounts:
        cache = {"calendars": [], "events": [], "lastSync": "", "error": ""}
        save_ms_cache(cache)
        return cache

    prev_cache = load_ms_cache()
    prev_vis = {c["id"]: c.get("visible", True) for c in prev_cache.get("calendars", []) if "id" in c}
    calendars: list[dict[str, Any]] = []
    events: list[dict[str, Any]] = []
    errors: list[str] = []

    query = urllib.parse.urlencode({
        "startDateTime": window_start.astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "endDateTime": window_end.astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "$top": 250,
    })

    jobs: list[tuple[dict[str, Any], dict[str, str]]] = []
    for acct in accounts:
        acct_id = acct["accountId"]
        acct_email = acct["email"]
        try:
            token = ensure_ms_token(account_id=acct_id)
            headers = {"Authorization": f"Bearer {token}", "Prefer": 'outlook.timezone="UTC"'}
            cal_resp = _http_json(f"{GRAPH_BASE}/me/calendars?$top=50", headers=headers)
        except Exception as exc:
            errors.append(f"{acct_email or acct_id}: {exc}")
            continue

        for idx, item in enumerate(cal_resp.get("value", [])):
            raw_id = str(item.get("id", ""))
            if not raw_id:
                continue
            cal_id = f"ms:{acct_id}:{raw_id}"
            raw_hex = str(item.get("hexColor") or "")
            color = raw_hex if raw_hex.startswith("#") and len(raw_hex) in (4, 7) else PRESET_COLORS[(idx + 5) % len(PRESET_COLORS)]["hex"]
            cal_rec = {
                "id": cal_id,
                "remoteId": raw_id,
                "accountId": acct_id,
                "accountEmail": acct_email,
                "name": str(item.get("name") or "Outlook Calendar"),
                "color": color,
                "provider": "microsoft",
                "writable": bool(item.get("canEdit", True)),
                "visible": prev_vis.get(cal_id, prev_vis.get(f"ms:{raw_id}", True)),
            }
            calendars.append(cal_rec)
            jobs.append((cal_rec, headers))

    if errors and not calendars:
        raise RuntimeError("; ".join(errors))

    def _fetch(job: tuple[dict[str, Any], dict[str, str]]) -> list[dict[str, Any]]:
        cal, headers = job
        encoded_id = urllib.parse.quote(cal["remoteId"], safe="")
        try:
            ev_resp = _http_json(f"{GRAPH_BASE}/me/calendars/{encoded_id}/calendarView?{query}", headers=headers)
        except Exception:
            return []
        return [n for ev in ev_resp.get("value", []) if (n := _normalize_ms_event(ev, cal)) is not None]

    if jobs:
        with ThreadPoolExecutor(max_workers=min(6, len(jobs))) as pool:
            for chunk in pool.map(_fetch, jobs):
                events.extend(chunk)

    cache = {
        "calendars": calendars,
        "events": events,
        "lastSync": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
        "error": "; ".join(errors),
    }
    save_ms_cache(cache)
    return cache


def _to_ms_payload(ev: dict[str, Any]) -> dict[str, Any]:
    all_day = bool(ev.get("allDay", False))
    local_tz = event_tz(str(ev.get("timeZone") or ""))
    payload: dict[str, Any] = {
        "subject": str(ev.get("title") or "(No title)"),
        "isAllDay": all_day,
        "body": {"contentType": "text", "content": str(ev.get("description") or "")},
        "location": {"displayName": str(ev.get("location") or "")},
    }
    if all_day:
        s_day = str(ev.get("start", ""))[:10]
        e_day = str(ev.get("end", ""))[:10] or s_day
        s_dt = parse_iso_dt(s_day)
        e_dt = parse_iso_dt(e_day)
        if s_dt and e_dt and e_dt <= s_dt:
            e_day = (s_dt + dt.timedelta(days=1)).strftime("%Y-%m-%d")
        payload["start"] = {"dateTime": f"{s_day}T00:00:00", "timeZone": "UTC"}
        payload["end"] = {"dateTime": f"{e_day}T00:00:00", "timeZone": "UTC"}
    else:
        s_dt = parse_iso_dt(str(ev.get("start", "")))
        e_dt = parse_iso_dt(str(ev.get("end", "")))
        if not s_dt:
            raise RuntimeError("Invalid start date/time")
        if not e_dt or e_dt <= s_dt:
            e_dt = s_dt + dt.timedelta(hours=1)
        s_utc = s_dt.replace(tzinfo=local_tz).astimezone(dt.timezone.utc)
        e_utc = e_dt.replace(tzinfo=local_tz).astimezone(dt.timezone.utc)
        payload["start"] = {"dateTime": s_utc.strftime("%Y-%m-%dT%H:%M:%S"), "timeZone": "UTC"}
        payload["end"] = {"dateTime": e_utc.strftime("%Y-%m-%dT%H:%M:%S"), "timeZone": "UTC"}
    guests = clean_guests(ev.get("attendees"))
    if guests or ev.get("attendeesChanged"):
        payload["attendees"] = [
            {"emailAddress": {"address": g["email"], "name": g["name"] or g["email"]}, "type": "required"}
            for g in guests
        ]
    return payload


def save_ms_event(ev: dict[str, Any]) -> dict[str, Any]:
    cal_id = str(ev.get("calendarId", ""))
    acct_id, raw_cal = split_ms_cal_id(cal_id)
    token = ensure_ms_token(account_id=acct_id)
    remote_id = str(ev.get("remoteEventId", "")).strip()
    payload = json.dumps(_to_ms_payload(ev)).encode("utf-8")
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json", "Prefer": 'outlook.timezone="UTC"'}

    if remote_id:
        encoded_ev = urllib.parse.quote(remote_id, safe="")
        saved = _http_json(f"{GRAPH_BASE}/me/events/{encoded_ev}", method="PATCH", headers=headers, body=payload)
    else:
        encoded_cal = urllib.parse.quote(raw_cal, safe="")
        saved = _http_json(f"{GRAPH_BASE}/me/calendars/{encoded_cal}/events", method="POST", headers=headers, body=payload)

    cache = load_ms_cache()
    cal = next(
        (c for c in cache.get("calendars", []) if c.get("id") == cal_id),
        {"id": cal_id, "remoteId": raw_cal, "accountId": acct_id, "accountEmail": "", "name": "Outlook Calendar", "color": PRESET_COLORS[5]["hex"], "writable": True},
    )
    norm = _normalize_ms_event(saved, cal)
    if norm:
        cache["events"] = upsert_cache_item(cache.get("events", []), norm)
        save_ms_cache(cache)
    return saved


def delete_ms_event(calendar_id: str, remote_event_id: str) -> None:
    acct_id, _ = split_ms_cal_id(calendar_id)
    token = ensure_ms_token(account_id=acct_id)
    encoded_ev = urllib.parse.quote(remote_event_id, safe="")
    _http_json(f"{GRAPH_BASE}/me/events/{encoded_ev}", method="DELETE", headers={"Authorization": f"Bearer {token}"})
    cache = load_ms_cache()
    cache["events"] = remove_cache_events(cache.get("events", []), calendar_id, remote_event_id)
    save_ms_cache(cache)
