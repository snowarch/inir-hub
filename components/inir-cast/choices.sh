#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json"
PLUGIN_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
PLUGIN_CFG="$PLUGIN_CFG_DIR/inir-cast.json"
APP_ID="inir-cast"
DESKTOP_ID="inir-plugin-inir-cast"

mkdir -p "$PLUGIN_CFG_DIR"
[[ -f "$PLUGIN_CFG" ]] || printf '{"windowed":false}\n' > "$PLUGIN_CFG"

has_bubble() {
  [[ -f "$CFG" ]] && jq -e --arg id "$APP_ID" '(.iris.bubbles.apps // []) | any(.appId == $id)' "$CFG" >/dev/null 2>&1
}

has_dock() {
  [[ -f "$CFG" ]] && jq -e --arg id "$APP_ID" --arg did "$DESKTOP_ID" '
    ((.dock.pinnedApps // []) | index($id) != null)
    or ((.apps.pinned // []) | (index($did) != null or index($id) != null))
  ' "$CFG" >/dev/null 2>&1
}

is_windowed() {
  jq -e '.windowed == true' "$PLUGIN_CFG" >/dev/null 2>&1
}

case "${1:-list}" in
  leave)
    if [[ -f "$CFG" ]]; then
      tmp="$(mktemp)"
      jq --arg id "$APP_ID" --arg did "$DESKTOP_ID" '
        if .iris.bubbles.apps then .iris.bubbles.apps |= map(select(.appId != $id)) else . end |
        if .dock.pinnedApps then .dock.pinnedApps |= map(select(. != $id)) else . end |
        if .apps.pinned then .apps.pinned |= map(select(. != $did and . != $id)) else . end
      ' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
    fi
    exit 0
    ;;
  toggle)
    choice="${2:-}"
    case "$choice" in
      bubble)
        if [[ -f "$CFG" ]]; then
          tmp="$(mktemp)"
          if has_bubble; then
            jq --arg id "$APP_ID" '.iris.bubbles.apps = ((.iris.bubbles.apps // []) | map(select(.appId != $id)))' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
          else
            jq --arg id "$APP_ID" '.iris.bubbles.apps = ((.iris.bubbles.apps // []) + [{"appId": $id, "place": "top-right", "fx": 0.5, "fy": 0.5}])' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
          fi
        fi
        ;;
      windowed)
        tmp="$(mktemp)"
        if is_windowed; then
          jq '.windowed = false' "$PLUGIN_CFG" > "$tmp" && mv "$tmp" "$PLUGIN_CFG"
        else
          jq '.windowed = true' "$PLUGIN_CFG" > "$tmp" && mv "$tmp" "$PLUGIN_CFG"
        fi
        ;;
      dock)
        if [[ -f "$CFG" ]]; then
          tmp="$(mktemp)"
          if has_dock; then
            jq --arg id "$APP_ID" --arg did "$DESKTOP_ID" '
              if .dock.pinnedApps then .dock.pinnedApps |= map(select(. != $id)) else . end |
              if .apps.pinned then .apps.pinned |= map(select(. != $did and . != $id)) else . end
            ' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
          else
            jq --arg id "$APP_ID" --arg did "$DESKTOP_ID" '
              .dock.pinnedApps = (((.dock.pinnedApps // []) | map(select(. != $id))) + [$id]) |
              .apps.pinned = (((.apps.pinned // []) | map(select(. != $did and . != $id))) + [$did])
            ' "$CFG" > "$tmp" && mv "$tmp" "$CFG"
          fi
        fi
        ;;
      open)
        nohup inir inir-cast open >/dev/null 2>&1 &
        ;;
    esac
    ;;
esac

bubble_on=false
has_bubble && bubble_on=true
windowed_on=false
is_windowed && windowed_on=true
dock_on=false
has_dock && dock_on=true

cat <<EOF
[
  {"id":"bubble","label":"iRiS bubble","on":$bubble_on,"lead":true,"note":"Show a quick iNiR Cast bubble in iRiS to open the panel with one click"},
  {"id":"windowed","label":"Floating window mode","on":$windowed_on},
  {"id":"dock","label":"Pin to Dock","on":$dock_on},
  {"id":"open","label":"Open panel now","on":false}
]
EOF
