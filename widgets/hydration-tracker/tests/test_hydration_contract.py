"""Contract tests: all records and paths are synthetic; no GTK/session required."""
from __future__ import annotations

import datetime as dt
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from hydration_backend import JournalStore
from hydration_contract import SCHEMA_VERSION, empty_journal, validate_journal, JournalLimitError, JournalConflictError, MAX_DAY_ML, MAX_DAY_ENTRIES


UTC_PLUS_2 = dt.timezone(dt.timedelta(hours=2))
BASE = dt.datetime(2028, 2, 29, 23, 45, tzinfo=UTC_PLUS_2)


class ContractTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / "nested" / "fixture.json"
        self.backend = JournalStore(self.path)

    def test_read_missing_has_no_side_effects(self):
        self.assertEqual(self.backend.read(), empty_journal())
        self.assertFalse(self.path.parent.exists())

    def test_existing_v1_bytes_and_unknown_fields_preserved(self):
        self.path.parent.mkdir()
        original = {"version":1,"days":{"2028-02-28":[{"ml":250,"time":"legacy-string","future_field":"kept"}]},
                    "future_metadata":{"foo":"bar"}}
        data = json.dumps(original, indent=2).encode()
        self.path.write_bytes(data)
        self.assertEqual(self.backend.read(), original)
        self.assertEqual(self.path.read_bytes(), data)
        result = self.backend.add(500, now=BASE)
        self.assertEqual(result["days"]["2028-02-28"], original["days"]["2028-02-28"])
        self.assertEqual(result["future_metadata"], original["future_metadata"])
        self.assertEqual(result["version"], SCHEMA_VERSION)
        self.assertEqual(set(result["days"]["2028-02-29"][0]), {"ml","time"})

    def test_local_date_timezone_and_undo(self):
        a = self.backend.add(250, now=BASE)
        self.assertEqual(a["days"]["2028-02-29"], [{"ml":250,"time":"2028-02-29T23:45:00+02:00"}])
        later = BASE + dt.timedelta(minutes=20)
        b = self.backend.add(500, now=later)
        self.assertEqual(b["days"]["2028-03-01"][0]["time"], "2028-03-01T00:05:00+02:00")
        self.assertEqual(self.backend.undo_today(now=later)["days"]["2028-03-01"], [])
        self.assertEqual(self.backend.read()["days"]["2028-02-29"][0]["ml"],250)

    def test_undo_empty_is_noop(self):
        self.assertEqual(self.backend.undo_today(now=BASE), empty_journal())
        self.assertFalse(self.path.exists())

    def test_invalid_amount_does_not_create_storage(self):
        for amount in (True, 0, -1, 1001, 10.1, "100", None):
            with self.subTest(amount=amount), self.assertRaises(ValueError):
                self.backend.add(amount, now=BASE)
        self.assertFalse(self.path.parent.exists())

    def test_corrupt_or_future_version_never_overwritten(self):
        self.path.parent.mkdir()
        for data in (b"{broken", b'{"version":2,"days":{}}', b'{"version":1,"days":{"bad":[]}}',
                     b'{"version":1,"days":{"2028-02-28":[{"ml":0,"time":"x"}]}}'):
            self.path.write_bytes(data)
            with self.subTest(data=data), self.assertRaises(ValueError):
                self.backend.add(250, now=BASE)
            self.assertEqual(self.path.read_bytes(),data)

    def test_cli_and_atomic_concurrent_writers(self):
        # Same Python command shape used by QML; several app instances can act concurrently.
        import hydration_store
        script = Path(hydration_store.__file__)
        base = [sys.executable,"-B",str(script),"--file",str(self.path)]
        p = subprocess.run(base+["read"],check=True,capture_output=True,text=True)
        self.assertEqual(json.loads(p.stdout),empty_journal())
        children = [subprocess.Popen(base+["add",str(100+i)],stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
                    for i in range(8)]
        snapshots=[]
        for child in children:
            out,err=child.communicate(timeout=10)
            self.assertEqual(child.returncode,0,err)
            snapshots.append(validate_journal(json.loads(out)))
        actual = self.backend.read()
        # Derive the date from returned entries; this is also safe near midnight.
        entries=[entry for rows in actual["days"].values() for entry in rows]
        self.assertEqual(sorted(entry["ml"] for entry in entries),list(range(100,108)))
        self.assertTrue(all(entry["time"] for entry in entries))
        self.assertEqual(self.path.stat().st_mode & 0o777, 0o600)
        p=subprocess.run(base+["undo"],check=True,capture_output=True,text=True)
        self.assertEqual(json.loads(p.stdout),self.backend.read())

    def _fixture(self, amounts):
        self.path.parent.mkdir(exist_ok=True)
        day = BASE.date().isoformat()
        entries = [{"ml": ml, "time": BASE.isoformat()} for ml in amounts]
        self.path.write_text(json.dumps({"version":1,"days":{day:entries}}))
        return day

    def test_daily_ml_limit_and_existing_outlier_preserved(self):
        day = self._fixture([1000] * 9 + [900])
        self.backend.add(100, now=BASE)
        before = self.path.read_bytes()
        with self.assertRaises(JournalLimitError): self.backend.add(1, now=BASE)
        self.assertEqual(self.path.read_bytes(), before)
        self.assertEqual(sum(e["ml"] for e in self.backend.read()["days"][day]), MAX_DAY_ML)
        # Old excessive records remain intact, and correction still works.
        self._fixture([500] * 185 + [250, 0 + 1])
        before = self.path.read_bytes()
        with self.assertRaises(JournalLimitError): self.backend.add(20, now=BASE)
        self.assertEqual(self.path.read_bytes(), before)
        self.backend.undo_today(now=BASE)
        self.assertEqual(len(self.backend.read()["days"][day]), 186)

    def test_entry_count_limit(self):
        day = self._fixture([1] * (MAX_DAY_ENTRIES - 1))
        self.backend.add(1, now=BASE)
        with self.assertRaises(JournalLimitError): self.backend.add(1, now=BASE)
        self.assertEqual(len(self.backend.read()["days"][day]), MAX_DAY_ENTRIES)

    def test_request_id_idempotent(self):
        a = self.backend.add(250, now=BASE, request_id="fixture-1")
        b = self.backend.add(250, now=BASE, request_id="fixture-1")
        self.assertEqual(a,b)
        with self.assertRaises(JournalConflictError): self.backend.add(500, now=BASE, request_id="fixture-1")
        self.assertEqual(len(b["days"][BASE.date().isoformat()]),1)

    def test_remove_exact_identity_and_conflict(self):
        day = BASE.date().isoformat()
        self.backend.add(250, now=BASE, request_id="a")
        snapshot = self.backend.add(250, now=BASE, request_id="b")
        timestamp = snapshot["days"][day][1]["time"]
        with self.assertRaises(JournalConflictError): self.backend.remove_intake(day,1,timestamp,250,"a")
        result = self.backend.remove_intake(day,1,timestamp,250,"b")
        self.assertEqual(result["days"][day][0]["id"],"a")
        with self.assertRaises(JournalConflictError): self.backend.remove_intake(day,1,timestamp,250,"b")

    def test_concurrent_limit_and_duplicate_requests(self):
        import hydration_store
        script = Path(hydration_store.__file__)
        base = [sys.executable,"-B",str(script),"--file",str(self.path),"add","500"]
        day = dt.datetime.now().astimezone().date().isoformat()
        self.path.parent.mkdir()
        self.path.write_text(json.dumps({"version":1,"days":{day:[{"ml":1000,"time":"fixture"}]*9 + [{"ml":500,"time":"fixture"}]}}))
        children=[subprocess.Popen(base+["--request-id="+str(i)],stdout=subprocess.PIPE,stderr=subprocess.PIPE) for i in range(4)]
        for child in children: child.communicate(timeout=10)
        self.assertEqual(sorted(child.returncode for child in children),[0,3,3,3])
        self.assertEqual(sum(e["ml"] for e in self.backend.read()["days"][day]),MAX_DAY_ML)
        self.backend.undo_today()
        children=[subprocess.Popen(base+["--request-id=duplicate"],stdout=subprocess.PIPE,stderr=subprocess.PIPE) for _ in range(4)]
        for child in children: child.communicate(timeout=10)
        self.assertTrue(all(child.returncode == 0 for child in children))
        self.assertEqual(sum(e["ml"] for e in self.backend.read()["days"][day]),MAX_DAY_ML)
    def test_cli_removal_and_stale_identity(self):
        import hydration_store
        self.backend.add(250, now=BASE, request_id="correct")
        day = BASE.date().isoformat()
        entry = self.backend.read()["days"][day][0]
        cmd = [sys.executable, "-B", str(Path(hydration_store.__file__)), "--file", str(self.path),
               "remove", "250", "--day=" + day, "--index=0", "--timestamp=" + entry["time"]]
        original = self.path.read_bytes()
        failed = subprocess.run(cmd + ["--entry-id=other"], capture_output=True, text=True)
        self.assertEqual(failed.returncode, 4)
        self.assertEqual(self.path.read_bytes(), original)
        succeeded = subprocess.run(cmd + ["--entry-id=correct"], check=True, capture_output=True, text=True)
        self.assertEqual(json.loads(succeeded.stdout), self.backend.read())
        self.assertEqual(self.backend.read()["days"][day], [])


if __name__=="__main__":
    unittest.main()
