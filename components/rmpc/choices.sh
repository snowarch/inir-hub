#!/usr/bin/env bash
# The plugin's part of its Hub page (plugin.json `choices`):
#   list          [{id, label, on, lead?, note?}]: switches for dynamic theme, album cover colours
#                 and song notifications, followed by organised appearance chips
#   toggle <id>   flips a switch or picks an appearance option and rewrites theme.ron
#   leave         run by the Hub before it removes the plugin: removes generated files
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OWN="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
SETTINGS="$OWN/rmpc.json"

LAYOUTS=(layout-full layout-compact layout-wide layout-mini)
SHAPES=(spectrum mirror top dense chunky densemirror)
COLORS=(gradient solid layers rainbow inir)
SYMBOLS=(blocks braille shades)
PROGRESS=(plain line dots rounded pacman)
DIRS=(columns tree)
BORDERS=(border-rounded border-plain border-double border-thick)
SELECTIONS=(sel-filled sel-soft)

read_key() {
[[ -s "$SETTINGS" ]] || return 0
if command -v jq >/dev/null 2>&1; then
jq -r --arg k "$1" '.[$k] // empty' "$SETTINGS" 2>/dev/null || true
else
sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([a-z-]*\)".*/\1/p' "$SETTINGS" 2>/dev/null | head -1 || true
  fi
}

cur() {
  local key="$1" def="$2" v x; shift 2
  v="$(read_key "$key")"
  for x in "$@"; do [[ "$x" == "$v" ]] && { printf '%s' "$v"; return; }; done
  printf '%s' "$def"
}
in_list() { local x t="$1"; shift; for x in "$@"; do [[ "$x" == "$t" ]] && return 0; done; return 1; }

load() {
  SH="$(cur cava spectrum "${SHAPES[@]}")"
  local legacy; legacy="$(read_key cava)"
  if [[ ( "$legacy" == solid || "$legacy" == layers ) && -z "$(read_key color)" ]]; then
    CO="$legacy"
  else
    CO="$(cur color gradient "${COLORS[@]}")"
  fi
  SY="$(cur symbols blocks "${SYMBOLS[@]}")"
  LA="$(cur layout full full compact wide mini)"
  PR="$(cur progress plain "${PROGRESS[@]}")"
  DI="$(cur dirs columns "${DIRS[@]}")"
  BO="$(cur borders rounded rounded plain double thick)"
  SE="$(cur selection filled filled soft)"
  NO="$(cur notify on on off)"
  AC="$(cur active on on off)"
  SO="$(cur source inir inir cover)"
}

save() {
  mkdir -p "$OWN"
  printf '{"cava": "%s", "color": "%s", "symbols": "%s", "layout": "%s", "progress": "%s", "dirs": "%s", "borders": "%s", "selection": "%s", "notify": "%s", "active": "%s", "source": "%s"}\n' \
    "$SH" "$CO" "$SY" "$LA" "$PR" "$DI" "$BO" "$SE" "$NO" "$AC" "$SO" > "$SETTINGS.tmp" && mv -f "$SETTINGS.tmp" "$SETTINGS"
  bash "$HERE/render.sh" || true
}

case "${1:-list}" in
  leave)
    rm -f "$OWN/rmpc/theme.ron" "$CACHE/rmpc-cover-palette.json"
    find "$CACHE" -maxdepth 1 -name 'rmpc-cover-*' -delete 2>/dev/null || true
    rmdir "$OWN/rmpc" 2>/dev/null || true
    exit 0
    ;;
  toggle)
    id="${2:-}"
    load
    if [[ "$id" == active ]]; then
      if [[ "$AC" == on ]]; then AC=off; else AC=on; fi
    elif [[ "$id" == cover ]]; then
      if [[ "$SO" == cover ]]; then SO=inir; else SO=cover; fi
    elif [[ "$id" == compact ]]; then
      if [[ "$LA" == compact ]]; then LA=full; else LA=compact; fi
    elif [[ "$id" == notify ]]; then
      if [[ "$NO" == on ]]; then NO=off; else NO=on; fi
    elif in_list "$id" "${LAYOUTS[@]}";    then LA="${id#layout-}"
    elif in_list "$id" "${SHAPES[@]}";     then SH="$id"
    elif in_list "$id" "${COLORS[@]}";     then CO="$id"
    elif in_list "$id" "${SYMBOLS[@]}";    then SY="$id"
    elif in_list "$id" "${PROGRESS[@]}";   then PR="$id"
    elif in_list "$id" "${DIRS[@]}";       then DI="$id"
    elif in_list "$id" "${BORDERS[@]}";    then BO="${id#border-}"
    elif in_list "$id" "${SELECTIONS[@]}"; then SE="${id#sel-}"
    else exit 2
    fi
    save
    ;;
esac

load
active=true; [[ "$AC" == off ]] && active=false
cover=false; [[ "$SO" == cover ]] && cover=true
notify=true; [[ "$NO" == off ]] && notify=false

printf '[{"id":"active","label":"Use the dynamic theme","on":%s,"lead":true,"note":"Off: rmpc keeps your own theme and this component writes nothing"}' "$active"
printf ',{"id":"cover","label":"Album cover colours","on":%s,"lead":true,"note":"On: adapts colours to the playing song cover (falls back to iNiR)"}' "$cover"
printf ',{"id":"notify","label":"Song notifications","on":%s,"lead":true,"note":"Needs the on-song-change hook from the README"}' "$notify"

chips() {
  local prefix="$1" now="$2" x on; shift 2
  for x in "$@"; do
    on=false; [[ "$x" == "$now" ]] && on=true
    printf ',{"id":"%s","label":"%s%s","on":%s}' "$x" "$prefix" "$x" "$on"
  done
}
prefixed_chips() {
  local id_prefix="$1" label_prefix="$2" now="$3" x on; shift 3
  for x in "$@"; do
    on=false; [[ "$x" == "$now" ]] && on=true
    printf ',{"id":"%s%s","label":"%s%s","on":%s}' "$id_prefix" "$x" "$label_prefix" "$x" "$on"
  done
}

prefixed_chips "layout-" "layout: " "$LA" full compact wide mini
chips "cava shape: " "$SH" "${SHAPES[@]}"
chips "cava colour: " "$CO" "${COLORS[@]}"
chips "cava symbols: " "$SY" "${SYMBOLS[@]}"
chips "progress: " "$PR" "${PROGRESS[@]}"
chips "directories: " "$DI" "${DIRS[@]}"
prefixed_chips "border-" "borders: " "$BO" rounded plain double thick
prefixed_chips "sel-" "selection: " "$SE" filled soft
printf ']\n'
