#!/usr/bin/env python3
import importlib.util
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
            self.assertIn("@alice, @bob", result)
            self.assertIn("1.0.0", result)
            self.assertNotIn("@mallory", result)
            self.assertIsNotNone(routing.route(issue("widgets/clock", "report", "Functional problem"), root))
            self.assertIsNone(routing.route(issue("clock", "report", "Moderation or other concern"), root))
            self.assertIsNone(routing.route(issue("clock", "report"), root))
            self.assertIsNone(routing.route(issue("clock @mallory"), root))
            self.assertIsNone(routing.route(issue("../clock"), root))
            self.assertIsNone(routing.route(issue("unknown"), root))
            self.assertIsNone(routing.route(issue("iris"), root))
            (root / "components/clock").mkdir(parents=True)
            (root / "components/clock/hub.json").write_text('{"authors":["other"]}')
            self.assertIsNone(routing.route(issue("clock"), root))
            self.assertIn("@other", routing.route(issue("components/clock"), root))


if __name__ == "__main__":
    unittest.main()
