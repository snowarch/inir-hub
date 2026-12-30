#!/usr/bin/env python3
"""Offline unit tests for iNiRCalendar backend (stdlib unittest only)."""

from __future__ import annotations

import datetime as dt
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import calendar_backend  # noqa: E402
import google_calendar  # noqa: E402
import microsoft_calendar  # noqa: E402
import tasks_backend  # noqa: E402
from caldav_client import _extract_dav_events, _parse_propfind_responses, load_caldav_store, save_caldav_event, save_caldav_store  # noqa: E402
from goa_bridge import _parse_busctl_objects  # noqa: E402
from google_calendar import _normalize_google_event, _to_google_payload, load_google_cache, save_google_cache, split_google_cal_id  # noqa: E402
from ics_codec import export_ics, parse_ics  # noqa: E402
from microsoft_calendar import _normalize_ms_event, _to_ms_payload, load_ms_cache, save_ms_cache, split_ms_cal_id  # noqa: E402
from storage import remove_cache_events, upsert_cache_item  # noqa: E402
from tasks_backend import load_cloud_tasks_cache, save_cloud_tasks_cache, split_task_list_id  # noqa: E402


class CalendarBackendTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ)
        self.env["XDG_STATE_HOME"] = self.tmp.name

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def _run_cli(self, cmd: str, payload: dict | None = None) -> dict:
        proc = subprocess.run(
            [sys.executable, str(SCRIPT_DIR / "calendar_backend.py"), cmd, json.dumps(payload or {})],
            env=self.env,
            capture_output=True,
            text=True,
            check=True,
        )
        return json.loads(proc.stdout)

    def test_load_creates_default_personal_calendar(self) -> None:
        res = self._run_cli("load")
        self.assertTrue(res["ok"])
        self.assertEqual(len(res["calendars"]), 1)
        self.assertEqual(res["calendars"][0]["id"], "local_personal")

    def test_event_crud_and_weekly_recurrence(self) -> None:
        saved = self._run_cli(
            "event_save",
            {
                "start": "2026-12-01",
                "end": "2026-12-31",
                "event": {
                    "calendarId": "local_personal",
                    "title": "Team Standup",
                    "start": "2026-12-01T09:00:00",
                    "end": "2026-12-01T09:30:00",
                    "allDay": False,
                    "recurrence": "weekly",
                    "location": "Room A",
                },
            },
        )
        self.assertEqual(len(saved["events"]), 5)
        master_id = saved["events"][0]["masterId"]

        deleted = self._run_cli(
            "event_delete",
            {"start": "2026-12-01", "end": "2026-12-31", "calendarId": "local_personal", "masterId": master_id},
        )
        self.assertEqual(len(deleted["events"]), 0)

    def test_ics_roundtrip_and_rrule(self) -> None:
        sample = "\r\n".join(
            [
                "BEGIN:VCALENDAR",
                "VERSION:2.0",
                "BEGIN:VEVENT",
                "UID:demo-1@example.com",
                "DTSTART:20261201T100000",
                "DTEND:20261201T110000",
                "RRULE:FREQ=DAILY;COUNT=3",
                "EXDATE:20261202T100000",
                "SUMMARY:Daily Sync",
                "LOCATION:HQ",
                "END:VEVENT",
                "END:VCALENDAR",
            ]
        )
        parsed = parse_ics(
            sample,
            "ics_test",
            "Test Feed",
            "#3584E4",
            dt.datetime(2026, 12, 1),
            dt.datetime(2026, 12, 10),
        )
        self.assertEqual(len(parsed), 2)
        self.assertEqual(parsed[0]["title"], "Daily Sync")

        exported = export_ics(parsed, "Exported")
        self.assertIn("BEGIN:VCALENDAR", exported)
        self.assertIn("SUMMARY:Daily Sync", exported)

    def test_microsoft_payload_and_caldav_xml(self) -> None:
        ms = _to_ms_payload(
            {
                "title": "Design Review",
                "allDay": False,
                "start": "2026-12-08T14:00:00",
                "end": "2026-12-08T15:00:00",
                "location": "Teams",
                "description": "Q4 roadmap",
            }
        )
        self.assertEqual(ms["subject"], "Design Review")
        self.assertEqual(ms["location"]["displayName"], "Teams")

        dav_xml = (
            b'<?xml version="1.0" encoding="utf-8"?>'
            b'<D:multistatus xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav">'
            b"<D:response><D:href>/dav/ev1.ics</D:href><D:propstat><D:prop>"
            b"<C:calendar-data>BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Hi\nEND:VEVENT\nEND:VCALENDAR</C:calendar-data>"
            b"</D:prop></D:propstat></D:response></D:multistatus>"
        )
        extracted = _extract_dav_events(dav_xml)
        self.assertEqual(len(extracted), 1)
        self.assertEqual(extracted[0][0], "/dav/ev1.ics")

    def test_tasks_crud_and_toggle(self) -> None:
        saved = self._run_cli(
            "task_save",
            {
                "task": {
                    "listId": "tlist_local",
                    "title": "Submit project report",
                    "dueDate": "2026-12-10",
                    "priority": "high",
                    "notes": "Include charts",
                }
            },
        )
        self.assertEqual(len(saved["tasks"]), 1)
        tid = saved["tasks"][0]["id"]
        self.assertFalse(saved["tasks"][0]["completed"])

        toggled = self._run_cli("task_toggle", {"listId": "tlist_local", "id": tid, "completed": True})
        self.assertTrue(toggled["tasks"][0]["completed"])

        deleted = self._run_cli("task_delete", {"listId": "tlist_local", "id": tid})
        self.assertEqual(len(deleted["tasks"]), 0)

    def test_multi_account_goa_and_id_parsing(self) -> None:
        raw_busctl = json.dumps({
            "data": [{
                "/org/gnome/OnlineAccounts/Accounts/account_100_0": {
                    "org.gnome.OnlineAccounts.Account": {
                        "Id": {"type": "s", "data": "account_100_0"},
                        "ProviderType": {"type": "s", "data": "google"},
                        "PresentationIdentity": {"type": "s", "data": "work@gmail.com"},
                        "AttentionNeeded": {"type": "b", "data": False},
                    },
                    "org.gnome.OnlineAccounts.OAuth2Based": {},
                },
                "/org/gnome/OnlineAccounts/Accounts/account_100_1": {
                    "org.gnome.OnlineAccounts.Account": {
                        "Id": {"type": "s", "data": "account_100_1"},
                        "ProviderType": {"type": "s", "data": "google"},
                        "PresentationIdentity": {"type": "s", "data": "personal@gmail.com"},
                        "AttentionNeeded": {"type": "b", "data": False},
                    },
                    "org.gnome.OnlineAccounts.OAuth2Based": {},
                },
            }]
        })
        parsed = _parse_busctl_objects(raw_busctl)
        self.assertEqual(len(parsed), 2)
        self.assertEqual({a["email"] for a in parsed}, {"work@gmail.com", "personal@gmail.com"})

        self.assertEqual(split_google_cal_id("google:account_100_1:primary"), ("account_100_1", "primary"))
        self.assertEqual(split_google_cal_id("google:oauth:work@gmail.com"), ("oauth", "work@gmail.com"))
        self.assertEqual(split_google_cal_id("google:legacy@gmail.com"), ("", "legacy@gmail.com"))
        self.assertEqual(split_ms_cal_id("ms:account_200_0:AAMk123"), ("account_200_0", "AAMk123"))
        self.assertEqual(split_task_list_id("gtasks:account_100_0:MDk3", "gtasks:"), ("account_100_0", "MDk3"))
        self.assertEqual(split_task_list_id("mstodo:account_200_0:AQMk", "mstodo:"), ("account_200_0", "AQMk"))

        g_payload = _to_google_payload({
            "title": "Standup",
            "allDay": False,
            "start": "2026-12-10T10:00:00",
            "end": "2026-12-10T10:30:00",
            "reminderMinutes": 15,
            "timeZone": "Europe/Madrid",
            "attendees": [{"email": "alice@example.com", "name": "Alice"}, {"email": "bad-email"}],
        })
        self.assertEqual(g_payload["reminders"]["overrides"][0]["minutes"], 15)
        self.assertEqual(g_payload["start"]["timeZone"], "Europe/Madrid")
        self.assertEqual(len(g_payload["attendees"]), 1)
        self.assertEqual(g_payload["attendees"][0]["email"], "alice@example.com")

        ms_guests = _to_ms_payload({
            "title": "Sync",
            "allDay": False,
            "start": "2026-12-10T15:00:00",
            "end": "2026-12-10T16:00:00",
            "timeZone": "America/New_York",
            "attendees": [{"email": "bob@example.com", "name": "Bob"}],
        })
        self.assertEqual(len(ms_guests["attendees"]), 1)
        self.assertEqual(ms_guests["attendees"][0]["emailAddress"]["address"], "bob@example.com")
        self.assertEqual(ms_guests["start"]["dateTime"], "2026-12-10T20:00:00")

        toggled = self._run_cli("cal_toggle", {"ids": ["local_personal"], "visible": False})
        self.assertFalse(toggled["calendars"][0]["visible"])

        propfind_xml = (
            b'<?xml version="1.0" encoding="utf-8"?>'
            b'<D:multistatus xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav" xmlns:A="http://apple.com/ns/ical/">'
            b"<D:response><D:href>/remote.php/dav/calendars/alice/work/</D:href><D:propstat><D:prop>"
            b"<D:resourcetype><D:collection/><C:calendar/></D:resourcetype>"
            b"<D:displayname>Work</D:displayname><A:calendar-color>#3584E4FF</A:calendar-color>"
            b"</D:prop></D:propstat></D:response></D:multistatus>"
        )
        cols = _parse_propfind_responses(propfind_xml, "https://cloud.example.com/remote.php/dav/calendars/alice/")
        self.assertEqual(len(cols), 1)
        self.assertTrue(cols[0]["isCalendar"])
        self.assertEqual(cols[0]["name"], "Work")
        self.assertEqual(cols[0]["href"], "https://cloud.example.com/remote.php/dav/calendars/alice/work/")

    def test_incremental_cache_patching(self) -> None:
        items = [{"id": "a", "v": 1}, {"id": "b", "v": 2}]
        patched = upsert_cache_item(items, {"id": "b", "v": 99})
        self.assertEqual([x["v"] for x in patched], [1, 99])
        appended = upsert_cache_item(patched, {"id": "c", "v": 3})
        self.assertEqual(len(appended), 3)
        trimmed = remove_cache_events(
            [
                {"id": "google:a1:primary:ev1", "calendarId": "google:a1:primary", "remoteEventId": "ev1"},
                {"id": "google:a1:primary:ev2", "calendarId": "google:a1:primary", "remoteEventId": "ev2"},
            ],
            "google:a1:primary",
            "ev1",
        )
        self.assertEqual([e["remoteEventId"] for e in trimmed], ["ev2"])

    def test_google_and_ms_incremental_save_delete_skip_full_sync(self) -> None:
        with mock.patch.dict(os.environ, self.env):
            g_cal_id = "google:account_1:primary"
            save_google_cache({
                "calendars": [{"id": g_cal_id, "remoteId": "primary", "accountId": "account_1", "accountEmail": "u@gmail.com", "name": "Primary", "color": "#4285F4", "writable": True, "defaultReminderMinutes": 0}],
                "events": [],
                "lastSync": "",
                "error": "",
            })
            g_remote = {
                "id": "g_ev_1",
                "summary": "Fast Meeting",
                "start": {"dateTime": "2026-12-10T10:00:00-06:00", "timeZone": "America/Mexico_City"},
                "end": {"dateTime": "2026-12-10T11:00:00-06:00", "timeZone": "America/Mexico_City"},
            }
            with mock.patch.object(google_calendar, "ensure_access_token", return_value="tok"), \
                 mock.patch.object(google_calendar, "_http_json", return_value=g_remote), \
                 mock.patch.object(calendar_backend, "list_google_accounts", return_value=[{"accountId": "account_1", "email": "u@gmail.com", "source": "goa", "path": "/goa/1"}]), \
                 mock.patch.object(calendar_backend, "sync_google_calendars") as sync_mock:
                snap = calendar_backend._cmd_event_save({
                    "event": {"calendarId": g_cal_id, "title": "Fast Meeting", "start": "2026-12-10T10:00:00", "end": "2026-12-10T11:00:00"},
                    "start": "2026-12-01",
                    "end": "2026-12-31",
                })
                sync_mock.assert_not_called()
                self.assertEqual([e["title"] for e in snap["events"]], ["Fast Meeting"])
                self.assertEqual(len(load_google_cache()["events"]), 1)

                snap2 = calendar_backend._cmd_event_delete({
                    "calendarId": g_cal_id,
                    "remoteEventId": "g_ev_1",
                    "start": "2026-12-01",
                    "end": "2026-12-31",
                })
                sync_mock.assert_not_called()
                self.assertEqual(snap2["events"], [])
                self.assertEqual(load_google_cache()["events"], [])

            ms_cal_id = "ms:account_2:calA"
            save_ms_cache({
                "calendars": [{"id": ms_cal_id, "remoteId": "calA", "accountId": "account_2", "accountEmail": "u@outlook.com", "name": "Calendar", "color": "#0078D4", "writable": True, "defaultReminderMinutes": 0}],
                "events": [],
                "lastSync": "",
                "error": "",
            })
            ms_remote = {
                "id": "ms_ev_1",
                "subject": "Outlook Fast",
                "isAllDay": False,
                "start": {"dateTime": "2026-12-10T14:00:00.0000000", "timeZone": "UTC"},
                "end": {"dateTime": "2026-12-10T15:00:00.0000000", "timeZone": "UTC"},
            }
            norm_ms = _normalize_ms_event(ms_remote, load_ms_cache()["calendars"][0])
            self.assertEqual(norm_ms["remoteEventId"], "ms_ev_1")
            with mock.patch.object(microsoft_calendar, "ensure_ms_token", return_value="mstok"), \
                 mock.patch.object(microsoft_calendar, "_http_json", return_value=ms_remote), \
                 mock.patch.object(calendar_backend, "sync_ms_calendars") as ms_sync_mock:
                microsoft_calendar.save_ms_event({"calendarId": ms_cal_id, "title": "Outlook Fast", "start": "2026-12-10T08:00:00", "end": "2026-12-10T09:00:00"})
                ms_sync_mock.assert_not_called()
                self.assertEqual(len(load_ms_cache()["events"]), 1)
                microsoft_calendar.delete_ms_event(ms_cal_id, "ms_ev_1")
                self.assertEqual(load_ms_cache()["events"], [])

    def test_caldav_and_tasks_incremental_cache(self) -> None:
        with mock.patch.dict(os.environ, self.env):
            cal_id = "caldav_1"
            save_caldav_store({
                "accounts": [{"id": cal_id, "name": "Nextcloud", "url": "https://dav.example/cal/", "username": "u", "password": "p", "color": "#9141AC"}],
                "events": [],
                "statuses": {},
            })
            with mock.patch("caldav_client._dav_request", return_value=(201, b"")):
                save_caldav_event({
                    "calendarId": cal_id,
                    "uid": "dav-u1",
                    "title": "DAV Fast",
                    "start": "2026-12-10T09:00:00",
                    "end": "2026-12-10T10:00:00",
                })
            self.assertEqual([e["title"] for e in load_caldav_store()["events"]], ["DAV Fast"])

            glist_id = "gtasks:account_1:L1"
            save_cloud_tasks_cache({
                "googleLists": [{"id": glist_id, "remoteId": "L1", "accountId": "account_1", "accountEmail": "u@gmail.com", "name": "Tasks", "color": "#2EC27E", "provider": "google", "writable": True}],
                "googleTasks": [],
                "msLists": [],
                "msTasks": [],
            })
            with mock.patch.object(tasks_backend, "ensure_access_token", return_value="tok"), \
                 mock.patch.object(tasks_backend, "_http_json", return_value={"id": "T1", "title": "Buy coffee", "status": "needsAction"}), \
                 mock.patch.object(tasks_backend, "sync_google_tasks") as tsync_mock:
                tasks_backend.save_task({"listId": glist_id, "title": "Buy coffee"})
                tsync_mock.assert_not_called()
                self.assertEqual([t["title"] for t in load_cloud_tasks_cache()["googleTasks"]], ["Buy coffee"])
            with mock.patch.object(tasks_backend, "ensure_access_token", return_value="tok"), \
                 mock.patch.object(tasks_backend, "_http_json", return_value={}):
                tasks_backend.toggle_task(glist_id, f"{glist_id}:T1", "T1", True)
                self.assertTrue(load_cloud_tasks_cache()["googleTasks"][0]["completed"])
                tasks_backend.delete_task(glist_id, f"{glist_id}:T1", "T1")
                self.assertEqual(load_cloud_tasks_cache()["googleTasks"], [])

    def test_caldav_add_syncs_before_building_snapshot(self) -> None:
        dav_xml = (
            b'<?xml version="1.0" encoding="utf-8"?>'
            b'<D:multistatus xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav">'
            b"<D:response><D:href>/dav/ev1.ics</D:href><D:propstat><D:prop>"
            b"<C:calendar-data>BEGIN:VCALENDAR\nBEGIN:VEVENT\nUID:caldav-sync-1\n"
            b"DTSTART:20261210T090000\nDTEND:20261210T100000\nSUMMARY:Synced DAV\n"
            b"END:VEVENT\nEND:VCALENDAR</C:calendar-data>"
            b"</D:prop></D:propstat></D:response></D:multistatus>"
        )
        with mock.patch.dict(os.environ, self.env), \
             mock.patch("caldav_client._dav_request", return_value=(207, dav_xml)):
            snap = calendar_backend._cmd_caldav_add({
                "name": "Nextcloud",
                "url": "https://dav.example/cal/",
                "username": "u",
                "password": "p",
                "start": "2026-12-01",
                "end": "2026-12-31",
            })
            self.assertEqual(snap["syncErrors"], [])
            self.assertEqual([e["title"] for e in snap["events"]], ["Synced DAV"])

    def test_goa_signin_filters_mesa_vdrm_noise(self) -> None:
        import goa_bridge
        noisy_stderr = (
            "MESA: warning: failed to connect to vdrm backend\n"
            "MESA: error: failed to connect: No such file or directory\n"
            "MESA: error: failed to connect to vdrm backend\n"
            "Sign-in cancelled\n"
        )
        self.assertEqual(goa_bridge._clean_stderr(noisy_stderr), "Sign-in cancelled")
        self.assertEqual(
            goa_bridge._extract_helper_error('{"ok": false, "error": "Unable to connect to GOA daemon"}\n', noisy_stderr),
            "Unable to connect to GOA daemon",
        )
        self.assertEqual(goa_bridge._extract_helper_error("", noisy_stderr), "Sign-in cancelled")
        only_mesa = "MESA: warning: failed to connect to vdrm backend\nMESA: error: failed to connect to vdrm backend\n"
        self.assertEqual(goa_bridge._clean_stderr(only_mesa), "")
        with mock.patch.dict(os.environ, {"GDK_DISABLE": "gl"}, clear=True):
            env = goa_bridge._safe_gtk_env({"XDG_CURRENT_DESKTOP": "GNOME"})
            self.assertEqual(env["GSK_RENDERER"], "cairo")
            self.assertEqual(env["GDK_DISABLE"], "gl,vulkan")
            self.assertEqual(env["XDG_CURRENT_DESKTOP"], "GNOME")

    def test_nix_wrapper_gio_modules_discovery(self) -> None:
        import goa_bridge
        from pathlib import Path
        with tempfile.TemporaryDirectory() as td:
            fake_mod = Path(td) / "nix" / "store" / "abc-glib-networking-2.80" / "lib" / "gio" / "modules"
            fake_mod.mkdir(parents=True)
            wrapper = Path(td) / "goa-oauth2-handler"
            wrapper.write_text(
                f'#!/bin/sh\nexport GIO_EXTRA_MODULES="/nix/store/abc-glib-networking-2.80/lib/gio/modules"\nexec true\n',
                encoding="utf-8",
            )
            with mock.patch.object(goa_bridge, "_discover_gio_modules", return_value=[str(fake_mod)]), \
                 mock.patch.dict(os.environ, {}, clear=True):
                env = goa_bridge._safe_gtk_env()
                self.assertIn(str(fake_mod), env.get("GIO_EXTRA_MODULES", ""))


if __name__ == "__main__":
    unittest.main()
