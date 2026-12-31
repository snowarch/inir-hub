#!/usr/bin/env bash
# Shell options helper for iNiRVoice (Niri hotkey + quick IPC bindings)
set -euo pipefail

NIRI_EXTRA="$HOME/.config/niri/config.d/90-user-extra.kdl"
MARKER="# inirvoice-binds"

show_status() {
  if [ -f "$NIRI_EXTRA" ] && grep -q "$MARKER" "$NIRI_EXTRA"; then
    echo "Niri hotkeys: installed (Mod+Alt+V studio, Mod+Shift+D dictate, Mod+Alt+D command)"
  else
    echo "Niri hotkeys: not installed"
  fi
}

install_binds() {
  mkdir -p "$(dirname "$NIRI_EXTRA")"
  touch "$NIRI_EXTRA"
  if grep -q "$MARKER" "$NIRI_EXTRA"; then
    echo "iNiRVoice hotkeys already present in $NIRI_EXTRA"
    exit 0
  fi
  cat >> "$NIRI_EXTRA" <<'EOF'

// # inirvoice-binds
binds {
    Mod+Alt+V repeat=false { spawn "inir" "inirvoice" "toggle"; }
    Mod+Shift+D repeat=false { spawn "inir" "inirvoice" "dictate"; }
    Mod+Alt+D repeat=false { spawn "inir" "inirvoice" "command"; }
}
EOF
  echo "Installed iNiRVoice Niri hotkeys into $NIRI_EXTRA"
}

remove_binds() {
  if [ -f "$NIRI_EXTRA" ] && grep -q "$MARKER" "$NIRI_EXTRA"; then
    python3 - "$NIRI_EXTRA" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
text = re.sub(r"\n?// # inirvoice-binds\nbinds \{[^}]*\}\n?", "\n", text, flags=re.S)
p.write_text(text.rstrip() + "\n", encoding="utf-8")
PY
    echo "Removed iNiRVoice hotkeys from $NIRI_EXTRA"
  fi
}

case "${1:-status}" in
  install|enable) install_binds ;;
  remove|disable) remove_binds ;;
  *) show_status ;;
esac
