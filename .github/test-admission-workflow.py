#!/usr/bin/env python3
"""Exercise the actual privileged workflow's decisions with a fake GitHub API."""
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = (ROOT / ".github/workflows/merge.yml").read_text()
HEAD, BASE = "a" * 40, "b" * 40


def script(step):
    block = WORKFLOW.split(f"        id: {step}\n", 1)[1]
    body = block.split("        run: |\n", 1)[1]
    lines = []
    for line in body.splitlines():
        if line.strip() and not line.startswith("          "):
            break
        lines.append(line[10:])
    return "\n".join(lines) + "\n"


MOCK = '''#!/usr/bin/env python3
import json, os, subprocess, sys
from pathlib import Path
a = sys.argv[1:]
f = json.loads(Path(os.environ["FIXTURE"]).read_text())
with open(os.environ["CALLS"], "a") as log:
    log.write(json.dumps(a) + "\\n")
if a[0] == "pr":
    sys.exit(0)
p = next(x for x in a if x.startswith("repos/"))
q = p.split("?", 1)[0]
if q.endswith("/comments"):
    data = []
elif q.endswith("/pulls"):
    data = [f["pr"]]
elif q.endswith("/pulls/42"):
    data = f["pr"]
elif q.endswith("/pulls/42/files"):
    data = f["files"]
elif "/git/ref/heads/" in q:
    data = {"object": {"sha": f["current"]}}
elif q.endswith("/actions/runs/7"):
    data = f["run"]
elif q.endswith("/actions/runs/7/attempts/1/jobs"):
    data = {"jobs": f["jobs"]}
elif "/contents/widgets/clock/hub.json" in q:
    data = f["old"] if p.endswith(f["current"]) else f["new"]
    if data is None:
        sys.exit(1)
elif "/git/trees/" in q:
    data = {"truncated": False, "tree": []}
elif "/rules/branches/" in q:
    data = f["rules"]
elif "/compare/" in q:
    data = f.get("compare", {"status": "diverged"})
else:
    raise SystemExit("unexpected mock endpoint: " + p)
if "--jq" in a:
    subprocess.run(["jq", "-r", a[a.index("--jq") + 1]], input=json.dumps(data), text=True, check=True)
else:
    print(json.dumps(data))
'''


class Workflow(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.dir = Path(temp.name)
        gh = self.dir / "gh"
        gh.write_text(MOCK)
        gh.chmod(0o755)
        self.fixture = {
            "pr": {"number": 42, "state": "open", "changed_files": 1,
                   "user": {"login": "alice"}, "base": {"ref": "main", "sha": BASE},
                   "head": {"sha": HEAD, "repo": {"full_name": "alice/hub"}}},
            "files": [{"filename": "widgets/clock/Clock.qml", "status": "modified"}],
            "current": BASE,
            "run": {"path": ".github/workflows/check.yml", "event": "pull_request",
                    "conclusion": "success", "run_attempt": 1, "head_sha": HEAD,
                    "head_repository": {"full_name": "alice/hub"}},
            "jobs": [{"name": "check", "head_sha": HEAD, "conclusion": "success",
                      "steps": [{"name": f"Verified PR 42 main {BASE} {HEAD}", "conclusion": "success"}]}],
            "old": {"authors": ["alice"], "permissions": []},
            "new": {"authors": ["alice"], "permissions": []},
            "rules": [{"type": "required_status_checks",
                       "parameters": {"strict_required_status_checks_policy": True,
                                      "required_status_checks": [{"context": "check", "integration_id": 15368}]}}],
        }

    def run_step(self, step, **env):
        fixture = self.dir / "fixture.json"
        fixture.write_text(json.dumps(self.fixture))
        output = self.dir / "output"
        output.write_text("")
        calls = self.dir / "calls"
        calls.write_text("")
        variables = dict(os.environ, PATH=str(self.dir) + ":" + os.environ["PATH"],
                         FIXTURE=str(fixture), CALLS=str(calls), RUNNER_TEMP=str(self.dir),
                         GITHUB_OUTPUT=str(output), REPO="snowarch/inir-hub", EVENT="workflow_run",
                         HEAD_REPO="alice/hub", OWNER="alice", BRANCH="clock", SHA=HEAD,
                         RUN_ID="7", RUN_ATTEMPT="1", BASE="main", BASE_SHA=BASE,
                         PR="42", ITEM="widgets/clock", REQUIRES="[]", NEXT="merge", STATE="", RESULT="", WHY="")
        variables.update(env)
        result = subprocess.run(["bash", "-e", "-o", "pipefail", "-c", script(step)],
                                cwd=ROOT, env=variables, text=True, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        return output.read_text(), calls.read_text()

    def test_exact_eligible_merge_and_no_stale_base(self):
        out, _ = self.run_step("decide")
        self.assertIn("next=merge", out)
        out, calls = self.run_step("land")
        self.assertIn("merged=true", out)
        self.assertIn('"merge"', calls)
        self.fixture["current"] = "c" * 40
        self.fixture["pr"]["base"]["sha"] = "c" * 40
        out, calls = self.run_step("land")
        self.assertNotIn("merged=true", out)
        self.assertNotIn('"merge"', calls)
        self.fixture["compare"] = {"status": "ahead", "files": [{"filename": "widgets/other/Face.qml"}]}
        out, _ = self.run_step("land")
        self.assertIn("merged=true", out)
        out, _ = self.run_step("land", REQUIRES='["other"]')
        self.assertNotIn("merged=true", out)

    def test_new_code_needs_prerelease_and_human_acceptance(self):
        self.fixture["old"] = None
        out, calls = self.run_step("decide")
        self.assertNotIn("next=", out)
        self.assertIn("retarget the PR to prerelease", calls)
        self.fixture["pr"]["base"]["ref"] = "prerelease"
        self.fixture["jobs"][0]["steps"][0]["name"] = f"Verified PR 42 prerelease {BASE} {HEAD}"
        out, _ = self.run_step("decide")
        self.assertIn("next=review", out)
        out, calls = self.run_step("land", NEXT="review", BASE="prerelease", STATE="done",
                                   RESULT=json.dumps({"verdict": "ready", "summary": "OK", "footprint": "Draws only"}))
        self.assertNotIn("merged=true", out)
        self.assertIn("explicitly accept this into prerelease", calls)

    def test_stale_check_rename_and_existing_branch_policy(self):
        self.fixture["jobs"][0]["steps"] = []
        out, calls = self.run_step("decide")
        self.assertNotIn("next=", out)
        self.assertIn("Check is missing or the base changed", calls)
        self.fixture["files"] = [{"filename": "widgets/clock/Clock.qml", "status": "renamed",
                                  "previous_filename": ".github/workflows/check.yml"}]
        out, calls = self.run_step("decide")
        self.assertNotIn("next=", out)
        self.assertIn("outside one community item", calls)
        self.fixture["rules"] = []
        out, calls = self.run_step("land")
        self.assertIn("merged=true", out)
        self.assertNotIn("/rules/branches/", calls)


if __name__ == "__main__":
    unittest.main()
