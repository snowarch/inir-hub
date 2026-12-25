"""Hydration's version-1 journal contract and replaceable backend interface.

Pure Python: no filesystem, UI, HTTP, credentials or background activity.
"""
from __future__ import annotations

import datetime as dt
import re
from typing import Protocol, TypedDict

SCHEMA_VERSION = 1
MIN_INTAKE_ML = 1
MAX_INTAKE_ML = 1000
# Software recording limits only. Not a suggested fluid intake.
MAX_DAY_ML = 10_000
MAX_DAY_ENTRIES = 100


class JournalLimitError(ValueError):
    """A new record would exceed the technical daily recording limit."""


class JournalConflictError(ValueError):
    """The selected record changed while an edit was pending."""


def validate_request_id(value: str | None) -> str | None:
    if value is not None and (not isinstance(value, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,100}", value)):
        raise ValueError("Invalid request ID")
    return value


class _IntakeIdentity(TypedDict, total=False):
    id: str


class Intake(_IntakeIdentity):
    ml: int
    time: str


class Journal(TypedDict):
    version: int
    days: dict[str, list[Intake]]


class JournalBackend(Protocol):
    """Minimal UI-facing operations.

    Implementations return the complete versioned projection after a change.
    A future sync/API adapter must implement equivalent operations and should
    translate local undo into a stable entry-ID deletion, never blind remote undo.
    """

    def read(self) -> Journal: ...
    def add(self, ml: int, *, now: dt.datetime | None = None, request_id: str | None = None) -> Journal: ...
    def undo_today(self, *, now: dt.datetime | None = None) -> Journal: ...
    def remove_intake(self, day: str, index: int, timestamp: str, ml: int, entry_id: str = "") -> Journal: ...


def empty_journal() -> Journal:
    return {"version": SCHEMA_VERSION, "days": {}}


def validate_amount(ml: object) -> int:
    if type(ml) is not int or not MIN_INTAKE_ML <= ml <= MAX_INTAKE_ML:
        raise ValueError(f"Expected {MIN_INTAKE_ML}–{MAX_INTAKE_ML} ml")
    return ml


def validate_journal(document: object) -> Journal:
    """Check the existing v1 format without normalizing or removing any fields.

    Historic v1 timestamps were checked only as strings. Keep that compatibility:
    analytics can exclude unparseable hours while preserving the amounts.
    New locally-created entries always use ISO 8601 timestamps.
    """
    if not isinstance(document, dict) or document.get("version") != SCHEMA_VERSION or not isinstance(document.get("days"), dict):
        raise ValueError("Invalid hydration journal; preserved, not overwritten")
    for day, entries in document["days"].items():
        # Keep v1's original date parser for historical compatibility.
        dt.date.fromisoformat(day)
        if not isinstance(entries, list):
            raise ValueError("Invalid daily entries")
        for entry in entries:
            if not isinstance(entry, dict):
                raise ValueError("Invalid daily entry")
            validate_amount(entry.get("ml"))
            if not isinstance(entry.get("time"), str):
                raise ValueError("Invalid entry time")
    return document


def local_now(now: dt.datetime | None = None) -> dt.datetime:
    """An injected aware instant keeps its supplied local offset for testing."""
    if now is None:
        return dt.datetime.now().astimezone()
    # Previously only real-time writes supplied timezone by default. Accept
    # naive callers as local time, but ensure new timestamps carry their offset.
    return now.astimezone() if now.tzinfo is None or now.utcoffset() is None else now


def new_intake(ml: int, now: dt.datetime, request_id: str | None = None) -> Intake:
    entry = {"ml": validate_amount(ml), "time": local_now(now).isoformat(timespec="seconds")}
    if request_id is not None:
        entry["id"] = validate_request_id(request_id)
    return entry
