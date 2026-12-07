#!/usr/bin/env python3
import json
import re
import sys
from pathlib import Path


KINDS = ("widgets", "components", "designs", "themes", "iris-themes", "webapps", "families")
PREFIXES = dict(zip(KINDS, "wcdtsaf"))
HANDLE = re.compile(r"[A-Za-z0-9][A-Za-z0-9-]{0,38}")


def section(body, heading):
    match = re.search(r"^### " + re.escape(heading) + r"\s*\n\s*([^\n]+)", body, re.MULTILINE)
    return match.group(1).strip() if match else ""


def route(issue, root):
    labels = {label.get("name") for label in issue.get("labels", [])}
    body = issue.get("body") or ""
    if "report" in labels:
        if section(body, "Report type") != "Functional problem":
            return None
    elif not labels.intersection({"bug", "idea"}):
        return None
    item = section(body, "Item")
    match = re.fullmatch(r"(?:([a-z-]+)/)?([a-z0-9][a-z0-9-]{0,46}[a-z0-9])(?:\s+(\d+\.\d+\.\d+))?", item)
    if not match:
        return None
    kind, identifier, version = match.groups()
    if kind and kind not in KINDS:
        return None
    matches = [root / k / identifier / "hub.json" for k in KINDS if (not kind or kind == k) and (root / k / identifier / "hub.json").is_file()]
    if len(matches) != 1:
        return None
    manifest = json.loads(matches[0].read_text())
    handles = manifest.get("authors", [])
    if not isinstance(handles, list) or not handles or any(not isinstance(h, str) or not HANDLE.fullmatch(h) for h in handles):
        return None
    owners = list(dict.fromkeys(h.lower() for h in handles))
    folder = matches[0].parts[-3]
    identity = f"{folder}/{identifier}"
    label = identity if len(identity) <= 50 else f"{PREFIXES[folder]}/{identifier}"
    if folder == "families":
        message = f"<!-- item-support -->\nThis issue concerns the official family `{identity}` ({version or 'version not supplied'}). The family maintainers handle it here."
    else:
        message = f"<!-- item-support -->\nThis issue concerns `{identity}` ({version or 'version not supplied'}), a community Hub item. Its listed authors are {', '.join('@' + h for h in owners)}. Please investigate the report or suggestion and follow up with an item-only pull request. The Hub maintainers handle catalogue, installation, platform API and security problems; listing an item is not a promise of maintainer support."
    return {"label": label, "identity": identity, "message": message}


if __name__ == "__main__":
    event = json.loads(Path(sys.argv[1]).read_text())
    result = route(event["issue"], Path(sys.argv[2]))
    if result:
        print(json.dumps(result))
