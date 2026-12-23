#!/usr/bin/env python3
"""Read unprivileged socket or systemd snapshots for iNiR Scope Light."""
import ipaddress
import json
import re
import subprocess
import sys


def run(command):
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=12, check=False)
    except FileNotFoundError as exc:
        raise RuntimeError(f"Required command not found: {command[0]}") from exc
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError(f"{command[0]} did not respond in time") from exc
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or f"{command[0]} failed")
    return result.stdout


def address_scope(remote):
    try:
        host = remote.rsplit(':', 1)[0].strip('[]').split('%', 1)[0]
        address = ipaddress.ip_address(host)
        local = ('10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16', 'fc00::/7')
        if address.is_loopback or address.is_link_local or any(address in ipaddress.ip_network(block) for block in local):
            return 'local'
        return 'external' if address.is_global and not address.is_multicast else 'unknown'
    except ValueError:
        return 'unknown'


def parse_sockets(output):
    rows = []
    for line in output.splitlines():
        fields = line.split(None, 6)
        if len(fields) < 6:
            continue
        protocol, state, _, _, local, remote = fields[:6]
        if protocol not in ("tcp", "udp") or (protocol == "tcp" and state != "ESTAB"):
            continue
        if remote.endswith(":*"):
            continue
        details = fields[6] if len(fields) > 6 else ""
        owner = re.search(r'\("([^"\n]+)",pid=(\d+)', details)
        cookie = re.search(r'(?:^|\s)sk:([0-9a-fA-F]+)(?:\s|$)', details)
        sent = re.search(r'(?:^|\s)bytes_acked:(\d+)(?:\s|$)', details)
        received = re.search(r'(?:^|\s)bytes_received:(\d+)(?:\s|$)', details)
        rows.append({"protocol": protocol.upper(), "local": local, "remote": remote,
                     "process": owner.group(1) if owner else "Unknown process",
                     "scope": address_scope(remote),
                     "pid": int(owner.group(2)) if owner else None,
                     "cookie": cookie.group(1) if cookie else None,
                     "sent": int(sent.group(1)) if sent else None,
                     "received": int(received.group(1)) if received else None})
    return sorted(rows, key=lambda row: (row["process"].casefold(), row["remote"], row["local"]))


def parse_services(enabled_text, running_text, include_running):
    """Merge enabled unit files and running units without changing systemd state."""
    rows = {}
    for line in enabled_text.splitlines():
        fields = line.split()
        if len(fields) < 2 or not fields[0].endswith('.service') or fields[1] not in ('enabled', 'enabled-runtime'):
            continue
        rows[fields[0]] = {"name": fields[0], "active": "unknown", "sub": "",
                           "description": "", "unit_state": fields[1]}
    for line in running_text.splitlines():
        fields = line.split(None, 4)
        if len(fields) < 4 or not fields[0].endswith('.service'):
            continue
        if fields[0] not in rows:
            if not include_running:
                continue
            rows[fields[0]] = {"name": fields[0], "unit_state": "unknown"}
        rows[fields[0]].update({"active": fields[2], "sub": fields[3],
                                "description": fields[4] if len(fields) == 5 else ""})
    return sorted(rows.values(), key=lambda row: row['name'].casefold())


def main():
    try:
        mode = sys.argv[1] if len(sys.argv) == 2 else ""
        if mode == "network":
            data = {"rows": parse_sockets(run(["ss", "-H", "-n", "-t", "-u", "-p", "-i", "-e", "-O"]))}
        elif mode in ("system", "user"):
            command = ["systemctl"] + (["--user"] if mode == "user" else [])
            enabled = run(command + ["list-unit-files", "--type=service", "--state=enabled,enabled-runtime", "--no-legend", "--no-pager"])
            running = run(command + ["list-units", "--type=service", "--state=running", "--no-legend", "--plain", "--no-pager"])
            data = {"rows": parse_services(enabled, running, mode == "system")}
        else:
            raise RuntimeError("Invalid snapshot request")
        print(json.dumps(data, ensure_ascii=False))
        return 0
    except (OSError, RuntimeError) as exc:
        print(str(exc), file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
