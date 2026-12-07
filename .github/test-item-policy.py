#!/usr/bin/env python3
import importlib.util
import base64
import hashlib
import json
import tempfile
import unittest
from pathlib import Path


def load(name):
    spec = importlib.util.spec_from_file_location(name, Path(__file__).with_name(name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


ownership = load("item-ownership")
routing = load("route-item-issue")
admission = load("admission")


class AdmissionTest(unittest.TestCase):
    def test_review_reads_regular_immutable_blobs_only(self):
        payload = b"import QtQuick\nItem {}\n"
        sha = hashlib.sha1(f"blob {len(payload)}\0".encode() + payload).hexdigest()
        entry = {"path": "widgets/clock/Clock.qml", "type": "blob", "mode": "100644",
                 "size": len(payload), "sha": sha}
        tree = {"truncated": False, "tree": [entry, dict(entry, path="other/Secret.qml")]}
        blob = {"encoding": "base64", "sha": sha, "content": base64.b64encode(payload).decode()}
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            calls = []

            def api(endpoint):
                calls.append(endpoint)
                return tree if "/trees/" in endpoint else blob

            admission.review_files("alice/hub", "a" * 40, "widgets/clock", root / "ok", api)
            self.assertEqual((root / "ok/widgets/clock/Clock.qml").read_bytes(), payload)
            self.assertEqual(len(calls), 2)
            self.assertFalse((root / "ok/other").exists())
            for n, bad in enumerate([dict(entry, mode="120000"), dict(entry, type="commit"),
                                     dict(entry, path="widgets/clock/../outside"), dict(entry, size=4 * 1024 * 1024)]):
                tree["tree"] = [bad]
                with self.assertRaises(ValueError):
                    admission.review_files("alice/hub", "a" * 40, "widgets/clock", root / f"bad-{n}", api)
            tree["tree"] = [entry]
            blob["content"] = base64.b64encode(b"malicious replacement").decode()
            with self.assertRaisesRegex(ValueError, "differs"):
                admission.review_files("alice/hub", "a" * 40, "widgets/clock", root / "modified", api)

    def test_one_complete_lane(self):
        files = [{"filename": "widgets/clock/Clock.qml", "status": "modified"},
                 {"filename": "docs/clock/CLOCK.md", "status": "added"}]
        self.assertEqual(admission.lane(files, 2), "widgets/clock")
        for bad, count in [
            (files, 3),
            (files, 3001),
            ([files[0], files[0]], 2),
            (files + [{"filename": ".github/workflows/check.yml"}], 3),
            (files + [{"filename": "docs/other/README.md"}], 3),
            (files + [{"filename": "widgets/clock/../outside.qml"}], 3),
            ([{"filename": "widgets/clock/Clock.qml", "status": "renamed",
               "previous_filename": ".github/workflows/check.yml"}], 1),
            ([{"filename": "widgets/clock/Clock.qml", "status": "renamed",
               "previous_filename": "components/other/Clock.qml"}], 1),
        ]:
            with self.subTest(bad=bad, count=count), self.assertRaises(ValueError):
                admission.lane(bad, count)

    def test_check_is_bound_to_current_pr_and_base(self):
        head, base = "a" * 40, "b" * 40
        pr = {"state": "open", "number": 42, "base": {"ref": "prerelease", "sha": base},
              "head": {"sha": head, "repo": {"full_name": "alice/hub"}}}
        run = {"event": "pull_request", "path": ".github/workflows/check.yml",
               "conclusion": "success", "head_sha": head, "head_repository": {"full_name": "alice/hub"}}
        step = {"name": f"Verified PR 42 prerelease {base} {head}", "conclusion": "success"}
        job = {"name": "check", "head_sha": head, "conclusion": "success", "steps": [step]}
        self.assertTrue(admission.verified(run, [job], pr, base))
        self.assertFalse(admission.verified(run, [job], pr, "c" * 40))
        self.assertFalse(admission.verified(run, [job], dict(pr, number=43), base))
        self.assertFalse(admission.verified(dict(run, conclusion="failure"), [job], pr, base))
        self.assertFalse(admission.verified(dict(run, path=".github/workflows/other.yml"), [job], pr, base))
        self.assertFalse(admission.verified(dict(run, head_repository={"full_name": "mallory/hub"}), [job], pr, base))
        self.assertFalse(admission.verified(run, [dict(job, steps=[dict(step, conclusion="skipped")])], pr, base))
        self.assertFalse(admission.verified(run, [dict(job, steps=[])], pr, base))
        self.assertFalse(admission.verified(run, [job], dict(pr, base={"ref": "main", "sha": base}), base))

        # A successful Check stays useful when the base advances in a
        # different, independent community item.
        current = "c" * 40
        moved = dict(pr, base={"ref": "prerelease", "sha": current})
        other = {"status": "ahead", "files": [{"filename": "widgets/other/Face.qml", "status": "modified"}]}
        def compare(a, b):
            self.assertEqual((a, b), (base, current))
            return other
        self.assertTrue(admission.verified(run, [job], moved, current, "widgets/clock", (), compare))
        self.assertFalse(admission.verified(run, [job], moved, current, "widgets/clock", ["other"], compare))
        for name in ("widgets/clock/Face.qml", "components/clock/plugin.json", "families/iris/Panel.qml", ".github/workflows/check.yml"):
            other["files"][0]["filename"] = name
            self.assertFalse(admission.verified(run, [job], moved, current, "widgets/clock", (), compare))

    def test_nihil_reset_requires_exact_staging(self):
        def doc(item): return {"schema": 1, "items": [item]}
        old = dict(id="nihil", kind="family", version="4.9.6", sha256="a"*64)
        new = dict(old, version="1.4.0", versionEpoch=1, minInir="3.2.1", sha256="b"*64)
        admission.check_staging(doc(old), doc(new), doc(new))
        with self.assertRaisesRegex(ValueError, "version reset"):
            admission.check_staging(doc(old), doc(old), doc(new))
        with self.assertRaisesRegex(ValueError, "version reset"):
            admission.check_staging(doc(old), doc(new), doc(dict(new, sha256="c"*64)))

    def test_stable_admission(self):
        def item(**kwargs):
            return dict(dict(id="clock", kind="widget", version="1.0.0", sha256="a" * 64,
                             permissions=[], hosts=[], requires=[], authors=["alice"], minInir="3.1.0"), **kwargs)

        def catalogue(*items):
            return {"schema": 1, "items": list(items)}

        old = item()
        candidate = item(version="1.0.1", sha256="b" * 64, permissions=["network"], hosts=["example.com"])
        check = admission.check_staging
        check(catalogue(old), catalogue(candidate), catalogue(candidate))
        check(catalogue(), catalogue(candidate), catalogue(candidate))
        check(catalogue(old), catalogue(), catalogue(item(version="1.0.1", sha256="c" * 64)))
        check(catalogue(), catalogue(), catalogue(item(kind="theme"), item(id="ii", kind="family")))
        for staged in [catalogue(), catalogue(dict(candidate, sha256="c" * 64)),
                       catalogue(dict(candidate, version="1.0.2")), catalogue(dict(candidate, hosts=["other.com"])),
                       catalogue(dict(candidate, authors=["bob"])), catalogue(dict(candidate, minInir="3.2.0"))]:
            with self.subTest(staged=staged), self.assertRaisesRegex(ValueError, "exact prerelease"):
                check(catalogue(old), staged, catalogue(candidate))
        with self.assertRaisesRegex(ValueError, "new executable"):
            check(catalogue(), catalogue(), catalogue(old))
        with self.assertRaisesRegex(ValueError, "requires"):
            check(catalogue(old), catalogue(), catalogue(item(version="1.0.1", requires=["other"])))
        web = item(kind="webapp", url="https://example.com")
        with self.assertRaisesRegex(ValueError, "address"):
            check(catalogue(web), catalogue(), catalogue(dict(web, url="https://other.com", version="1.0.1")))


class OwnershipTest(unittest.TestCase):
    def test_new_item(self):
        self.assertEqual(ownership.decision("Alice", None, {"authors": ["alice"]}), "allowed")
        self.assertNotEqual(ownership.decision("alice", None, {"authors": ["bob"]}), "allowed")
        self.assertNotEqual(ownership.decision("alice", None, {"authors": ["alice", "bob"]}), "allowed")

    def test_existing_item(self):
        old = {"authors": ["alice", "bob"]}
        self.assertEqual(ownership.decision("Bob", old, old), "allowed")
        self.assertNotEqual(ownership.decision("alice", old, {"authors": ["alice"]}), "allowed")
        self.assertNotEqual(ownership.decision("mallory", old, old), "allowed")
        with self.assertRaises(ValueError):
            ownership.decision("alice", old, {"authors": ["alice\n@everyone"]})


class RoutingTest(unittest.TestCase):
    def test_only_functional_known_items_route(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            for kind, name in [("widgets", "clock"), ("families", "iris")]:
                folder = root / kind / name
                folder.mkdir(parents=True)
                (folder / "hub.json").write_text(json.dumps({"authors": ["Alice", "bob", "alice"]}))

            def issue(item, label="bug", report_type=""):
                return {"labels": [{"name": label}], "body": f"### Item\n\n{item}\n\n### Report type\n\n{report_type}\n\n### What happens\n\n@mallory"}

            result = routing.route(issue("clock 1.0.0"), root)
            self.assertEqual(result["label"], "widgets/clock")
            self.assertIn("@alice, @bob", result["message"])
            self.assertIn("1.0.0", result["message"])
            self.assertNotIn("@mallory", result["message"])
            self.assertEqual(routing.route(issue("widgets/clock", "idea"), root)["label"], "widgets/clock")
            self.assertIsNone(routing.route(issue("", "idea"), root))
            self.assertIsNotNone(routing.route(issue("widgets/clock", "report", "Functional problem"), root))
            self.assertIsNone(routing.route(issue("clock", "report", "Moderation or other concern"), root))
            self.assertIsNone(routing.route(issue("clock", "report"), root))
            self.assertIsNone(routing.route(issue("clock @mallory"), root))
            self.assertIsNone(routing.route(issue("../clock"), root))
            self.assertIsNone(routing.route(issue("unknown"), root))
            self.assertNotIn("@alice", routing.route(issue("iris"), root)["message"])
            (root / "components/clock").mkdir(parents=True)
            (root / "components/clock/hub.json").write_text('{"authors":["other"]}')
            self.assertIsNone(routing.route(issue("clock"), root))
            self.assertIn("@other", routing.route(issue("components/clock"), root)["message"])
            self.assertEqual(routing.route(issue("components/clock"), root)["label"], "components/clock")
            long_id = "a" * 48
            (root / "components" / long_id).mkdir()
            (root / "components" / long_id / "hub.json").write_text('{"authors":["other"]}')
            self.assertEqual(routing.route(issue("components/" + long_id), root)["label"], "c/" + long_id)


if __name__ == "__main__":
    unittest.main()
