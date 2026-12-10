#!/usr/bin/env python3
"""Google Calendar API v3 bidirectional sync with OAuth2 + PKCE (Python stdlib only)."""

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
from typing import Any

from goa_bridge import find_all_goa_accounts, find_goa_account_by_id, get_goa_access_token
from storage import (
    GOOGLE_COLOR_ID_BY_HEX,
    GOOGLE_HEX_BY_COLOR_ID,
    PRESET_COLORS,
    clean_guests,
    event_tz,
    load_broker_config,
    load_google_auth,
    load_google_cache,
    local_tz_name,
    parse_iso_dt,
    remove_cache_events,
    save_google_auth,
    save_google_cache,
    upsert_cache_item,
)

USER_AGENT = "iNiRCalendar/1.0 (+https://github.com/snowarch/inir-hub)"
AUTH_ENDPOINT = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN_ENDPOINT = "https://oauth2.googleapis.com/token"
CAL_API_BASE = "https://www.googleapis.com/calendar/v3"
USERINFO_ENDPOINT = "https://www.googleapis.com/oauth2/v2/userinfo"
SCOPES = (
    "https://www.googleapis.com/auth/calendar "
    "https://www.googleapis.com/auth/tasks "
    "https://www.googleapis.com/auth/userinfo.email"
)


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
        detail = exc.read().decode("utf-8", errors="replace")[:300]
        try:
            parsed = json.loads(detail)
            err = parsed.get("error_description") or parsed.get("error", {}).get("message") or str(parsed.get("error"))
            raise RuntimeError(f"Google API HTTP {exc.code}: {err}") from exc
        except json.JSONDecodeError:
            raise RuntimeError(f"Google API HTTP {exc.code}: {detail or exc.reason}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Network error: {exc.reason}") from exc


def _pkce_pair() -> tuple[str, str]:
    verifier = secrets.token_urlsafe(64)[:96]
    digest = hashlib.sha256(verifier.encode("ascii")).digest()
    challenge = base64.urlsafe_b64encode(digest).decode("ascii").rstrip("=")
    return verifier, challenge


def _exchange_code(
    client_id: str,
    client_secret: str,
    code: str,
    redirect_uri: str,
    verifier: str,
) -> dict[str, Any]:
    form = {
        "client_id": client_id,
        "code": code,
        "code_verifier": verifier,
        "grant_type": "authorization_code",
        "redirect_uri": redirect_uri,
    }
    if client_secret:
        form["client_secret"] = client_secret
    data = urllib.parse.urlencode(form).encode("utf-8")
    return _http_json(
        TOKEN_ENDPOINT,
        method="POST",
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        body=data,
    )


def list_google_accounts(fresh: bool = False) -> list[dict[str, Any]]:
    accounts: list[dict[str, Any]] = [
        {
            "accountId": str(a["id"]),
            "email": str(a.get("email") or ""),
            "source": "goa",
            "path": str(a["path"]),
        }
        for a in find_all_goa_accounts(("google",), fresh=fresh)
    ]
    auth = load_google_auth()
    if auth.get("connected"):
        accounts.append({
            "accountId": "oauth",
            "email": str(auth.get("email") or ""),
            "source": str(auth.get("authMode") or "oauth"),
            "path": "",
        })
    return accounts


def split_google_cal_id(cal_id: str) -> tuple[str, str]:
    rest = cal_id[len("google:"):] if cal_id.startswith("google:") else cal_id
    if ":" in rest:
        cand, raw = rest.split(":", 1)
        if cand == "oauth" or cand.startswith("account_") or find_goa_account_by_id(cand):
            return cand, raw
    return "", rest


def ensure_access_token(auth: dict[str, Any] | None = None, account_id: str = "") -> str:
    if account_id and account_id != "oauth":
        goa_acct = find_goa_account_by_id(account_id)
        if goa_acct:
            return get_goa_access_token(goa_acct["path"])
        raise RuntimeError(f"Google account not found: {account_id}")
    if not account_id:
        goa_list = find_all_goa_accounts(("google",))
        if goa_list:
            return get_goa_access_token(goa_list[0]["path"])
    data = auth if auth is not None else load_google_auth()
    broker_url = str(data.get("brokerUrl") or load_broker_config().get("url") or "").strip().rstrip("/")
    use_broker = data.get("authMode") == "broker" and bool(broker_url)
    if not data.get("connected") or (not use_broker and not data.get("clientId")):
        raise RuntimeError("Google Calendar is not connected")
    now = int(time.time())
    if data.get("accessToken") and int(data.get("expiresAt", 0)) > now + 90:
        return str(data["accessToken"])
    refresh_token = data.get("refreshToken", "")
    if not refresh_token:
        raise RuntimeError("Google session expired; please sign in again")

    if use_broker:
        resp = _http_json(
            f"{broker_url}/google/refresh",
            method="POST",
            headers={"Content-Type": "application/json"},
            body=json.dumps({"refresh_token": refresh_token}).encode("utf-8"),
        )
    else:
        form = {
            "client_id": data["clientId"],
            "refresh_token": refresh_token,
            "grant_type": "refresh_token",
        }
        if data.get("clientSecret"):
            form["client_secret"] = data["clientSecret"]
        resp = _http_json(
            TOKEN_ENDPOINT,
            method="POST",
            headers={"Content-Type": "application/x-www-form-urlencoded"},
            body=urllib.parse.urlencode(form).encode("utf-8"),
        )
    access_token = str(resp.get("access_token", ""))
    if not access_token:
        raise RuntimeError("Failed to refresh Google access token")
    data["accessToken"] = access_token
    data["expiresAt"] = now + int(resp.get("expires_in", 3500))
    save_google_auth(data)
    return access_token


def start_oauth_flow(client_id: str = "", client_secret: str = "", broker_url: str = "", timeout_sec: int = 180) -> dict[str, Any]:
    cid = client_id.strip()
    csec = client_secret.strip()
    burl = (broker_url or load_broker_config().get("url") or "").strip().rstrip("/")
    use_broker = bool(burl) and not cid
    if not use_broker and not cid:
        raise RuntimeError("Configure an OAuth Broker URL or a Google OAuth Client ID first")

    verifier, challenge = _pkce_pair()
    state_token = secrets.token_urlsafe(24)
    result: dict[str, str] = {}

    class CallbackHandler(http.server.BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlparse(self.path)
            qs = urllib.parse.parse_qs(parsed.query)
            if "error" in qs:
                result["error"] = qs["error"][0]
            elif qs.get("state", [""])[0] != state_token:
                result["error"] = "OAuth state mismatch"
            elif "code" in qs:
                result["code"] = qs["code"][0]
            else:
                result["error"] = "Missing authorization code"

            ok = "code" in result
            body = (
                "<!doctype html><html><body style='font-family:sans-serif;padding:2rem;text-align:center'>"
                f"<h2>{'iNiRCalendar connected' if ok else 'Authorization failed'}</h2>"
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
    redirect_uri = f"http://127.0.0.1:{port}/callback"

    if use_broker:
        params = urllib.parse.urlencode(
            {
                "redirect_uri": redirect_uri,
                "state": state_token,
                "code_challenge": challenge,
            }
        )
        auth_url = f"{burl}/google/start?{params}"
    else:
        params = urllib.parse.urlencode(
            {
                "client_id": cid,
                "redirect_uri": redirect_uri,
                "response_type": "code",
                "scope": SCOPES,
                "access_type": "offline",
                "prompt": "consent",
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
        raise RuntimeError(f"Google sign-in failed: {result['error']}")
    if "code" not in result:
        raise RuntimeError("Timed out waiting for Google authorization in browser")

    if use_broker:
        tokens = _http_json(
            f"{burl}/google/exchange",
            method="POST",
            headers={"Content-Type": "application/json"},
            body=json.dumps({"code": result["code"], "code_verifier": verifier, "redirect_uri": redirect_uri}).encode("utf-8"),
        )
    else:
        tokens = _exchange_code(cid, csec, result["code"], redirect_uri, verifier)

    access_token = str(tokens.get("access_token", ""))
    if not access_token:
        raise RuntimeError("Google did not return an access token")

    email = ""
    try:
        info = _http_json(USERINFO_ENDPOINT, headers={"Authorization": f"Bearer {access_token}"})
        email = str(info.get("email", ""))
    except Exception:
        email = ""

    prev = load_google_auth()
    auth_record = {
        "authMode": "broker" if use_broker else "direct",
        "brokerUrl": burl if use_broker else "",
        "clientId": cid,
        "clientSecret": csec,
        "accessToken": access_token,
        "refreshToken": str(tokens.get("refresh_token") or prev.get("refreshToken", "")),
        "expiresAt": int(time.time()) + int(tokens.get("expires_in", 3500)),
        "email": email,
        "connected": True,
    }
    save_google_auth(auth_record)
    return {"connected": True, "email": email}


def disconnect_google() -> None:
    auth = load_google_auth()
    auth.update({"accessToken": "", "refreshToken": "", "expiresAt": 0, "email": "", "connected": False})
    save_google_auth(auth)
    save_google_cache({"calendars": [], "events": [], "lastSync": "", "error": ""})


def _normalize_google_event(ev: dict[str, Any], cal: dict[str, Any], here_tz: str) -> dict[str, Any] | None:
    if ev.get("status") == "cancelled":
        return None
    start_obj = ev.get("start", {})
    end_obj = ev.get("end", {})
    all_day = "date" in start_obj
    if all_day:
        start_str = str(start_obj.get("date", ""))
        end_str = str(end_obj.get("date", start_str))
    else:
        s_dt = parse_iso_dt(str(start_obj.get("dateTime", "")))
        e_dt = parse_iso_dt(str(end_obj.get("dateTime", "")))
        if not s_dt:
            return None
        if not e_dt:
            e_dt = s_dt + dt.timedelta(hours=1)
        start_str = s_dt.strftime("%Y-%m-%dT%H:%M:%S")
        end_str = e_dt.strftime("%Y-%m-%dT%H:%M:%S")

    ev_color = GOOGLE_HEX_BY_COLOR_ID.get(str(ev.get("colorId") or ""), cal["color"])
    origin_tz = str(start_obj.get("timeZone") or "") if not all_day else ""
    rem_obj = ev.get("reminders") or {}
    if rem_obj.get("useDefault"):
        rem_min = int(cal.get("defaultReminderMinutes", 0) or 0)
    else:
        ovs = [int(o["minutes"]) for o in (rem_obj.get("overrides") or []) if isinstance(o, dict) and o.get("minutes") is not None]
        rem_min = min(ovs) if ovs else 0
    attendees = [
        {
            "name": str(a.get("displayName") or a.get("email") or ""),
            "email": str(a.get("email") or ""),
            "status": str(a.get("responseStatus") or "needsAction"),
            "organizer": bool(a.get("organizer", False)),
        }
        for a in (ev.get("attendees") or [])[:15]
        if isinstance(a, dict) and (a.get("email") or a.get("displayName"))
    ]
    acct_id = cal["accountId"]
    raw_id = cal["remoteId"]
    return {
        "id": f"google:{acct_id}:{raw_id}:{ev.get('id', '')}",
        "remoteEventId": str(ev.get("id", "")),
        "masterId": str(ev.get("recurringEventId") or ev.get("id", "")),
        "uid": str(ev.get("iCalUID") or ev.get("id", "")),
        "calendarId": cal["id"],
        "calendarName": cal["name"],
        "accountId": acct_id,
        "accountEmail": cal["accountEmail"],
        "provider": "google",
        "writable": cal["writable"],
        "title": str(ev.get("summary") or "(No title)"),
        "description": str(ev.get("description") or ""),
        "location": str(ev.get("location") or ""),
        "start": start_str,
        "end": end_str,
        "allDay": all_day,
        "color": ev_color,
        "recurrence": "none",
        "recurrenceUntil": "",
        "reminderMinutes": rem_min,
        "attendees": attendees,
        "originTimeZone": origin_tz if origin_tz != here_tz else "",
    }


def _fetch_google_cal_events(cal: dict[str, Any], headers: dict[str, str], query: str, here_tz: str) -> list[dict[str, Any]]:
    encoded_id = urllib.parse.quote(cal["remoteId"], safe="")
    cal_events: list[dict[str, Any]] = []
    page_token = ""
    for _ in range(10):
        url = f"{CAL_API_BASE}/calendars/{encoded_id}/events?{query}"
        if page_token:
            url += "&pageToken=" + urllib.parse.quote(page_token, safe="")
        try:
            ev_resp = _http_json(url, headers=headers)
        except Exception:
            break
        for ev in ev_resp.get("items", []):
            norm = _normalize_google_event(ev, cal, here_tz)
            if norm:
                cal_events.append(norm)
        page_token = str(ev_resp.get("nextPageToken") or "")
        if not page_token:
            break
    return cal_events


def _google_query(window_start: dt.datetime, window_end: dt.datetime) -> str:
    return urllib.parse.urlencode({
        "singleEvents": "true",
        "orderBy": "startTime",
        "timeMin": window_start.astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "timeMax": window_end.astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "maxResults": 250,
    })


def sync_google_calendars(window_start: dt.datetime, window_end: dt.datetime) -> dict[str, Any]:
    accounts = list_google_accounts(fresh=True)
    if not accounts:
        cache = {"calendars": [], "events": [], "lastSync": "", "error": ""}
        save_google_cache(cache)
        return cache

    prev_cache = load_google_cache()
    prev_vis = {c["id"]: c.get("visible", True) for c in prev_cache.get("calendars", []) if "id" in c}
    calendars: list[dict[str, Any]] = []
    events: list[dict[str, Any]] = []
    errors: list[str] = []
    query = _google_query(window_start, window_end)

    jobs: list[tuple[dict[str, Any], dict[str, str]]] = []
    for acct in accounts:
        acct_id = acct["accountId"]
        acct_email = acct["email"]
        try:
            token = ensure_access_token(account_id=acct_id)
            headers = {"Authorization": f"Bearer {token}"}
            cal_list_resp = _http_json(f"{CAL_API_BASE}/users/me/calendarList?maxResults=100", headers=headers)
        except Exception as exc:
            errors.append(f"{acct_email or acct_id}: {exc}")
            continue
        for idx, item in enumerate(cal_list_resp.get("items", [])):
            raw_id = str(item.get("id", ""))
            if not raw_id:
                continue
            cal_id = f"google:{acct_id}:{raw_id}"
            role = str(item.get("accessRole", "reader"))
            writable = role in ("owner", "writer")
            color = str(item.get("backgroundColor") or PRESET_COLORS[idx % len(PRESET_COLORS)]["hex"])
            name = str(item.get("summaryOverride") or item.get("summary") or raw_id)
            vis = prev_vis.get(cal_id, prev_vis.get(f"google:{raw_id}", bool(item.get("selected", True))))
            def_rems = [int(r["minutes"]) for r in (item.get("defaultReminders") or []) if isinstance(r, dict) and r.get("minutes") is not None]
            cal_rec = {
                "id": cal_id,
                "remoteId": raw_id,
                "accountId": acct_id,
                "accountEmail": acct_email,
                "name": name,
                "color": color,
                "provider": "google",
                "writable": writable,
                "primary": bool(item.get("primary", False)),
                "defaultReminderMinutes": min(def_rems) if def_rems else 0,
                "visible": vis,
            }
            calendars.append(cal_rec)
            jobs.append((cal_rec, headers))

    if errors and not calendars:
        raise RuntimeError("; ".join(errors))

    here_tz = local_tz_name()
    if jobs:
        with ThreadPoolExecutor(max_workers=min(6, len(jobs))) as pool:
            for chunk in pool.map(lambda j: _fetch_google_cal_events(j[0], j[1], query, here_tz), jobs):
                events.extend(chunk)

    cache = {
        "calendars": calendars,
        "events": events,
        "lastSync": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
        "error": "; ".join(errors),
    }
    save_google_cache(cache)
    return cache


def _to_google_payload(ev: dict[str, Any]) -> dict[str, Any]:
    all_day = bool(ev.get("allDay", False))
    payload: dict[str, Any] = {
        "summary": str(ev.get("title") or "(No title)"),
        "description": str(ev.get("description") or ""),
        "location": str(ev.get("location") or ""),
    }
    tz_name = str(ev.get("timeZone") or "").strip()
    zone = event_tz(tz_name)
    if all_day:
        start_d = str(ev.get("start", ""))[:10]
        end_d = str(ev.get("end", ""))[:10] or start_d
        s_dt = parse_iso_dt(start_d)
        e_dt = parse_iso_dt(end_d)
        if s_dt and e_dt and e_dt <= s_dt:
            end_d = (s_dt + dt.timedelta(days=1)).strftime("%Y-%m-%d")
        payload["start"] = {"date": start_d}
        payload["end"] = {"date": end_d}
    else:
        s_dt = parse_iso_dt(str(ev.get("start", "")))
        e_dt = parse_iso_dt(str(ev.get("end", "")))
        if not s_dt:
            raise RuntimeError("Invalid start date/time")
        if not e_dt or e_dt <= s_dt:
            e_dt = s_dt + dt.timedelta(hours=1)
        payload["start"] = {"dateTime": s_dt.replace(tzinfo=zone).isoformat()}
        payload["end"] = {"dateTime": e_dt.replace(tzinfo=zone).isoformat()}
        if tz_name:
            payload["start"]["timeZone"] = tz_name
            payload["end"]["timeZone"] = tz_name

    guests = clean_guests(ev.get("attendees"))
    if guests or ev.get("attendeesChanged"):
        payload["attendees"] = [
            {"email": g["email"], **({"displayName": g["name"]} if g["name"] else {})} for g in guests
        ]

    freq_map = {"daily": "DAILY", "weekly": "WEEKLY", "monthly": "MONTHLY", "yearly": "YEARLY"}
    rec = str(ev.get("recurrence", "none") or "none").lower()
    if rec in freq_map:
        rrule = f"RRULE:FREQ={freq_map[rec]}"
        if ev.get("recurrenceUntil"):
            u = str(ev["recurrenceUntil"])[:10].replace("-", "")
            rrule += f";UNTIL={u}T235959Z"
        payload["recurrence"] = [rrule]
    ev_hex = str(ev.get("color") or "").upper()
    if ev_hex in GOOGLE_COLOR_ID_BY_HEX:
        payload["colorId"] = GOOGLE_COLOR_ID_BY_HEX[ev_hex]
    rem_min = int(ev.get("reminderMinutes", 0) or 0)
    if rem_min > 0:
        payload["reminders"] = {"useDefault": False, "overrides": [{"method": "popup", "minutes": rem_min}]}
    return payload


def _lookup_cached_google_cal(cache: dict[str, Any], cal_id: str, acct_id: str, raw_cal: str) -> dict[str, Any]:
    return next(
        (c for c in cache.get("calendars", []) if c.get("id") == cal_id),
        {"id": cal_id, "remoteId": raw_cal, "accountId": acct_id, "accountEmail": "", "name": raw_cal, "color": PRESET_COLORS[0]["hex"], "writable": True, "defaultReminderMinutes": 0},
    )


def save_google_event(ev: dict[str, Any], window_start: dt.datetime | None = None, window_end: dt.datetime | None = None) -> dict[str, Any]:
    cal_id = str(ev.get("calendarId", ""))
    acct_id, raw_cal = split_google_cal_id(cal_id)
    token = ensure_access_token(account_id=acct_id)
    encoded_cal = urllib.parse.quote(raw_cal, safe="")
    remote_id = str(ev.get("remoteEventId", "")).strip()
    payload = json.dumps(_to_google_payload(ev)).encode("utf-8")
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
    notify = "?sendUpdates=all" if (clean_guests(ev.get("attendees")) or ev.get("attendeesChanged")) else ""

    if remote_id:
        encoded_ev = urllib.parse.quote(remote_id, safe="")
        saved = _http_json(f"{CAL_API_BASE}/calendars/{encoded_cal}/events/{encoded_ev}{notify}", method="PATCH", headers=headers, body=payload)
    else:
        saved = _http_json(f"{CAL_API_BASE}/calendars/{encoded_cal}/events{notify}", method="POST", headers=headers, body=payload)

    cache = load_google_cache()
    cal = _lookup_cached_google_cal(cache, cal_id, acct_id, raw_cal)
    rec = str(ev.get("recurrence") or "none").lower()
    if rec != "none" and window_start and window_end:
        fresh = _fetch_google_cal_events(cal, {"Authorization": f"Bearer {token}"}, _google_query(window_start, window_end), local_tz_name())
        cache["events"] = [e for e in cache.get("events", []) if e.get("calendarId") != cal["id"]] + fresh
    else:
        norm = _normalize_google_event(saved, cal, local_tz_name())
        if norm:
            cache["events"] = upsert_cache_item(cache.get("events", []), norm)
    save_google_cache(cache)
    return saved


def delete_google_event(calendar_id: str, remote_event_id: str) -> None:
    acct_id, raw_cal = split_google_cal_id(calendar_id)
    token = ensure_access_token(account_id=acct_id)
    encoded_cal = urllib.parse.quote(raw_cal, safe="")
    encoded_ev = urllib.parse.quote(remote_event_id, safe="")
    _http_json(f"{CAL_API_BASE}/calendars/{encoded_cal}/events/{encoded_ev}", method="DELETE", headers={"Authorization": f"Bearer {token}"})
    cache = load_google_cache()
    cache["events"] = remove_cache_events(cache.get("events", []), calendar_id, remote_event_id)
    save_google_cache(cache)
