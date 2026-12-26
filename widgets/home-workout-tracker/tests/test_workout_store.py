from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
import datetime as dt
import fcntl
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest
import uuid

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from workout_store import (EXERCISES, DeleteCountMismatch, RecordingLimit, empty_journal, load, save,
                           update, validate_amount, validate_id, validate_exercise, validate_name)

NOW = dt.datetime(2027, 1, 2, 10, 30, tzinfo=dt.timezone(dt.timedelta(hours=1)))
DAY = NOW.date().isoformat()
YESTERDAY = NOW - dt.timedelta(days=1)


class JournalTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / "absent" / "journal.json"

    def add(self, exercise="pushups", amount=15, request_id=None, now=NOW):
        return update(self.path, "add", exercise, amount, request_id or str(uuid.uuid4()), now=now)

    def test_read_missing_does_not_create_directory(self):
        self.assertEqual(update(self.path, "read"), empty_journal())
        self.assertFalse(self.path.parent.exists())

    def test_undo_missing_does_not_create_directory(self):
        self.assertEqual(update(self.path, "undo", "pushups", now=NOW), empty_journal())
        self.assertFalse(self.path.parent.exists())

    def test_all_exercises_and_units(self):
        for name in EXERCISES:
            self.add(name, 30)
        entries = load(self.path)["days"][DAY]
        self.assertEqual([x["exercise"] for x in entries], list(EXERCISES))
        self.assertTrue(all(x["time"] == "2027-01-02T10:30:00+01:00" for x in entries))
        self.assertEqual(sum(x["amount"] for x in entries), 30 * len(EXERCISES))
        self.assertEqual(self.path.stat().st_mode & 0o777, 0o600)

    def test_retired_bridge_legacy_read_no_new_entry(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        old = {"version":1,"days":{DAY:[{"exercise":"bridge","amount":7,"time":NOW.isoformat(),"id":"legacy-bridge"}]}}
        save(self.path, old)
        before = self.path.read_bytes()
        self.assertEqual(load(self.path), old)
        with self.assertRaises(ValueError): self.add("bridge", 5)
        self.assertEqual(self.path.read_bytes(), before)
        self.add("pushups", 5)
        self.assertEqual(load(self.path)["days"][DAY][0], old["days"][DAY][0])

    def test_validate_amount_and_id(self):
        for bad in (0, -1, 1001, 1.5, True, "1"):
            with self.assertRaises(ValueError): validate_amount("pushups", bad)
        self.assertEqual(validate_amount("plank", 3600), 3600)
        with self.assertRaises(ValueError): validate_amount("plank", 3601)
        for bad in (None, "", "bad space", "../id", "☀", "x"*129):
            with self.assertRaises(ValueError): validate_id(bad)
        with self.assertRaises(ValueError): validate_amount("unknown", 1)

    def test_idempotence_and_conflict_across_midnight(self):
        first = self.add(request_id="same-id")
        self.assertEqual(self.add(request_id="same-id", now=NOW+dt.timedelta(days=1)), first)
        with self.assertRaises(ValueError): self.add(amount=20, request_id="same-id")
        with self.assertRaises(ValueError): self.add("squats", request_id="same-id")
        self.assertEqual(load(self.path), first)

    def test_undo_only_selected_exercise_and_today(self):
        self.add("pushups", 10, now=YESTERDAY)
        self.add("pushups", 20)
        self.add("squats", 30)
        self.add("pushups", 40)
        self.add("crunches", 50)
        out = update(self.path, "undo", "pushups", now=NOW)
        self.assertEqual([(x["exercise"], x["amount"]) for x in out["days"][DAY]],
                         [("pushups", 20), ("squats", 30), ("crunches", 50)])
        self.assertEqual(out["days"][YESTERDAY.date().isoformat()][0]["amount"], 10)
        out = update(self.path, "undo", "pushups", now=NOW)
        self.assertEqual(update(self.path, "undo", "pushups", now=NOW), out)

    def test_caps_repetitions_and_plank_independent(self):
        for _ in range(5): self.add("squats", 1000)
        for _ in range(4): self.add("plank", 3600)
        before = load(self.path)
        for name in ("pushups", "plank"):
            with self.assertRaises(RecordingLimit): self.add(name, 1)
        self.assertEqual(load(self.path), before)
        update(self.path, "undo", "squats", now=NOW)
        self.add("crunches", 1)

    def test_entry_count_limit(self):
        for _ in range(100): self.add("crunches", 1)
        with self.assertRaises(RecordingLimit): self.add("plank", 1)
        self.assertEqual(len(load(self.path)["days"][DAY]), 100)
        self.add("plank", 1, now=NOW+dt.timedelta(days=1))

    def test_corrupt_future_duplicate_key_preserved(self):
        self.path.parent.mkdir()
        examples = [b'{malformed', b'{"version":2,"days":{}}', b'{"version":true,"days":{}}',
                    b'{"version":1,"days":{},"days":{}}']
        for fixture in examples:
            self.path.write_bytes(fixture)
            with self.assertRaises(ValueError): self.add()
            with self.assertRaises(ValueError): update(self.path, "undo", "pushups", now=NOW)
            self.assertEqual(self.path.read_bytes(), fixture)

    def test_malformed_entries_preserved(self):
        self.path.parent.mkdir()
        for patch in ({"id": "bad space"}, {"time": "not a timestamp"}, {"amount": True}, {"exercise": "run"}):
            e = {"id":"a", "time":NOW.isoformat(), "exercise":"pushups", "amount":1} | patch
            fixture = json.dumps({"version":1,"days":{DAY:[e]}})
            self.path.write_text(fixture)
            with self.assertRaises(ValueError): self.add()
            self.assertEqual(self.path.read_text(), fixture)

    def test_unknown_fields_preserved(self):
        self.path.parent.mkdir()
        e = {"id":"a", "time":NOW.isoformat(), "exercise":"pushups", "amount":1, "extra":"keep"}
        self.path.write_text(json.dumps({"version":1,"days":{DAY:[e]}, "extra":{"keep":True}}))
        doc = self.add()
        self.assertEqual(doc["extra"], {"keep":True})
        self.assertEqual(doc["days"][DAY][0]["extra"], "keep")

    def test_concurrent_process_writes_and_retry(self):
        def cli(i):
            identifier = f"parallel-{i % 16}"
            return subprocess.run([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),
                                   "add","pushups","1",f"--request-id={identifier}"],
                                  capture_output=True,text=True,timeout=10)
        with ThreadPoolExecutor(max_workers=8) as pool:
            results = list(pool.map(cli, range(32)))
        self.assertTrue(all(r.returncode == 0 for r in results), [r.stderr for r in results])
        self.assertTrue(all(json.loads(r.stdout)["version"] == 1 for r in results))
        entries = next(iter(load(self.path)["days"].values()))
        self.assertEqual(len(entries), 16)
        self.assertEqual(len({e["id"] for e in entries}), 16)
        self.assertFalse(list(self.path.parent.glob(".workout-*.json")))

    def test_cli_status_and_output(self):
        def cli(*args):
            return subprocess.run([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),*args],
                                  capture_output=True,text=True,timeout=10)
        result=cli("read")
        self.assertEqual(result.returncode,0)
        self.assertEqual(json.loads(result.stdout),empty_journal())
        self.assertFalse(self.path.parent.exists())
        self.assertEqual(cli("add","plank","3601","--request-id=x").returncode,1)
        self.assertEqual(cli("add","pushups","1").returncode,1)
        self.assertEqual(cli("undo","pushups").returncode,0)
        for i in range(5): self.assertEqual(cli("add","squats","1000",f"--request-id=rep{i}").returncode,0)
        self.assertEqual(cli("add","pushups","1","--request-id=cap").returncode,3)


class CustomExerciseTests(unittest.TestCase):
    setUp = JournalTests.setUp
    add = JournalTests.add
    def custom(self, exercise="custom-dips", amount=12, unit="reps", name="Fondos", request_id=None, now=NOW):
        return update(self.path, "add", exercise, amount, request_id or str(uuid.uuid4()),
                      unit=unit, name=name, now=now)

    def test_builtin_v1_shape_and_bytes_still_compatible(self):
        self.path.parent.mkdir()
        entry = {"exercise":"pushups", "amount":3, "time":NOW.isoformat(), "id":"old-id"}
        raw = json.dumps({"version":1,"days":{DAY:[entry]}}, ensure_ascii=False, indent=2)
        self.path.write_text(raw)
        self.assertEqual(update(self.path,"read")["days"][DAY], [entry])
        self.assertEqual(self.path.read_text(), raw)
        self.assertEqual(self.add(amount=4,request_id="new-id")["days"][DAY][0],entry)
        doc=load(self.path)
        self.assertNotIn("customExercises",doc)
        self.assertEqual(set(doc["days"][DAY][1]),{"exercise","amount","time","id"})

    def test_custom_label_canonical_and_registry(self):
        data = self.custom(name="  Elevacio\u0301n lateral 🏋  ", request_id="first")
        expected = {"name":"Elevación lateral 🏋", "unit":"reps"}
        self.assertEqual(data["customExercises"],{"custom-dips":expected})
        e=data["days"][DAY][0]
        self.assertEqual({k:e[k] for k in ("name","unit")},expected)
        self.assertEqual(e["amount"],12)
        self.assertEqual(self.custom(name="Elevación lateral 🏋", request_id="first"),data)
        self.assertEqual(load(self.path),data)

    def test_custom_id_and_label_validation(self):
        for valid in ("custom-a", "custom-Ab-12", "custom-"+"a"*57):
            self.assertEqual(validate_exercise(valid),valid)
        for bad in ("custom-", "custom--bad", "custom-a_b", "custom-ñ", "custom-/a", "custom-"+"a"*58, "unknown"):
            with self.assertRaises(ValueError): validate_exercise(bad)
        for bad in (None, "", "  ", "x"*41, "a\n", "a\u202e", "a\u2028b", "<img>", "x\0", "x\ud800"):
            with self.assertRaises(ValueError): validate_name(bad)
        self.assertEqual(validate_name("a"*40),"a"*40)
        for unit in (None,"minutes","REPS",True):
            with self.assertRaises(ValueError): self.custom(unit=unit)
        self.assertFalse(self.path.parent.exists())

    def test_metadata_immutable_across_days_and_after_undo(self):
        first=self.custom(request_id="first")
        for patch in ({"unit":"seconds"}, {"name":"Otro"}):
            with self.assertRaises(ValueError): self.custom(now=NOW+dt.timedelta(days=1),**patch)
        with self.assertRaises(ValueError): self.custom(request_id="first",name="Otro")
        self.assertEqual(load(self.path),first)
        undone=update(self.path,"undo","custom-dips",now=NOW)
        self.assertEqual(undone["days"][DAY],[])
        self.assertEqual(undone["customExercises"],first["customExercises"])
        with self.assertRaises(ValueError): self.custom(unit="seconds")
        with self.assertRaises(ValueError): self.custom(name="Otro")
        self.assertEqual(self.custom()["days"][DAY][0]["name"],"Fondos")

    def test_record_only_custom_v1_promotion_before_undo(self):
        self.path.parent.mkdir()
        entry = {"exercise":"custom-dips","amount":4,"time":NOW.isoformat(),"id":"first","name":"Fondos","unit":"reps"}
        fixture={"version":1,"days":{DAY:[entry]}}
        self.path.write_text(json.dumps(fixture))
        self.assertEqual(load(self.path),fixture)
        self.assertEqual(update(self.path,"undo","custom-dips",now=NOW)["customExercises"],
                         {"custom-dips":{"name":"Fondos","unit":"reps"}})

    def test_undo_custom_preserves_other_and_old_days(self):
        self.custom(amount=20,now=YESTERDAY)
        self.custom(amount=10)
        self.add("squats",30)
        self.custom(amount=5)
        self.custom("custom-wall",30,"seconds","Pared")
        doc=update(self.path,"undo","custom-dips",now=NOW)
        self.assertEqual([(e["exercise"],e["amount"]) for e in doc["days"][DAY]],
                         [("custom-dips",10),("squats",30),("custom-wall",30)])
        self.assertEqual(doc["days"][YESTERDAY.date().isoformat()][0]["amount"],20)
        self.assertEqual(len(doc["customExercises"]),2)

    def test_mixed_unit_caps_and_amount_limits(self):
        with self.assertRaises(ValueError): self.custom(amount=1001)
        with self.assertRaises(ValueError): self.custom("custom-wall",3601,"seconds","Pared")
        for _ in range(4): self.add("squats",1000)
        self.custom(amount=1000)
        with self.assertRaises(RecordingLimit): self.custom(amount=1)
        for _ in range(3): self.add("plank",3600)
        self.custom("custom-wall",3600,"seconds","Pared")
        with self.assertRaises(RecordingLimit): self.add("plank",1)
        with self.assertRaises(RecordingLimit): self.custom("custom-wall",1,"seconds","Pared")
        update(self.path,"undo","custom-wall",now=NOW)
        self.custom("custom-wall",1,"seconds","Pared")

    def test_invalid_custom_snapshot_preserved(self):
        self.path.parent.mkdir()
        base={"exercise":"custom-dips","amount":4,"time":NOW.isoformat(),"id":"first","name":"Fondos","unit":"reps"}
        examples=[
            {"version":1,"days":{DAY:[base | {"unit":"minutes"}]}},
            {"version":1,"days":{DAY:[base | {"name":"<x>"}]}},
            {"version":1,"days":{DAY:[base | {"amount":1001}]}},
            {"version":1,"days":{DAY:[base,base | {"id":"second","name":"Otro"}]}},
            {"version":1,"days":{DAY:[base]},"customExercises":{"custom-dips":{"name":"Fondos","unit":"seconds"}}},
            {"version":1,"days":{},"customExercises":{"pushups":{"name":"Bad","unit":"reps"}}},
        ]
        for fixture in examples:
            raw=json.dumps(fixture)
            self.path.write_text(raw)
            with self.assertRaises(ValueError): self.custom()
            self.assertEqual(self.path.read_text(),raw)

    def test_custom_cli_concurrency_and_malicious_arguments(self):
        def cli(*args):
            return subprocess.run([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),*args],
                                   capture_output=True,text=True,timeout=10)
        for args in (("add","custom-dips","1","--request-id=x"),
                     ("add","pushups","1","--request-id=x","--name=bad","--unit=reps"),
                     ("add","custom-/bad","1","--request-id=x","--name=ok","--unit=reps"),
                     ("add","custom-dips","1","--request-id=x","--name=<img>","--unit=reps"),
                     ("undo","custom-dips","--unit=reps")):
            self.assertNotEqual(cli(*args).returncode,0)
        self.assertFalse(self.path.parent.exists())
        def operation(i):
            return cli("add","custom-dips","1",f"--request-id=custom-parallel-{i%12}","--unit=reps","--name=Fondos")
        with ThreadPoolExecutor(max_workers=8) as pool:
            results=list(pool.map(operation,range(24)))
        self.assertTrue(all(r.returncode==0 for r in results),[r.stderr for r in results])
        doc=load(self.path)
        self.assertEqual(len(next(iter(doc["days"].values()))),12)
        self.assertEqual(doc["customExercises"],{"custom-dips":{"name":"Fondos","unit":"reps"}})
        before=self.path.read_bytes()
        self.assertEqual(cli("add","custom-dips","1","--request-id=conflict","--unit=seconds","--name=Fondos").returncode,1)
        self.assertEqual(self.path.read_bytes(),before)


class DeleteExerciseTests(unittest.TestCase):
    setUp = JournalTests.setUp
    add = JournalTests.add
    custom = CustomExerciseTests.custom

    def delete(self, exercise="custom-dips", expected=0, confirm=True):
        return update(self.path,"delete-exercise",exercise,expected_count=expected,confirm_delete=confirm)

    def cli(self,*args):
        return subprocess.run([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),*args],
                              capture_output=True,text=True,timeout=10)

    def test_missing_empty_delete_no_creation_or_broad_removal(self):
        self.assertEqual(self.delete(),empty_journal())
        self.assertFalse(self.path.parent.exists())
        with self.assertRaises(DeleteCountMismatch): self.delete(expected=1)
        self.assertFalse(self.path.parent.exists())
        for builtin in EXERCISES + ("bridge",):
            with self.assertRaises(ValueError): self.delete(builtin)
        self.assertFalse(self.path.parent.exists())

    def test_registry_only_delete_preserves_other_metadata(self):
        self.custom(request_id="dips")
        update(self.path,"undo","custom-dips",now=NOW)
        self.custom("custom-wall",30,"seconds","Pared")
        before=load(self.path)
        self.assertIn("custom-dips",before["customExercises"])
        result=self.delete()
        self.assertNotIn("custom-dips",result["customExercises"])
        self.assertEqual(result["days"],before["days"])
        self.assertEqual(result["customExercises"],{"custom-wall":{"name":"Pared","unit":"seconds"}})
        self.assertEqual(load(self.path),result)

    def test_existing_catalogue_only_no_mutation(self):
        self.add()
        before=self.path.read_bytes()
        inode=self.path.stat().st_ino
        self.assertEqual(self.delete(),load(self.path))
        self.assertEqual(self.path.read_bytes(),before)
        self.assertEqual(self.path.stat().st_ino,inode)

    def test_exact_historical_delete_preserves_unrelated_fields_and_days(self):
        self.custom(amount=15,now=YESTERDAY)
        self.custom(amount=18)
        self.add("squats",30)
        self.custom("custom-wall",30,"seconds","Pared")
        source=load(self.path)
        source["extra"]={"untouched":True}
        source["customExercises"]["custom-wall"]["extra"]="keep"
        source["days"][DAY][1]["extra"]="keep"
        save(self.path,source)
        result=self.delete(expected=2)
        self.assertEqual(result["days"][YESTERDAY.date().isoformat()],[])
        self.assertEqual(result["days"][DAY],source["days"][DAY][1:])
        self.assertEqual(result["extra"],source["extra"])
        self.assertEqual(result["customExercises"],{"custom-wall":source["customExercises"]["custom-wall"]})
        self.assertEqual(load(self.path),result)

    def test_record_only_legacy_delete_does_not_create_registry(self):
        self.path.parent.mkdir()
        entry={"exercise":"custom-dips","amount":4,"time":NOW.isoformat(),"id":"first","name":"Fondos","unit":"reps"}
        self.path.write_text(json.dumps({"version":1,"days":{DAY:[entry]}}))
        self.assertEqual(self.delete(expected=1),{"version":1,"days":{DAY:[]}})

    def test_count_mismatch_and_explicit_confirmation(self):
        self.custom(now=YESTERDAY)
        self.custom()
        raw=self.path.read_bytes()
        for expected in (0,1,3):
            with self.assertRaises(DeleteCountMismatch): self.delete(expected=expected)
        for expected,confirm in ((None,True),(-1,True),(True,True),(2,False)):
            with self.assertRaises(ValueError): self.delete(expected=expected,confirm=confirm)
        self.assertEqual(self.path.read_bytes(),raw)
        for args in (("delete-exercise","custom-dips","--expected-count=2"),
                     ("delete-exercise","custom-dips","--confirm-delete"),
                     ("delete-exercise","pushups","--expected-count=0","--confirm-delete"),
                     ("delete-exercise","custom-dips","--expected-count=2","--confirm-delete","--name=bad"),
                     ("read","--confirm-delete")):
            self.assertNotEqual(self.cli(*args).returncode,0)
        self.assertEqual(self.cli("delete-exercise","custom-dips","--expected-count=1","--confirm-delete").returncode,4)
        self.assertEqual(self.path.read_bytes(),raw)
        good=self.cli("delete-exercise","custom-dips","--expected-count=2","--confirm-delete")
        self.assertEqual(good.returncode,0,good.stderr)
        self.assertEqual(json.loads(good.stdout),load(self.path))

    def test_concurrent_writer_stale_delete_rejected_under_lock(self):
        self.custom(request_id="first")
        lock_path=str(self.path)+".lock"
        with open(lock_path,"a") as guard:
            fcntl.flock(guard,fcntl.LOCK_EX)
            process=subprocess.Popen([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),
                                      "delete-exercise","custom-dips","--expected-count=1","--confirm-delete"],
                                     stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
            try:
                # Simulate another writer publishing while delete waits on the
                # same lock; the deletion must count the new snapshot afterward.
                time.sleep(0.1)
                self.assertIsNone(process.poll())
                doc=load(self.path)
                doc["days"][DAY].append(doc["days"][DAY][0] | {"id":"concurrent","amount":7})
                save(self.path,doc)
            finally:
                fcntl.flock(guard,fcntl.LOCK_UN)
        stdout,stderr=process.communicate(timeout=10)
        self.assertEqual(process.returncode,4,(stdout,stderr))
        self.assertEqual(len(load(self.path)["days"][DAY]),2)

    def test_missing_snapshot_waits_existing_writer_lock(self):
        self.path.parent.mkdir()
        with open(str(self.path)+".lock","a") as guard:
            fcntl.flock(guard,fcntl.LOCK_EX)
            process=subprocess.Popen([sys.executable,"-B",str(ROOT/"workout_store.py"),"--file",str(self.path),
                                      "delete-exercise","custom-dips","--expected-count=0","--confirm-delete"],
                                     stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
            try:
                time.sleep(0.1)
                self.assertIsNone(process.poll())
                entry={"exercise":"custom-dips","amount":4,"time":NOW.isoformat(),"id":"first","name":"Fondos","unit":"reps"}
                save(self.path,{"version":1,"days":{DAY:[entry]}})
            finally:
                fcntl.flock(guard,fcntl.LOCK_UN)
        stdout,stderr=process.communicate(timeout=10)
        self.assertEqual(process.returncode,4,(stdout,stderr))
        self.assertEqual(len(load(self.path)["days"][DAY]),1)

    def test_corrupt_and_future_journal_preserved(self):
        self.path.parent.mkdir()
        for raw in (b'{broken', b'{"version":2,"days":{}}', b'{"version":1,"days":{},"customExercises":{"custom-dips":{"unit":"no","name":"x"}}}'):
            self.path.write_bytes(raw)
            self.assertNotEqual(self.cli("delete-exercise","custom-dips","--expected-count=0","--confirm-delete").returncode,0)
            self.assertEqual(self.path.read_bytes(),raw)


if __name__ == "__main__":
    unittest.main()
