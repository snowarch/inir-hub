#!/usr/bin/env python3
import json
import re
import sys


HANDLE = re.compile(r"[A-Za-z0-9][A-Za-z0-9-]{0,38}")


def authors(manifest):
    names = manifest.get("authors")
    if not isinstance(names, list) or not names or any(not isinstance(n, str) or not HANDLE.fullmatch(n) for n in names):
        raise ValueError("invalid authors")
    return [n.lower() for n in names]


def decision(actor, previous, submitted):
    actor = actor.lower()
    if not HANDLE.fullmatch(actor):
        raise ValueError("invalid actor")
    proposed = authors(submitted)
    if previous is None:
        return "allowed" if proposed == [actor] else "New items with other credited authors need explicit ownership confirmation"
    established = authors(previous)
    if established != proposed:
        return "It changes the established authors; ownership transfers require explicit confirmation"
    if actor not in established:
        return "The change needs confirmation from an established item author"
    return "allowed"


if __name__ == "__main__":
    print(decision(sys.argv[1], json.loads(sys.argv[2]) if sys.argv[2] else None, json.loads(sys.argv[3])))
