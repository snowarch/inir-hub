"""Default local backend. This is the boundary a future sync adapter replaces."""
from __future__ import annotations

import datetime as dt
import fcntl
import json
import os
from pathlib import Path
import tempfile

from hydration_contract import (Journal, JournalBackend, JournalLimitError, JournalConflictError,
    MAX_DAY_ML, MAX_DAY_ENTRIES, empty_journal, local_now, new_intake, validate_journal,
    validate_amount, validate_request_id)


def load(path: Path | str) -> Journal:
    """Read an atomic snapshot, without creating files, locks or directories."""
    try:
        with Path(path).open(encoding="utf-8") as file:
            return validate_journal(json.load(file))
    except FileNotFoundError:
        return empty_journal()


def save(path: Path | str, document: Journal) -> None:
    """Publish a complete validated snapshot; callers serialize writers."""
    validate_journal(document)
    path = Path(path)
    handle, tmp = tempfile.mkstemp(prefix=".hydration-", suffix=".json", dir=path.parent)
    try:
        with os.fdopen(handle, "w", encoding="utf-8") as file:
            json.dump(document, file, ensure_ascii=False, separators=(",", ":"))
            file.write("\n")
            file.flush()
            os.fsync(file.fileno())
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


class LocalJournalBackend:
    """Serialized local writers with a stable single-file snapshot for QML.

    Reading never touches storage; add/undo preserve the exact v1 shape and
    unknown fields. No network or synchronization is performed.
    """

    def __init__(self, path: Path | str):
        self.path = Path(path)

    def read(self) -> Journal:
        return load(self.path)

    def add(self, ml: int, *, now: dt.datetime | None = None, request_id: str | None = None) -> Journal:
        return self._change("add", validate_amount(ml), local_now(now), request_id=validate_request_id(request_id))

    def undo_today(self, *, now: dt.datetime | None = None) -> Journal:
        return self._change("undo", None, local_now(now))

    def remove_intake(self, day: str, index: int, timestamp: str, ml: int, entry_id: str = "") -> Journal:
        dt.date.fromisoformat(day)
        if type(index) is not int or index < 0 or not isinstance(timestamp, str) or not isinstance(entry_id, str):
            raise ValueError("Invalid intake selection")
        return self._change("remove", validate_amount(ml), local_now(), target=(day, index, timestamp, entry_id))

    def _change(self, action: str, ml: int | None, now: dt.datetime, *, request_id: str | None = None, target: tuple | None = None) -> Journal:
        day = target[0] if target is not None else now.date().isoformat()
        self.path.parent.mkdir(parents=True, mode=0o700, exist_ok=True)
        lock = os.open(str(self.path) + ".lock", os.O_CREAT | os.O_RDWR, 0o600)
        with os.fdopen(lock, "a") as guard:
            fcntl.flock(guard, fcntl.LOCK_EX)
            journal = self.read()
            entries = journal["days"].get(day, [])
            if action == "add":
                if request_id is not None:
                    duplicate = next((entry for entry in entries if entry.get("id") == request_id), None)
                    if duplicate is not None:
                        if duplicate["ml"] != ml:
                            raise JournalConflictError("Request ID already used for a different amount")
                        return journal
                if len(entries) >= MAX_DAY_ENTRIES or sum(entry["ml"] for entry in entries) + ml > MAX_DAY_ML:
                    raise JournalLimitError("Technical daily logging limit (10,000 ml or 100 intakes)")
                entries.append(new_intake(ml, now, request_id))
                journal["days"][day] = entries
                save(self.path, journal)
            elif action == "undo":
                if entries:
                    entries.pop()
                    journal["days"][day] = entries
                    save(self.path, journal)
            elif action == "remove":
                _, index, timestamp, entry_id = target
                if index >= len(entries) or entries[index]["time"] != timestamp or entries[index]["ml"] != ml or entries[index].get("id", "") != entry_id:
                    raise JournalConflictError("Selected intake changed; refresh and try again")
                entries.pop(index)
                journal["days"][day] = entries
                save(self.path, journal)
            else:
                raise ValueError("Unsupported action")
            return journal


def open_backend(path: Path | str) -> JournalBackend:
    """Single backend selection point; only the offline local implementation exists.

    A future authenticated service adapter can implement JournalBackend here
    with a compatible local snapshot for the QML watcher. Do not select one
    implicitly; enabling sync is a separate, explicit future feature.
    """
    return LocalJournalBackend(path)
