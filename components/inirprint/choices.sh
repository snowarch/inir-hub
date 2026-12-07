#!/usr/bin/env bash
set -euo pipefail

# Shell options handler for iNiRPrint — manages only its own plugin file (inirprint.json).
PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
PLUGIN_FILE="$PLUGIN_DIR/inirprint.json"
mkdir -p "$PLUGIN_DIR"

py_toggle() {
  python3 - "$PLUGIN_FILE" "$1" <<'PY'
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
defaults = {"windowed": False, "barIndicatorEnabled": False, "desktopNotifications": True, "autoWatchDevices": True}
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
  python3 - "$PLUGIN_FILE" "${LC_ALL:-${LANG:-en}}" <<'PY'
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
        "label": "Abrir iNiRPrint ahora" if es else "Open iNiRPrint now",
        "on": False,
        "lead": True,
        "note": "Abre el panel de impresoras, cola y escáner SANE" if es else "Open the CUPS printers, queue, and SANE scanner dashboard",
    },
    {
        "id": "indicator",
        "label": "Indicador flotante de estado" if es else "Floating status indicator",
        "on": bool(data.get("barIndicatorEnabled", False)),
    },
    {
        "id": "windowed",
        "label": "Modo ventana flotante" if es else "Floating window mode",
        "on": bool(data.get("windowed", False)),
    },
    {
        "id": "notifications",
        "label": "Notificaciones de escritorio" if es else "Desktop print notifications",
        "on": bool(data.get("desktopNotifications", True)),
    },
]
print(json.dumps(items, ensure_ascii=False, indent=2))
PY
}

case "${1:-list}" in
  leave)
    exit 0
    ;;
  toggle)
    case "${2:-}" in
      open)          nohup inir inirprint open >/dev/null 2>&1 & ;;
      indicator)     py_toggle "barIndicatorEnabled" ;;
      windowed)      py_toggle "windowed" ;;
      notifications) py_toggle "desktopNotifications" ;;
    esac
    ;;
esac

py_list
