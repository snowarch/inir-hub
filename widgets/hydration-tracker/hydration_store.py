"""Stable local CLI used by iNiR. No remote service or synchronization."""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from hydration_backend import JournalStore
from hydration_contract import JournalLimitError, JournalConflictError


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
        store = JournalStore(args.file)
        if args.action == "read":
            journal = store.read()
        elif args.action == "add":
            journal = store.add(args.ml, request_id=args.request_id)
        elif args.action == "undo":
            journal = store.undo_today()
        else:
            journal = store.remove_intake(args.day, args.index, args.timestamp, args.ml, args.entry_id)
        print(json.dumps(journal, ensure_ascii=False))
    except JournalLimitError as error:
        print(str(error), file=sys.stderr)
        return 3
    except JournalConflictError as error:
        print(str(error), file=sys.stderr)
        return 4
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
