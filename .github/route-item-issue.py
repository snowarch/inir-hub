#!/usr/bin/env python3
import json
import re
import sys
from pathlib import Path


KINDS = ("widgets", "components", "designs", "themes", "iris-themes", "webapps", "families")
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
    elif "bug" not in labels:
        return None
    item = section(body, "Item")
    match = re.fullmatch(r"(?:([a-z-]+)/)?([a-z0-9][a-z0-9-]{1,46}[a-z0-9])(?:\s+(\d+\.\d+\.\d+))?", item)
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
    if matches[0].parts[-3] == "families":
        return None
    return f"<!-- item-support -->\nThis report concerns `{identifier}` ({version or 'version not supplied'}), a community Hub item. Its listed authors are {', '.join('@' + h for h in owners)}. Please investigate the item and submit its fix. The Hub maintainers handle catalogue, installation, platform API and security problems; listing an item is not a promise of maintainer support."


if __name__ == "__main__":
    event = json.loads(Path(sys.argv[1]).read_text())
    message = route(event["issue"], Path(sys.argv[2]))
    if message:
        print(message)
