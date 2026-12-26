#!/usr/bin/env python3
"""Offline, versioned exercise journal for a local desktop widget.

Only explicit reads, adds and per-exercise undo; no network or other services.
The recording limits are technical safeguards, not exercise recommendations.
"""
from __future__ import annotations

import argparse
import datetime as dt
import fcntl
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import unicodedata
from typing import NotRequired, TypedDict

SCHEMA_VERSION = 1
EXERCISES = ("pushups", "crunches", "squats", "plank")
LEGACY_EXERCISES = ("bridge",)  # Existing v1 records remain readable; no new built-in bridge records.
MAX_ENTRY_REPS = 1000
MAX_ENTRY_PLANK_SECONDS = 3600
MAX_DAY_ENTRIES = 100
MAX_DAY_REPS = 5000
MAX_DAY_PLANK_SECONDS = 14400
TOKEN = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.:-]{0,127}\Z")
CUSTOM_ID = re.compile(r"custom-[A-Za-z0-9][A-Za-z0-9-]{0,56}\Z")
UNITS = ("reps", "seconds")
MAX_CUSTOM_NAME = 40


class Entry(TypedDict):
    exercise: str
    amount: int
    time: str
    id: str
    unit: NotRequired[str]
    name: NotRequired[str]


class CustomExercise(TypedDict):
    unit: str
    name: str


class Journal(TypedDict):
    version: int
    days: dict[str, list[Entry]]
    customExercises: NotRequired[dict[str, CustomExercise]]


class RecordingLimit(ValueError):
    """An otherwise-valid operation would exceed the technical recording cap."""


class DeleteCountMismatch(ValueError):
    """The selected exercise has changed since the user confirmed its count."""


def empty_journal() -> Journal:
    return {"version": SCHEMA_VERSION, "days": {}}


def is_custom(exercise: object) -> bool:
    return isinstance(exercise, str) and CUSTOM_ID.fullmatch(exercise) is not None


def validate_exercise(exercise: object) -> str:
    if not isinstance(exercise, str) or (exercise not in EXERCISES + LEGACY_EXERCISES and not is_custom(exercise)):
        raise ValueError("Unknown exercise")
    return exercise


def validate_unit(unit: object) -> str:
    if not isinstance(unit, str) or unit not in UNITS:
        raise ValueError("Custom unit must be reps or seconds")
    return unit


def validate_name(name: object) -> str:
    if not isinstance(name, str):
        raise ValueError("Missing custom exercise name")
    # Reject invisible control/format codes, multiline labels and text that
    # could be mistaken for rich-text markup. Ordinary Unicode is preserved.
    if any(unicodedata.category(char).startswith("C") or unicodedata.category(char) in ("Zl", "Zp") or char in "<>"
           for char in name):
        raise ValueError("Invalid custom exercise name characters")
    name = unicodedata.normalize("NFC", name).strip()
    if not 1 <= len(name) <= MAX_CUSTOM_NAME:
        raise ValueError("Custom exercise name must contain 1–40 characters")
    return name


def exercise_unit(exercise: str, unit: object = None) -> str:
    exercise = validate_exercise(exercise)
    if is_custom(exercise):
        return validate_unit(unit)
    return "seconds" if exercise == "plank" else "reps"


def validate_amount(exercise: str, amount: object, unit: object = None) -> int:
    unit = exercise_unit(exercise, unit)
    maximum = MAX_ENTRY_PLANK_SECONDS if unit == "seconds" else MAX_ENTRY_REPS
    if type(amount) is not int or not 1 <= amount <= maximum:
        raise ValueError(f"Amount must be an integer from 1 to {maximum}")
    return amount


def custom_metadata(unit: object, name: object) -> CustomExercise:
    return {"unit": validate_unit(unit), "name": validate_name(name)}


def remember_custom(known: dict[str, CustomExercise], exercise: str, metadata: CustomExercise) -> None:
    previous = known.get(exercise)
    if previous is not None and previous != metadata:
        raise ValueError("Custom exercise ID already has a different unit or name")
    known[exercise] = metadata


def custom_registry(document: Journal) -> dict[str, CustomExercise]:
    """Gather immutable definitions from optional registry and all records.

    Older v1 journals have neither field. Custom-record-only v1 snapshots can
    be read and promoted without deleting information.
    """
    known: dict[str, CustomExercise] = {}
    registry = document.get("customExercises", {})
    if not isinstance(registry, dict):
        raise ValueError("Invalid custom exercise registry")
    for exercise, definition in registry.items():
        if not is_custom(exercise) or not isinstance(definition, dict):
            raise ValueError("Invalid custom exercise definition")
        metadata = custom_metadata(definition.get("unit"), definition.get("name"))
        if metadata["name"] != definition.get("name"):
            raise ValueError("Invalid custom exercise name normalization")
        remember_custom(known, exercise, metadata)
    for entries in document["days"].values():
        if not isinstance(entries, list):
            raise ValueError("Invalid journal day entries")
        for entry in entries:
            if not isinstance(entry, dict):
                raise ValueError("Invalid workout entry")
            exercise = entry.get("exercise")
            if is_custom(exercise):
                metadata = custom_metadata(entry.get("unit"), entry.get("name"))
                if metadata["name"] != entry.get("name"):
                    raise ValueError("Invalid custom exercise name normalization")
                remember_custom(known, exercise, metadata)
    return known


def preserve_registry(document: Journal, known: dict[str, CustomExercise]) -> None:
    """Only introduce the optional key for custom entries; retain extras."""
    if known:
        registry = document.setdefault("customExercises", {})
        for exercise, metadata in known.items():
            registry.setdefault(exercise, metadata)


def validate_id(value: object) -> str:
    if not isinstance(value, str) or TOKEN.fullmatch(value) is None:
        raise ValueError("Invalid request ID")
    return value


def validate_journal(document: object) -> Journal:
    """Reject corrupt/future data, without normalizing or deleting fields.

    Historic entries greater than today's recording caps remain readable and
    undoable. The entry bounds and valid timestamps/IDs remain part of v1.
    """
    if (not isinstance(document, dict) or type(document.get("version")) is not int
            or document["version"] != SCHEMA_VERSION or not isinstance(document.get("days"), dict)):
        raise ValueError("Invalid or unsupported workout journal; preserved, not overwritten")
    custom_registry(document)
    ids: set[str] = set()
    for key, entries in document["days"].items():
        if not isinstance(key, str):
            raise ValueError("Invalid journal day")
        try:
            if dt.date.fromisoformat(key).isoformat() != key:
                raise ValueError("Expected YYYY-MM-DD")
        except ValueError as exc:
            raise ValueError("Invalid journal day") from exc
        if not isinstance(entries, list):
            raise ValueError("Invalid journal day entries")
        for entry in entries:
            if not isinstance(entry, dict):
                raise ValueError("Invalid workout entry")
            exercise = validate_exercise(entry.get("exercise"))
            validate_amount(exercise, entry.get("amount"), entry.get("unit") if is_custom(exercise) else None)
            identifier = validate_id(entry.get("id"))
            if identifier in ids:
                raise ValueError("Duplicate entry ID in journal")
            ids.add(identifier)
            timestamp = entry.get("time")
            if not isinstance(timestamp, str):
                raise ValueError("Invalid workout timestamp")
            try:
                instant = dt.datetime.fromisoformat(timestamp)
                if instant.utcoffset() is None or instant.date().isoformat() != key:
                    raise ValueError("Expected local timestamp with offset")
            except ValueError as exc:
                raise ValueError("Invalid workout timestamp") from exc
    return document


def reject_duplicate_keys(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("Duplicate JSON key")
        result[key] = value
    return result


def load(path: Path | str) -> Journal:
    """Read an atomic snapshot, without creating files, locks or directories."""
    try:
        with Path(path).open(encoding="utf-8") as file:
            return validate_journal(json.load(file, object_pairs_hook=reject_duplicate_keys))
    except FileNotFoundError:
        return empty_journal()


def save(path: Path, document: Journal) -> None:
    """Publish a complete snapshot while the caller owns the writer lock."""
    validate_journal(document)
    handle, tmp = tempfile.mkstemp(prefix=".workout-", suffix=".json", dir=path.parent)
    try:
        with os.fdopen(handle, "w", encoding="utf-8") as file:
            json.dump(document, file, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
            file.write("\n")
            file.flush()
            os.fsync(file.fileno())
        os.replace(tmp, path)
        # Persist the directory entry as well as file contents on supported filesystems.
        directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def local_now(now: dt.datetime | None = None) -> dt.datetime:
    """Use local time with offset; an injected aware instant keeps its zone."""
    if now is None:
        return dt.datetime.now().astimezone()
    return now.astimezone() if now.utcoffset() is None else now


def check_day_limit(entries: list[Entry], exercise: str, amount: int, unit: str | None = None) -> None:
    if len(entries) >= MAX_DAY_ENTRIES:
        raise RecordingLimit("Technical daily entry limit reached")
    reps = sum(e["amount"] for e in entries if exercise_unit(e["exercise"], e.get("unit")) == "reps")
    seconds = sum(e["amount"] for e in entries if exercise_unit(e["exercise"], e.get("unit")) == "seconds")
    if exercise_unit(exercise, unit) == "seconds":
        if seconds + amount > MAX_DAY_PLANK_SECONDS:
            raise RecordingLimit("Technical daily plank-time limit reached")
    elif reps + amount > MAX_DAY_REPS:
        raise RecordingLimit("Technical daily repetition limit reached")


def update(path: Path | str, action: str, exercise: str | None = None,
           amount: int | None = None, request_id: str | None = None,
           *, unit: str | None = None, name: str | None = None,
           expected_count: int | None = None, confirm_delete: bool = False, now: dt.datetime | None = None) -> Journal:
    """Stable local operations return a complete v1 snapshot."""
    path = Path(path)
    if action == "read":
        if confirm_delete or any(value is not None for value in (exercise, amount, request_id, unit, name, expected_count)):
            raise ValueError("Read accepts no operation arguments")
        return load(path)
    if action not in ("add", "undo", "delete-exercise"):
        raise ValueError("Unknown operation")
    exercise = validate_exercise(exercise)
    metadata = None
    if action != "delete-exercise" and (expected_count is not None or confirm_delete):
        raise ValueError("Delete confirmation arguments require delete-exercise")
    if action == "delete-exercise":
        if not is_custom(exercise):
            raise ValueError("Only one explicit custom exercise may be deleted")
        if type(expected_count) is not int or expected_count < 0 or confirm_delete is not True:
            raise ValueError("Delete requires an explicit nonnegative expected count and confirmation")
        if any(value is not None for value in (amount, request_id, unit, name)):
            raise ValueError("Delete accepts only a custom exercise, expected count and confirmation")
    elif action == "add":
        if exercise in LEGACY_EXERCISES:
            raise ValueError("Retired built-in exercise; existing records are preserved")
        if is_custom(exercise):
            metadata = custom_metadata(unit, name)
        elif unit is not None or name is not None:
            raise ValueError("Built-in exercises do not accept custom metadata")
        amount = validate_amount(exercise, amount, metadata["unit"] if metadata else None)
        request_id = validate_id(request_id)
    elif any(value is not None for value in (amount, request_id, unit, name)):
        raise ValueError("Undo accepts only an exercise")
    instant = local_now(now)
    day = instant.date().isoformat()
    flags = os.O_RDWR | getattr(os, "O_NOFOLLOW", 0)
    lock_path = str(path) + ".lock"
    if action == "undo" and not path.exists():
        return empty_journal()
    if action == "delete-exercise" and not path.exists():
        # Do not create a directory, lock or journal for a missing-file no-op.
        # If a writer already established a lock, wait for that writer before
        # counting, even when it has not yet published its first snapshot.
        try:
            lock_fd = os.open(lock_path, flags)
        except FileNotFoundError:
            if expected_count != 0:
                raise DeleteCountMismatch(f"Expected {expected_count} entries, found 0; confirm again")
            return empty_journal()
    else:
        path.parent.mkdir(parents=True, mode=0o700, exist_ok=True)
        lock_fd = os.open(lock_path, flags | os.O_CREAT, 0o600)
    with os.fdopen(lock_fd, "a") as guard:
        fcntl.flock(guard, fcntl.LOCK_EX)
        journal = load(path)
        entries = journal["days"].get(day, [])
        known = custom_registry(journal)
        if action == "delete-exercise":
            # Count and mutate under the same writer lock. Preserve unrelated
            # records, date keys (including emptied dates), and unknown fields.
            actual_count = sum(entry["exercise"] == exercise
                               for records in journal["days"].values() for entry in records)
            if actual_count != expected_count:
                raise DeleteCountMismatch(f"Expected {expected_count} entries, found {actual_count}; confirm again")
            registry = journal.get("customExercises", {})
            if actual_count == 0 and exercise not in registry:
                return journal
            if actual_count:
                for key, records in journal["days"].items():
                    if any(entry["exercise"] == exercise for entry in records):
                        journal["days"][key] = [entry for entry in records if entry["exercise"] != exercise]
            registry.pop(exercise, None)
            save(path, journal)
        elif action == "add":
            if metadata is not None:
                remember_custom(known, exercise, metadata)
            # IDs are global across days. A retry spanning midnight still matches
            # the original record; contradictory reuse is never accepted.
            for previous in journal["days"].values():
                for entry in previous:
                    if entry["id"] == request_id:
                        if (entry["exercise"] == exercise and entry["amount"] == amount
                                and (metadata is None or custom_metadata(entry.get("unit"), entry.get("name")) == metadata)):
                            return journal
                        raise ValueError("Request ID already used for a different entry")
            check_day_limit(entries, exercise, amount, metadata["unit"] if metadata else None)
            entry = {"exercise": exercise, "amount": amount,
                     "time": instant.isoformat(timespec="seconds"), "id": request_id}
            if metadata is not None:
                entry.update(metadata)
                preserve_registry(journal, known)
            entries.append(entry)
            journal["days"][day] = entries
            save(path, journal)
        else:
            for index in range(len(entries) - 1, -1, -1):
                if entries[index]["exercise"] == exercise:
                    if is_custom(exercise):
                        preserve_registry(journal, known)
                    entries.pop(index)
                    journal["days"][day] = entries
                    save(path, journal)
                    break
        return journal


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--file", type=Path, required=True)
    parser.add_argument("action", choices=("read", "add", "undo", "delete-exercise"))
    parser.add_argument("exercise", nargs="?")
    parser.add_argument("amount", type=int, nargs="?")
    parser.add_argument("--request-id")
    parser.add_argument("--unit", choices=UNITS)
    parser.add_argument("--name")
    parser.add_argument("--expected-count", type=int)
    parser.add_argument("--confirm-delete", action="store_true")
    args = parser.parse_args(argv)
    try:
        document = update(args.file, args.action, args.exercise, args.amount, args.request_id,
                          unit=args.unit, name=args.name,
                          expected_count=args.expected_count, confirm_delete=args.confirm_delete)
    except DeleteCountMismatch as exc:
        print(str(exc), file=sys.stderr)
        return 4
    except RecordingLimit as exc:
        print(str(exc), file=sys.stderr)
        return 3
    except (OSError, ValueError, UnicodeError) as exc:
        print(f"Workout journal operation failed: {exc}", file=sys.stderr)
        return 1
    print(json.dumps(document, ensure_ascii=False, allow_nan=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
