#!/usr/bin/env python3
"""Trusted, data-only checks for the Merge workflow. No PR code is run here."""
import json
import base64
import hashlib
import re
import subprocess
import sys
from pathlib import Path

SHA = re.compile(r"[0-9a-f]{40}")
ITEM = re.compile(r"(components|widgets|designs|themes|iris-themes|webapps)/([a-z0-9-]{3,48})")
EXECUTABLE = {"component", "widget", "design", "webapp"}
REACH = ("permissions", "hosts", "requires")


def values(item, key):
    result = item.get(key)
    if result is None:
        result = []
    if not isinstance(result, list) or any(not isinstance(value, str) for value in result):
        raise ValueError(f"invalid {key} declaration")
    return set(result)


def stage_reason(previous, candidate):
    if candidate.get("versionEpoch", 0) != (previous or {}).get("versionEpoch", 0):
        if candidate["id"] != "nihil" or candidate["kind"] != "family" or candidate.get("versionEpoch") != 1:
            raise ValueError("unsupported version epoch transition")
        return "NiHiL version reset"
    if candidate["kind"] not in EXECUTABLE:
        return ""
    if previous is None:
        return "new executable item"
    if previous["kind"] != candidate["kind"]:
        raise ValueError("item changed kind")
    grown = [key for key in REACH if values(candidate, key) - values(previous, key)]
    if candidate.get("url", "") != previous.get("url", ""):
        grown.append("address")
    return "expanded reach: " + ", ".join(grown) if grown else ""


def index(document):
    if document.get("schema") != 1 or not isinstance(document.get("items"), list):
        raise ValueError("invalid catalogue")
    result = {}
    for item in document["items"]:
        key = item["id"]
        valid_id = key == "ii" and item["kind"] == "family" or re.fullmatch(r"[a-z0-9-]{3,48}", key)
        if (key in result or not valid_id or not re.fullmatch(r"\d+\.\d+\.\d+", item["version"])
                or not re.fullmatch(r"[0-9a-f]{64}", item["sha256"])):
            raise ValueError(f"invalid catalogue identity: {key}")
        result[key] = item
    return result


def staged_identity(item):
    return (
        item["id"], item["kind"], item["version"], item["sha256"], item.get("versionEpoch", 0),
        item.get("provides", ""), item.get("url", ""), item.get("minInir", ""),
        *(frozenset(values(item, key)) for key in REACH),
        frozenset(values(item, "authors")),
    )


def check_staging(old_main, old_pre, candidate):
    stable, prerelease, proposed = map(index, (old_main, old_pre, candidate))
    for key, item in proposed.items():
        reason = stage_reason(stable.get(key), item)
        if not reason:
            continue
        staged = prerelease.get(key)
        if staged is None or staged_identity(staged) != staged_identity(item):
            raise ValueError(f"{key} {item['version']}: {reason}; publish and test this exact prerelease package before stable")


def review_files(repo, sha, item, destination, api):
    """Fetch immutable blobs as data, not a checkout in a privileged job."""
    if not SHA.fullmatch(sha) or not ITEM.fullmatch(item) or not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        raise ValueError("invalid review identity")
    tree = api(f"repos/{repo}/git/trees/{sha}?recursive=1")
    if tree.get("truncated") is not False:
        raise ValueError("review tree incomplete")
    prefixes = (item + "/", "docs/" + item.split("/")[1] + "/")
    selected = []
    for entry in tree["tree"]:
        path = entry["path"]
        if not path.startswith(prefixes) or entry["type"] == "tree":
            continue
        if (entry["type"] != "blob" or entry["mode"] not in ("100644", "100755")
                or any(part in ("", ".", "..") for part in path.split("/"))
                or any(c in path for c in ("\n", "\r", "\x00", "\\"))
                or not SHA.fullmatch(entry["sha"])):
            raise ValueError("review refuses non-regular or unsafe files")
        if not isinstance(entry["size"], int) or not 0 <= entry["size"] <= 3 * 1024 * 1024:
            raise ValueError("review file too large")
        selected.append(entry)
    if not selected or len(selected) > 200 or sum(e["size"] for e in selected) > 12 * 1024 * 1024:
        raise ValueError("review tree empty or too large")
    destination.mkdir(parents=True, exist_ok=False)
    for entry in selected:
        blob = api(f"repos/{repo}/git/blobs/{entry['sha']}")
        if blob.get("encoding") != "base64" or blob.get("sha") != entry["sha"]:
            raise ValueError("invalid review blob")
        data = base64.b64decode(blob["content"].replace("\n", ""), validate=True)
        checksum = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        if len(data) != entry["size"] or checksum != entry["sha"]:
            raise ValueError("review blob differs from submitted tree")
        path = destination / entry["path"]
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as stream:
            stream.write(data)


def gh_api(endpoint):
    return json.loads(subprocess.check_output(["gh", "api", endpoint], timeout=30))


def lane(files, changed):
    # GitHub's files API stops at 3000. Count every changed and renamed path,
    # including the old name, before allowing any privileged operation.
    if not isinstance(changed, int) or not 0 < changed <= 3000 or len(files) != changed:
        raise ValueError("PR file list is incomplete")
    names = set()
    paths = []
    for entry in files:
        name = entry["filename"]
        if name in names:
            raise ValueError("duplicate PR file")
        names.add(name)
        paths.append(name)
        if entry.get("status") == "renamed":
            paths.append(entry["previous_filename"])
    items = set()
    docs = set()
    for path in paths:
        parts = path.split("/")
        if len(parts) < 3 or any(p in ("", ".", "..") for p in parts) or any(c in path for c in ("\n", "\r", "\x00", "\\")):
            raise ValueError("unsafe PR path")
        if parts[0] == "docs":
            docs.add(parts[1])
            continue
        item = "/".join(parts[:2])
        if not ITEM.fullmatch(item):
            raise ValueError("PR touches platform or tooling")
        items.add(item)
    if len(items) != 1:
        raise ValueError("PR must change exactly one item")
    item = items.pop()
    if docs - {item.split("/")[1]}:
        raise ValueError("PR changes another item's documentation")
    return item


def checked_base(run, jobs, pr):
    head = pr["head"]["sha"]
    base = pr["base"]["ref"]
    if base not in ("main", "prerelease") or not SHA.fullmatch(head):
        return None
    if (pr["state"] != "open" or run["event"] != "pull_request" or run["path"] != ".github/workflows/check.yml"
            or run["conclusion"] != "success" or run["head_sha"] != head
            or run["head_repository"]["full_name"] != pr["head"]["repo"]["full_name"]):
        return None
    marker = re.compile(rf"Verified PR {pr['number']} {base} ([0-9a-f]{{40}}) {head}")
    for job in jobs:
        if job["name"] != "check" or job["conclusion"] != "success" or job["head_sha"] != head:
            continue
        for step in job.get("steps", []):
            match = marker.fullmatch(step["name"])
            if match and step["conclusion"] == "success":
                return match[1]
    return None


def independent_changes(comparison, item, requires):
    """An unrelated item landing must not force everyone else to rerun CI."""
    files = comparison.get("files")
    # The compare API caps its changed-file list at 300 entries. Never infer
    # independence from a potentially truncated comparison or a rewritten base.
    if comparison.get("status") != "ahead" or not isinstance(files, list) or len(files) >= 300:
        return False
    item_id = item.split("/")[1]
    for entry in files:
        paths = [entry["filename"]]
        if entry.get("status") == "renamed":
            paths.append(entry["previous_filename"])
        for path in paths:
            parts = path.split("/")
            if len(parts) < 3 or parts[1] == item_id:
                return False
            if parts[0] == "docs":
                continue
            # With dependencies, don't guess the transitive closure. Otherwise
            # different community item IDs have independent package contents.
            if requires or not ITEM.fullmatch("/".join(parts[:2])):
                return False
    return True


def verified(run, jobs, pr, base_sha, item="", requires=(), compare=None):
    tested = checked_base(run, jobs, pr)
    if not tested or not SHA.fullmatch(base_sha) or pr["base"]["sha"] != base_sha:
        return False
    return tested == base_sha or bool(compare and item and independent_changes(compare(tested, base_sha), item, requires))


if __name__ == "__main__":
    try:
        mode, *args = sys.argv[1:]
        read = lambda path: json.loads(Path(path).read_text())
        if mode == "lane" and len(args) == 2:
            print(lane(read(args[0]), int(args[1])))
        elif mode == "verified" and len(args) in (4, 7):
            options = {}
            if len(args) == 7:
                repo, item, manifest = args[4:]
                options = dict(item=item, requires=values(read(manifest), "requires"),
                               compare=lambda a, b: gh_api(f"repos/{repo}/compare/{a}...{b}"))
            if not verified(read(args[0]), read(args[1])["jobs"], read(args[2]), args[3], **options):
                raise ValueError("Check did not verify this exact PR and base")
        elif mode == "staging" and len(args) == 3:
            check_staging(*(read(path) for path in args))
            print("Hub staging: new and expanded executable packages match the previously served prerelease")
        elif mode == "independent" and len(args) == 5:
            repo, checked, current, item, requires = args
            if not SHA.fullmatch(checked) or not SHA.fullmatch(current) or not ITEM.fullmatch(item):
                raise ValueError("invalid comparison identity")
            if not independent_changes(gh_api(f"repos/{repo}/compare/{checked}...{current}"), item, json.loads(requires)):
                raise ValueError("base changes affect the reviewed item or shared contract")
        elif mode == "review-files" and len(args) == 4:
            review_files(*args[:3], Path(args[3]), gh_api)
        else:
            raise ValueError("invalid arguments")
    except (ValueError, TypeError, KeyError, OSError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
