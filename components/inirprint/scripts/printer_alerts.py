#!/usr/bin/env python3
"""Universal RFC 8011 / CUPS printer alert detector (ink, paper, jam, cover, waste, offline)."""

REASON_MAP = {
    "media-empty": ("paper_empty", "critical"),
    "media-needed": ("paper_empty", "critical"),
    "input-tray-missing": ("paper_empty", "critical"),
    "media-low": ("paper_low", "warning"),
    "media-jam": ("paper_jam", "critical"),
    "marker-supply-empty": ("ink_empty", "critical"),
    "toner-empty": ("ink_empty", "critical"),
    "developer-empty": ("ink_empty", "critical"),
    "marker-supply-low": ("ink_low", "warning"),
    "toner-low": ("ink_low", "warning"),
    "developer-low": ("ink_low", "warning"),
    "marker-waste-full": ("waste_full", "critical"),
    "marker-waste-almost-full": ("waste_full", "warning"),
    "door-open": ("door_open", "critical"),
    "cover-open": ("door_open", "critical"),
    "interlock-open": ("door_open", "critical"),
    "output-area-full": ("tray_full", "warning"),
    "output-area-almost-full": ("tray_full", "warning"),
    "offline": ("offline", "warning"),
    "timed-out": ("offline", "warning"),
    "shutdown": ("offline", "warning"),
    "cups-missing-filter": ("driver_error", "critical"),
    "cups-insecure-filter": ("driver_error", "critical"),
    "paused": ("paused", "warning"),
}


BENIGN_STATE_PATTERNS = (
    "exited with no errors",
    "rendering completed",
    "sending data to printer",
    "ready to print",
    "waiting for printer to finish",
    "filter completed",
    "printer is now online",
)


def is_benign_state_message(msg: str) -> bool:
    low = (msg or "").strip().lower()
    if not low:
        return True
    return any(p in low for p in BENIGN_STATE_PATTERNS)


def _strip_rfc_suffix(reason: str) -> str:
    low = (reason or "").strip().lower()
    for suf in ("-error", "-warning", "-report"):
        if low.endswith(suf):
            return low[: -len(suf)]
    return low


from connectivity import is_offline_message


def build_printer_alerts(
    state: str,
    state_reasons: list[str],
    markers: list[dict],
    state_message: str = "",
    connected: bool = True,
) -> list[dict]:
    """Return structured, deduplicated printer alerts ordered by severity (critical first)."""
    alerts: dict[str, dict] = {}

    # 1. Exact ink/toner supply levels from IPP, USB, SNMP, or HTTP
    empty_supplies = []
    low_supplies = []
    for m in markers or []:
        lvl = m.get("level", -1)
        if not isinstance(lvl, int) or lvl < 0:
            continue
        low_thr = int(m.get("lowLevel") or 15)
        label = f"{m.get('name', 'Ink')} ({lvl}%)"
        if lvl <= 5:
            empty_supplies.append(label)
        elif lvl <= low_thr:
            low_supplies.append(label)

    if empty_supplies:
        alerts["ink_empty"] = {"code": "ink_empty", "severity": "critical", "detail": ", ".join(empty_supplies)}
    if low_supplies:
        alerts["ink_low"] = {"code": "ink_low", "severity": "warning", "detail": ", ".join(low_supplies)}

    # 2. Standard RFC 8011 / CUPS printer-state-reasons
    for raw in state_reasons or []:
        base = _strip_rfc_suffix(str(raw))
        if base in ("none", ""):
            continue
        mapped = REASON_MAP.get(base)
        if not mapped:
            continue
        code, sev = mapped
        if code in alerts:
            # Keep detailed supply info, escalate severity if needed
            if sev == "critical":
                alerts[code]["severity"] = "critical"
            continue
        alerts[code] = {"code": code, "severity": sev, "detail": ""}

    # 3. Physical / network disconnection or CUPS unplugged message overrides a generic "paused" alert
    clean_msg = (state_message or "").strip()
    if not connected or is_offline_message(clean_msg):
        alerts["offline"] = {"code": "offline", "severity": "warning", "detail": clean_msg}
        alerts.pop("paused", None)
    elif state == "stopped" and "paused" not in alerts:
        alerts["paused"] = {"code": "paused", "severity": "warning", "detail": clean_msg}

    ordered = list(alerts.values())
    ordered.sort(key=lambda a: (0 if a["severity"] == "critical" else 1, a["code"]))
    return ordered
