#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Shell options handler for iNiR Cast — manages only its own plugin file (inir-cast.json).
set -euo pipefail

PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
PLUGIN_FILE="$PLUGIN_DIR/inir-cast.json"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/inir/inir-cast"
mkdir -p "$PLUGIN_DIR"

py_toggle() {
  python3 -B - "$PLUGIN_FILE" "$1" <<'PY'
import json, os, sys
path, key = sys.argv[1], sys.argv[2]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            loaded = json.load(fh)
        if isinstance(loaded, dict):
            data = loaded
    except Exception:
        data = {}
defaults = {"windowed": False, "verticalLayout": False}
for k, v in defaults.items():
    data.setdefault(k, v)
if key in defaults:
    data[key] = not bool(data.get(key, defaults[key]))
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=2)
        fh.write("\n")
PY
}

py_list() {
  python3 -B - "$PLUGIN_FILE" "${LC_ALL:-${LANG:-en}}" <<'PY'
import json, os, sys
path, lang = sys.argv[1], (sys.argv[2] or "").lower()
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            loaded = json.load(fh)
        if isinstance(loaded, dict):
            data = loaded
    except Exception:
        data = {}
es = lang.startswith("es")
items = [
    {
        "id": "open",
        "label": "Abrir iNiR Cast ahora" if es else "Open iNiR Cast now",
        "on": False,
        "lead": True,
        "note": "Abre la consola de proyección por cable y transmisión inalámbrica a TV" if es else "Open the wired projection and wireless TV casting console",
    },
    {
        "id": "windowed",
        "label": "Modo ventana flotante" if es else "Floating window mode",
        "on": bool(data.get("windowed", False)),
    },
    {
        "id": "compact",
        "label": "Diseño vertical compacto" if es else "Compact vertical layout",
        "on": bool(data.get("verticalLayout", False)),
    },
]
print(json.dumps(items, ensure_ascii=False, indent=2))
PY
}

case "${1:-list}" in
  leave)
    rm -f "$CACHE_DIR/qr.png"
    rmdir "$CACHE_DIR" 2>/dev/null || true
    exit 0
    ;;
  toggle)
    case "${2:-}" in
      open)     nohup inir inir-cast open >/dev/null 2>&1 & ;;
      windowed) py_toggle "windowed" ;;
      compact)  py_toggle "verticalLayout" ;;
    esac
    ;;
esac

py_list
