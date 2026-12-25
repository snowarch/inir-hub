#!/usr/bin/env python3
"""What reaches an author: only what the files or the reference prove. No network, no model."""
import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("review", Path(__file__).with_name("review.py"))
review = importlib.util.module_from_spec(spec)
spec.loader.exec_module(review)


def finding(severity="issue", detail="wrong"):
    return {"severity": severity, "file": "widgets/clock/Clock.qml", "line": 1, "detail": detail}


class Review(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.item = Path(temp.name)

    def missing(self, text, held={"qs.services": {"Lume", "Audio"}, "qs.modules.common.functions": {"ColorUtils"}}):
        (self.item / "Clock.qml").write_text(text)
        return review.missing_imports(self.item, held)

    def test_import_that_holds_the_name(self):
        # #106 and #92: the module that holds it was imported, and the reviewer asked for another
        self.assertEqual(self.missing("import qs.services\nItem { x: Lume.level; y: Audio.rate }"), [])

    def test_import_that_is_missing(self):
        self.assertEqual(self.missing("import qs.services\nItem { color: ColorUtils.applyAlpha(a, 1) }"),
                         ["Clock.qml: ColorUtils needs import qs.modules.common.functions"])

    def test_names_that_need_no_import(self):
        self.assertEqual(self.missing("Item { component Lume: Item {}\n Lume {} // Audio.x\n t: 'ColorUtils.a' }"), [])
        self.assertEqual(self.missing("import qs.modules.other\nItem { x: Lume.level }"), [])

    def test_only_a_proved_finding_stays(self):
        source = "     1\tproperty real level: 1\n     2\tsh -c \"rm \" + name\n"
        result = {"verdict": "needs-changes", "findings": [finding(), finding("blocker"), finding()]}
        answers = [{"number": 1, "holds": False, "proof": "", "why": "Qt has it"},
                   {"number": 2, "holds": True, "proof": '2\tsh -c "rm " + name', "why": "runs a title"},
                   {"number": 3, "holds": True, "proof": "a line nobody wrote", "why": "sure"}]
        kept = review.settle(result, answers, source)
        self.assertEqual((kept["verdict"], [f["severity"] for f in kept["findings"]]), ("needs-changes", ["blocker"]))
        kept = review.settle(result, answers[:1], source)
        self.assertEqual((kept["verdict"], kept["findings"]), ("ready", []))


if __name__ == "__main__":
    unittest.main()
