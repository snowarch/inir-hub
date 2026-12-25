"""Stable local CLI used by iNiR. No remote service or synchronization."""
from __future__ import annotations

import argparse
import datetime as dt
import json
import sys
from pathlib import Path

# Preserve Python-level compatibility for any existing local callers/tests.
from hydration_backend import load, save, open_backend
from hydration_contract import Journal, JournalLimitError, JournalConflictError


def update(path: Path | str, action: str, ml: int | None = None, now: dt.datetime | None = None, *, request_id: str | None = None, day: str = "", index: int = -1, timestamp: str = "", entry_id: str = "") -> Journal:
    backend = open_backend(path)
    if action == "read":
        return backend.read()
    if action == "add":
        return backend.add(ml, now=now, request_id=request_id)
    if action == "undo":
        return backend.undo_today(now=now)
    if action == "remove":
        return backend.remove_intake(day, index, timestamp, ml, entry_id)
    raise ValueError("Unsupported action")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--file", type=Path, required=True)
    parser.add_argument("action", choices=["read", "add", "undo", "remove"])
    parser.add_argument("ml", type=int, nargs="?")
    parser.add_argument("--request-id")
    parser.add_argument("--day", default="")
    parser.add_argument("--index", type=int, default=-1)
    parser.add_argument("--timestamp", default="")
    parser.add_argument("--entry-id", default="")
    args = parser.parse_args()
    try:
        print(json.dumps(update(args.file, args.action, args.ml, request_id=args.request_id, day=args.day,
            index=args.index, timestamp=args.timestamp, entry_id=args.entry_id), ensure_ascii=False))
    except JournalLimitError as error:
        print(str(error), file=sys.stderr)
        return 3
    except JournalConflictError as error:
        print(str(error), file=sys.stderr)
        return 4
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
