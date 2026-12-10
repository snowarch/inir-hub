#!/usr/bin/env python3
"""Unified Tasks backend: Local + Google Tasks API v1 + Microsoft To Do API v1.0 (stdlib only)."""

from __future__ import annotations

import datetime as dt
import json
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import Any

from goa_bridge import find_goa_account_by_id
from google_calendar import ensure_access_token, list_google_accounts
from microsoft_calendar import ensure_ms_token, list_ms_accounts
from storage import PRESET_COLORS, new_id, read_json, state_dir, upsert_cache_item, write_json

USER_AGENT = "iNiRCalendar/1.0 (+https://github.com/snowarch/inir-hub)"
GTASKS_BASE = "https://tasks.googleapis.com/tasks/v1"
MS_TODO_BASE = "https://graph.microsoft.com/v1.0/me/todo"


def local_tasks_path() -> Path:
    return state_dir() / "inircalendar-tasks-local.json"


def cloud_tasks_cache_path() -> Path:
    return state_dir() / "inircalendar-tasks-cloud.json"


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
        detail = exc.read().decode("utf-8", errors="replace")[:260]
        try:
            parsed = json.loads(detail)
            err = parsed.get("error", {}).get("message") or str(parsed.get("error"))
            raise RuntimeError(f"Tasks API HTTP {exc.code}: {err}") from exc
        except json.JSONDecodeError:
            raise RuntimeError(f"Tasks API HTTP {exc.code}: {detail or exc.reason}") from exc
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Network error: {exc.reason}") from exc


def default_local_tasks() -> dict[str, Any]:
    return {
        "version": 1,
        "lists": [
            {
                "id": "tlist_local",
                "name": "My Tasks",
                "color": PRESET_COLORS[6]["hex"],
                "provider": "local",
                "writable": True,
            }
        ],
        "tasks": [],
    }


def load_local_tasks() -> dict[str, Any]:
    data = read_json(local_tasks_path(), None)
    if not isinstance(data, dict) or not isinstance(data.get("lists"), list):
        data = default_local_tasks()
        write_json(local_tasks_path(), data)
    if not data["lists"]:
        data["lists"] = default_local_tasks()["lists"]
    data.setdefault("tasks", [])
    return data


def save_local_tasks(data: dict[str, Any]) -> None:
    write_json(local_tasks_path(), data)


def load_cloud_tasks_cache() -> dict[str, Any]:
    data = read_json(cloud_tasks_cache_path(), None)
    if not isinstance(data, dict):
        return {"googleLists": [], "googleTasks": [], "msLists": [], "msTasks": []}
    data.setdefault("googleLists", [])
    data.setdefault("googleTasks", [])
    data.setdefault("msLists", [])
    data.setdefault("msTasks", [])
    return data


def save_cloud_tasks_cache(data: dict[str, Any]) -> None:
    write_json(cloud_tasks_cache_path(), data)


def split_task_list_id(list_id: str, prefix: str) -> tuple[str, str]:
    rest = list_id[len(prefix):] if list_id.startswith(prefix) else list_id
    if ":" in rest:
        cand, raw = rest.split(":", 1)
        if cand == "oauth" or cand.startswith("account_") or find_goa_account_by_id(cand):
            return cand, raw
    return "", rest


def _lookup_task_list(
    lists: list[dict[str, Any]],
    list_id: str,
    acct_id: str,
    raw_lid: str,
    provider: str,
) -> dict[str, Any]:
    default_name = "Google Tasks" if provider == "google" else "Microsoft To Do"
    default_color = PRESET_COLORS[6 if provider == "google" else 4]["hex"]
    return next(
        (lst for lst in lists if lst.get("id") == list_id),
        {
            "id": list_id,
            "remoteId": raw_lid,
            "accountId": acct_id,
            "accountEmail": "",
            "name": default_name,
            "color": default_color,
            "provider": provider,
            "writable": True,
        },
    )


def _normalize_google_task(t: dict[str, Any], lst: dict[str, Any]) -> dict[str, Any] | None:
    raw_tid = str(t.get("id", ""))
    if not raw_tid:
        return None
    due_raw = str(t.get("due") or "")
    return {
        "id": f"gtasks:{lst['accountId']}:{lst['remoteId']}:{raw_tid}",
        "remoteTaskId": raw_tid,
        "listId": lst["id"],
        "listName": lst["name"],
        "accountId": lst["accountId"],
        "accountEmail": lst["accountEmail"],
        "provider": "google",
        "writable": True,
        "title": str(t.get("title") or "(No title)"),
        "notes": str(t.get("notes") or ""),
        "dueDate": due_raw[:10] if len(due_raw) >= 10 else "",
        "dueTime": "",
        "completed": str(t.get("status", "")) == "completed",
        "priority": "normal",
        "color": lst["color"],
    }


def _normalize_ms_task(t: dict[str, Any], lst: dict[str, Any]) -> dict[str, Any] | None:
    raw_tid = str(t.get("id", ""))
    if not raw_tid:
        return None
    due_obj = t.get("dueDateTime") or {}
    due_raw = str(due_obj.get("dateTime") or "") if isinstance(due_obj, dict) else ""
    imp = str(t.get("importance") or "normal").lower()
    prio = "high" if imp == "high" else ("low" if imp == "low" else "normal")
    body = t.get("body") or {}
    notes = str(body.get("content") or "") if isinstance(body, dict) else ""
    return {
        "id": f"mstodo:{lst['accountId']}:{lst['remoteId']}:{raw_tid}",
        "remoteTaskId": raw_tid,
        "listId": lst["id"],
        "listName": lst["name"],
        "accountId": lst["accountId"],
        "accountEmail": lst["accountEmail"],
        "provider": "microsoft",
        "writable": True,
        "title": str(t.get("title") or "(No title)"),
        "notes": notes,
        "dueDate": due_raw[:10] if len(due_raw) >= 10 else "",
        "dueTime": "",
        "completed": str(t.get("status") or "").lower() == "completed",
        "priority": prio,
        "color": lst["color"],
    }


def _patch_cloud_task(
    cache_list_key: str,
    cache_tasks_key: str,
    list_id: str,
    acct_id: str,
    raw_lid: str,
    provider: str,
    saved: dict[str, Any],
    fallback_task_id: str = "",
    fallback_remote_id: str = "",
    completed_override: bool | None = None,
) -> None:
    cache = load_cloud_tasks_cache()
    lst = _lookup_task_list(cache.get(cache_list_key, []), list_id, acct_id, raw_lid, provider)
    norm_fn = _normalize_google_task if provider == "google" else _normalize_ms_task
    norm = norm_fn(saved, lst) if isinstance(saved, dict) else None
    tasks = cache.get(cache_tasks_key, [])
    if norm:
        cache[cache_tasks_key] = upsert_cache_item(tasks, norm)
    elif completed_override is not None:
        cache[cache_tasks_key] = [
            {**t, "completed": completed_override}
            if (t.get("listId") == list_id and (t.get("remoteTaskId") == fallback_remote_id or t.get("id") == fallback_task_id))
            else t
            for t in tasks
        ]
    save_cloud_tasks_cache(cache)


def _remove_cloud_task(cache_tasks_key: str, list_id: str, task_id: str, remote_task_id: str) -> None:
    cache = load_cloud_tasks_cache()
    cache[cache_tasks_key] = [
        t for t in cache.get(cache_tasks_key, [])
        if not (t.get("listId") == list_id and (t.get("remoteTaskId") == remote_task_id or t.get("id") == task_id))
    ]
    save_cloud_tasks_cache(cache)


def _fetch_google_list_tasks(lst: dict[str, Any], headers: dict[str, str]) -> list[dict[str, Any]]:
    encoded_lid = urllib.parse.quote(lst["remoteId"], safe="")
    try:
        t_resp = _http_json(
            f"{GTASKS_BASE}/lists/{encoded_lid}/tasks?showCompleted=true&showHidden=false&maxResults=100",
            headers=headers,
        )
    except Exception:
        return []
    out: list[dict[str, Any]] = []
    for t in t_resp.get("items", []):
        norm = _normalize_google_task(t, lst)
        if norm:
            out.append(norm)
    return out


def _fetch_ms_list_tasks(lst: dict[str, Any], headers: dict[str, str]) -> list[dict[str, Any]]:
    encoded_lid = urllib.parse.quote(lst["remoteId"], safe="")
    try:
        t_resp = _http_json(f"{MS_TODO_BASE}/lists/{encoded_lid}/tasks?$top=100", headers=headers)
    except Exception:
        return []
    out: list[dict[str, Any]] = []
    for t in t_resp.get("value", []):
        norm = _normalize_ms_task(t, lst)
        if norm:
            out.append(norm)
    return out


def sync_google_tasks() -> None:
    accounts = list_google_accounts(fresh=True)
    g_lists: list[dict[str, Any]] = []
    jobs: list[tuple[dict[str, Any], dict[str, str]]] = []

    for acct in accounts:
        acct_id = acct["accountId"]
        acct_email = acct["email"]
        try:
            token = ensure_access_token(account_id=acct_id)
            headers = {"Authorization": f"Bearer {token}"}
            lists_resp = _http_json(f"{GTASKS_BASE}/users/@me/lists?maxResults=50", headers=headers)
        except Exception:
            continue
        for idx, item in enumerate(lists_resp.get("items", [])):
            raw_lid = str(item.get("id", ""))
            if not raw_lid:
                continue
            lst = {
                "id": f"gtasks:{acct_id}:{raw_lid}",
                "remoteId": raw_lid,
                "accountId": acct_id,
                "accountEmail": acct_email,
                "name": str(item.get("title") or "Google Tasks"),
                "color": PRESET_COLORS[(idx + 6) % len(PRESET_COLORS)]["hex"],
                "provider": "google",
                "writable": True,
            }
            g_lists.append(lst)
            jobs.append((lst, headers))

    g_tasks: list[dict[str, Any]] = []
    if jobs:
        with ThreadPoolExecutor(max_workers=min(6, len(jobs))) as pool:
            for chunk in pool.map(lambda j: _fetch_google_list_tasks(j[0], j[1]), jobs):
                g_tasks.extend(chunk)

    cache = load_cloud_tasks_cache()
    cache["googleLists"] = g_lists
    cache["googleTasks"] = g_tasks
    save_cloud_tasks_cache(cache)


def sync_microsoft_todo() -> None:
    accounts = list_ms_accounts(fresh=True)
    ms_lists: list[dict[str, Any]] = []
    jobs: list[tuple[dict[str, Any], dict[str, str]]] = []

    for acct in accounts:
        acct_id = acct["accountId"]
        acct_email = acct["email"]
        try:
            token = ensure_ms_token(account_id=acct_id)
            headers = {"Authorization": f"Bearer {token}"}
            lists_resp = _http_json(f"{MS_TODO_BASE}/lists?$top=50", headers=headers)
        except Exception:
            continue
        for idx, item in enumerate(lists_resp.get("value", [])):
            raw_lid = str(item.get("id", ""))
            if not raw_lid:
                continue
            lst = {
                "id": f"mstodo:{acct_id}:{raw_lid}",
                "remoteId": raw_lid,
                "accountId": acct_id,
                "accountEmail": acct_email,
                "name": str(item.get("displayName") or "Microsoft To Do"),
                "color": PRESET_COLORS[(idx + 4) % len(PRESET_COLORS)]["hex"],
                "provider": "microsoft",
                "writable": True,
            }
            ms_lists.append(lst)
            jobs.append((lst, headers))

    ms_tasks: list[dict[str, Any]] = []
    if jobs:
        with ThreadPoolExecutor(max_workers=min(6, len(jobs))) as pool:
            for chunk in pool.map(lambda j: _fetch_ms_list_tasks(j[0], j[1]), jobs):
                ms_tasks.extend(chunk)

    cache = load_cloud_tasks_cache()
    cache["msLists"] = ms_lists
    cache["msTasks"] = ms_tasks
    save_cloud_tasks_cache(cache)


def build_tasks_snapshot(google_connected: bool, ms_connected: bool) -> dict[str, Any]:
    local = load_local_tasks()
    cloud = load_cloud_tasks_cache()
    local_lists = local.get("lists", [])
    lmap = {lst["id"]: lst for lst in local_lists}

    local_tasks = []
    for t in local.get("tasks", []):
        lst = lmap.get(t.get("listId", ""), local_lists[0])
        local_tasks.append(
            {
                "id": str(t.get("id", "")),
                "remoteTaskId": "",
                "listId": str(t.get("listId") or lst["id"]),
                "listName": str(lst.get("name", "My Tasks")),
                "provider": "local",
                "writable": True,
                "title": str(t.get("title") or "(No title)"),
                "notes": str(t.get("notes") or ""),
                "dueDate": str(t.get("dueDate") or ""),
                "dueTime": str(t.get("dueTime") or ""),
                "completed": bool(t.get("completed", False)),
                "priority": str(t.get("priority") or "normal"),
                "color": str(t.get("color") or lst.get("color") or PRESET_COLORS[6]["hex"]),
            }
        )

    g_lists = cloud.get("googleLists", []) if google_connected else []
    g_tasks = cloud.get("googleTasks", []) if google_connected else []
    m_lists = cloud.get("msLists", []) if ms_connected else []
    m_tasks = cloud.get("msTasks", []) if ms_connected else []

    all_tasks = local_tasks + g_tasks + m_tasks
    all_tasks.sort(key=lambda t: (bool(t.get("completed")), str(t.get("dueDate") or "9999-99-99"), str(t.get("title", ""))))
    return {
        "taskLists": local_lists + g_lists + m_lists,
        "tasks": all_tasks,
    }


def save_task(task: dict[str, Any]) -> None:
    list_id = str(task.get("listId") or "tlist_local")
    title = str(task.get("title") or "(No title)").strip()
    notes = str(task.get("notes") or "").strip()
    due_date = str(task.get("dueDate") or "").strip()[:10]
    due_time = str(task.get("dueTime") or "").strip()[:5]
    completed = bool(task.get("completed", False))
    priority = str(task.get("priority") or "normal").lower()
    color = str(task.get("color") or "")
    remote_id = str(task.get("remoteTaskId") or "").strip()

    if list_id.startswith("gtasks:"):
        acct_id, raw = split_task_list_id(list_id, "gtasks:")
        token = ensure_access_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        payload: dict[str, Any] = {
            "title": title,
            "notes": notes,
            "status": "completed" if completed else "needsAction",
        }
        if due_date:
            payload["due"] = f"{due_date}T00:00:00.000Z"
        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
        body = json.dumps(payload).encode("utf-8")
        if remote_id:
            enc_tid = urllib.parse.quote(remote_id, safe="")
            saved = _http_json(f"{GTASKS_BASE}/lists/{raw_lid}/tasks/{enc_tid}", method="PATCH", headers=headers, body=body)
        else:
            saved = _http_json(f"{GTASKS_BASE}/lists/{raw_lid}/tasks", method="POST", headers=headers, body=body)
        _patch_cloud_task("googleLists", "googleTasks", list_id, acct_id, raw, "google", saved)
        return

    if list_id.startswith("mstodo:"):
        acct_id, raw = split_task_list_id(list_id, "mstodo:")
        token = ensure_ms_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        payload = {
            "title": title,
            "status": "completed" if completed else "notStarted",
            "importance": priority if priority in ("low", "normal", "high") else "normal",
            "body": {"contentType": "text", "content": notes},
        }
        if due_date:
            payload["dueDateTime"] = {"dateTime": f"{due_date}T00:00:00", "timeZone": "UTC"}
        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
        body = json.dumps(payload).encode("utf-8")
        if remote_id:
            enc_tid = urllib.parse.quote(remote_id, safe="")
            saved = _http_json(f"{MS_TODO_BASE}/lists/{raw_lid}/tasks/{enc_tid}", method="PATCH", headers=headers, body=body)
        else:
            saved = _http_json(f"{MS_TODO_BASE}/lists/{raw_lid}/tasks", method="POST", headers=headers, body=body)
        _patch_cloud_task("msLists", "msTasks", list_id, acct_id, raw, "microsoft", saved)
        return

    local = load_local_tasks()
    tid = str(task.get("id") or "").strip() or new_id("task")
    rec = {
        "id": tid,
        "listId": list_id,
        "title": title,
        "notes": notes,
        "dueDate": due_date,
        "dueTime": due_time,
        "completed": completed,
        "priority": priority,
        "color": color,
        "updatedAt": dt.datetime.now().strftime("%Y-%m-%dT%H:%M:%S"),
    }
    tasks = local["tasks"]
    idx = next((i for i, item in enumerate(tasks) if item.get("id") == tid), -1)
    if idx >= 0:
        tasks[idx] = rec
    else:
        tasks.append(rec)
    save_local_tasks(local)


def toggle_task(list_id: str, task_id: str, remote_task_id: str, completed: bool) -> None:
    if list_id.startswith("gtasks:"):
        acct_id, raw = split_task_list_id(list_id, "gtasks:")
        token = ensure_access_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        enc_tid = urllib.parse.quote(remote_task_id, safe="")
        body = json.dumps({"status": "completed" if completed else "needsAction"}).encode("utf-8")
        saved = _http_json(
            f"{GTASKS_BASE}/lists/{raw_lid}/tasks/{enc_tid}",
            method="PATCH",
            headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            body=body,
        )
        _patch_cloud_task("googleLists", "googleTasks", list_id, acct_id, raw, "google", saved, task_id, remote_task_id, completed)
        return

    if list_id.startswith("mstodo:"):
        acct_id, raw = split_task_list_id(list_id, "mstodo:")
        token = ensure_ms_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        enc_tid = urllib.parse.quote(remote_task_id, safe="")
        body = json.dumps({"status": "completed" if completed else "notStarted"}).encode("utf-8")
        saved = _http_json(
            f"{MS_TODO_BASE}/lists/{raw_lid}/tasks/{enc_tid}",
            method="PATCH",
            headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            body=body,
        )
        _patch_cloud_task("msLists", "msTasks", list_id, acct_id, raw, "microsoft", saved, task_id, remote_task_id, completed)
        return

    local = load_local_tasks()
    for t in local["tasks"]:
        if t.get("id") == task_id:
            t["completed"] = completed
    save_local_tasks(local)


def delete_task(list_id: str, task_id: str, remote_task_id: str) -> None:
    if list_id.startswith("gtasks:"):
        acct_id, raw = split_task_list_id(list_id, "gtasks:")
        token = ensure_access_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        enc_tid = urllib.parse.quote(remote_task_id, safe="")
        _http_json(
            f"{GTASKS_BASE}/lists/{raw_lid}/tasks/{enc_tid}",
            method="DELETE",
            headers={"Authorization": f"Bearer {token}"},
        )
        _remove_cloud_task("googleTasks", list_id, task_id, remote_task_id)
        return

    if list_id.startswith("mstodo:"):
        acct_id, raw = split_task_list_id(list_id, "mstodo:")
        token = ensure_ms_token(account_id=acct_id)
        raw_lid = urllib.parse.quote(raw, safe="")
        enc_tid = urllib.parse.quote(remote_task_id, safe="")
        _http_json(
            f"{MS_TODO_BASE}/lists/{raw_lid}/tasks/{enc_tid}",
            method="DELETE",
            headers={"Authorization": f"Bearer {token}"},
        )
        _remove_cloud_task("msTasks", list_id, task_id, remote_task_id)
        return

    local = load_local_tasks()
    local["tasks"] = [t for t in local["tasks"] if t.get("id") != task_id]
    save_local_tasks(local)


def save_local_tasklist(name: str, color: str) -> None:
    local = load_local_tasks()
    local["lists"].append(
        {
            "id": new_id("tlist"),
            "name": name.strip() or "Tasks",
            "color": color or PRESET_COLORS[6]["hex"],
            "provider": "local",
            "writable": True,
        }
    )
    save_local_tasks(local)


def delete_local_tasklist(list_id: str) -> None:
    local = load_local_tasks()
    if len(local["lists"]) <= 1:
        raise RuntimeError("At least one local task list must remain")
    local["lists"] = [lst for lst in local["lists"] if lst.get("id") != list_id]
    local["tasks"] = [t for t in local["tasks"] if t.get("listId") != list_id]
    save_local_tasks(local)
