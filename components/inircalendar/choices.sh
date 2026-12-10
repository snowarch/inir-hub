#!/usr/bin/env bash
set -euo pipefail

# Shell options handler for iNiRCalendar — manages only its own plugin file (inircalendar.json).
PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
PLUGIN_FILE="$PLUGIN_DIR/inircalendar.json"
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
defaults = {
    "windowed": True,
    "showShellSync": True,
    "weekStartsMonday": True,
    "use24Hour": True,
    "desktopReminders": True,
    "hideEmails": False,
}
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
        "label": "Abrir iNiRCalendar ahora" if es else "Open iNiRCalendar now",
        "on": False,
        "lead": True,
        "note": "Abre el calendario completo (Año, Mes, Semana, Día, Agenda y Tareas)" if es else "Open the full calendar app (Year, Month, Week, Day, Agenda and Tasks)",
    },
    {
        "id": "windowed",
        "label": "Abrir como ventana propia" if es else "Open as standalone window",
        "on": bool(data.get("windowed", True)),
    },
    {
        "id": "reminders",
        "label": "Recordatorios de escritorio" if es else "Desktop reminders",
        "on": bool(data.get("desktopReminders", True)),
    },
    {
        "id": "hideEmails",
        "label": "Ocultar correos de cuentas" if es else "Hide account emails",
        "on": bool(data.get("hideEmails", False)),
    },
    {
        "id": "weekMonday",
        "label": "La semana inicia en lunes" if es else "Week starts on Monday",
        "on": bool(data.get("weekStartsMonday", True)),
    },
    {
        "id": "shellSync",
        "label": "Mostrar eventos de CalendarSync del shell" if es else "Show shell CalendarSync events",
        "on": bool(data.get("showShellSync", True)),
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
      open)       nohup inir inircalendar open >/dev/null 2>&1 & ;;
      windowed)   py_toggle "windowed" ;;
      reminders)  py_toggle "desktopReminders" ;;
      hideEmails) py_toggle "hideEmails" ;;
      weekMonday) py_toggle "weekStartsMonday" ;;
      shellSync)  py_toggle "showShellSync" ;;
    esac
    ;;
esac

py_list
