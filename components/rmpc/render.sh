#!/usr/bin/env bash
# Writes ~/.config/inir/plugins/rmpc/theme.ron from the iNiR palette or current album art,
# then tells a running rmpc to reload it.
set -euo pipefail

command -v rmpc >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || { echo "rmpc theme: jq is not installed" >&2; exit 0; }

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PALETTE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/palette.json"
CACHE_PALETTE="${XDG_CACHE_HOME:-$HOME/.cache}/rmpc-cover-palette.json"
CAVA_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/cava/config"
OWN="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
OUT="$OWN/rmpc/theme.ron"
SETTINGS="$OWN/rmpc.json"

key() {
[[ -s "$SETTINGS" ]] || return 0
jq -r --arg k "$1" '.[$k] // empty' "$SETTINGS" 2>/dev/null || true
}

if [[ "$(key active)" == "off" ]]; then exit 0; fi

source_mode="$(key source)"
case "$source_mode" in inir|cover) ;; *) source_mode=inir ;; esac

if [[ "${1:-}" == "--on-song-change" && "$source_mode" != "cover" ]]; then
exit 0
fi

ACTIVE_PALETTE="$PALETTE"
TMP_PAL=""
cleanup() { [[ -n "$TMP_PAL" ]] && rm -f "$TMP_PAL"; }
trap cleanup EXIT

if [[ "$source_mode" == "cover" ]] && command -v python3 >/dev/null 2>&1; then
TMP_PAL="$(mktemp "${XDG_CACHE_HOME:-$HOME/.cache}/rmpc-pal.XXXXXX")"
if python3 "$HERE/cover_palette.py" cover "$PALETTE" "$CACHE_PALETTE" > "$TMP_PAL" 2>/dev/null && [[ -s "$TMP_PAL" ]]; then
ACTIVE_PALETTE="$TMP_PAL"
fi
fi

[[ -s "$ACTIVE_PALETTE" ]] || exit 0

shape="$(key cava)"
colormode=""
case "$shape" in solid|layers) colormode="$shape"; shape=spectrum ;; esac
case "$shape" in spectrum|mirror|top|dense|chunky|densemirror) ;; *) shape=spectrum ;; esac
[[ -n "$colormode" ]] || colormode="$(key color)"
case "$colormode" in gradient|solid|layers|rainbow|inir) ;; *) colormode=gradient ;; esac
progress="$(key progress)"
case "$progress" in plain|line|dots|rounded|pacman) ;; *) progress=plain ;; esac
dirs="$(key dirs)"
case "$dirs" in columns|tree) ;; *) dirs=columns ;; esac
symbols="$(key symbols)"
case "$symbols" in blocks|braille|shades) ;; *) symbols=blocks ;; esac
layout="$(key layout)"
case "$layout" in full|compact|wide|mini) ;; *) layout=full ;; esac
borders="$(key borders)"
case "$borders" in rounded|plain|double|thick) ;; *) borders=rounded ;; esac
selection="$(key selection)"
case "$selection" in filled|soft) ;; *) selection=filled ;; esac

case "$borders" in
plain)  BORD_SYM="Plain" ;;
double) BORD_SYM="Double" ;;
thick)  BORD_SYM="Thick" ;;
*)      BORD_SYM="Rounded" ;;
esac

c() { jq -r --arg k "$1" --arg d "$2" '.[$k] // $d' "$ACTIVE_PALETTE"; }
bg=$(c surface "#121316"); fg=$(c on_surface "#e3e2e6"); surf=$(c surface_container_high "#282a2f")
prim=$(c primary "#adc6ff"); onprim=$(c on_primary "#102f60"); sec=$(c secondary "#bfc6dc"); tert=$(c tertiary "#debcdf")
err=$(c error "#ffb4ab"); succ=$(c success "#a6d39a"); outv=$(c outline_variant "#44474f")

if [[ "$selection" == "soft" ]]; then
CURR_ITEM="$(printf '(fg: "%s", bg: "%s", modifiers: "Bold")' "$prim" "$surf")"
else
CURR_ITEM="$(printf '(fg: "%s", bg: "%s", modifiers: "Bold")' "$onprim" "$prim")"
fi

extra=""
case "$shape" in
mirror) extra="        orientation: Horizontal," ;;
top)    extra="        orientation: Top," ;;
dense)  extra="        bar_spacing: 0," ;;
densemirror) extra="        orientation: Horizontal,
        bar_spacing: 0," ;;
chunky) extra="        bar_width: 2," ;;
esac

build_inir_cava_color() {
local raw="" count=0 stops="" i=0 pct=0 hex=""
if command -v python3 >/dev/null 2>&1; then
raw="$(python3 "$HERE/cover_palette.py" cava "$CAVA_CONFIG" 2>/dev/null || true)"
fi
count="$(printf '%s' "$raw" | jq -r 'length // 0' 2>/dev/null || echo 0)"
if [[ "$count" -ge 2 ]]; then
while (( i < count )); do
pct=$(( i * 100 / (count - 1) ))
hex="$(printf '%s' "$raw" | jq -r ".[$i]")"
stops="$stops$(printf '\n            %d: "%s",' "$pct" "$hex")"
i=$(( i + 1 ))
done
printf '        bar_color: Gradient({%s\n        }),' "$stops"
return 0
elif [[ "$count" -eq 1 ]]; then
hex="$(printf '%s' "$raw" | jq -r '.[0]')"
printf '        bar_color: Single("%s"),' "$hex"
return 0
fi
return 1
}

color=""
case "$colormode" in
solid)  color="$(printf '        bar_color: Single("%s"),' "$prim")" ;;
layers) color="$(printf '        bar_color: Rows(["%s", "%s", "%s"]),' "$sec" "$prim" "$tert")" ;;
rainbow) color="$(printf '        bar_color: Gradient({\n            0: "#ff3b3b",\n            10: "#ff6b2c",\n            20: "#ff9f1c",\n            30: "#ffd23f",\n            40: "#ffe74c",\n            50: "#8be04c",\n            60: "#4cd964",\n            70: "#2fcfd0",\n            80: "#2f8bff",\n            90: "#6a5cff",\n            100: "#b266ff",\n        }),')" ;;
inir)
if ! color="$(build_inir_cava_color)"; then
color="$(printf '        bar_color: Gradient({\n            0: "%s",\n            50: "%s",\n            100: "%s",\n        }),' "$sec" "$prim" "$tert")"
fi
;;
*)      color="$(printf '        bar_color: Gradient({\n            0: "%s",\n            50: "%s",\n            100: "%s",\n        }),' "$sec" "$prim" "$tert")" ;;
esac

symlines=""
case "$symbols" in
braille) symlines="        bar_symbols: ['⡀', '⣀', '⣄', '⣤', '⣦', '⣶', '⣷', '⣿'],
        inverted_bar_symbols: ['⠁', '⠉', '⠋', '⠛', '⠟', '⠿', '⡿', '⣿']," ;;
shades)  symlines="        bar_symbols: ['░', '░', '▒', '▒', '▓', '▓', '█', '█'],
        inverted_bar_symbols: ['░', '░', '▒', '▒', '▓', '▓', '█', '█']," ;;
esac
CAVA="$(printf '    cava: (\n        bg_color: "%s",' "$bg")
${extra:+$extra
}${symlines:+$symlines
}$color
    ),"

PROG_TITLE="[(kind: Text(\" \")), (kind: Property(Status(Elapsed))), (kind: Text(\" / \")), (kind: Property(Status(Duration))), (kind: Group([(kind: Text(\" (\")), (kind: Property(Status(Bitrate))), (kind: Text(\" kbps)\"))])), (kind: Text(\" [\")), (kind: Property(Status(RepeatV2(on_label: \"R\", off_label: \"R\", on_style: (fg: \"$prim\", modifiers: \"Bold\"), off_style: (fg: \"$outv\", modifiers: \"Dim\"))))), (kind: Text(\" \")), (kind: Property(Status(RandomV2(on_label: \"z\", off_label: \"z\", on_style: (fg: \"$prim\", modifiers: \"Bold\"), off_style: (fg: \"$outv\", modifiers: \"Dim\"))))), (kind: Text(\" \")), (kind: Property(Status(ConsumeV2(on_label: \"c\", off_label: \"c\", oneshot_label: \"c\", on_style: (fg: \"$prim\", modifiers: \"Bold\"), off_style: (fg: \"$outv\", modifiers: \"Dim\"), oneshot_style: (fg: \"$tert\", modifiers: \"Bold\"))))), (kind: Text(\" \")), (kind: Property(Status(SingleV2(on_label: \"1\", off_label: \"1\", oneshot_label: \"1\", on_style: (fg: \"$prim\", modifiers: \"Bold\"), off_style: (fg: \"$outv\", modifiers: \"Dim\"), oneshot_style: (fg: \"$tert\", modifiers: \"Bold\"))))), (kind: Text(\"] \"))]"

LAYOUT=$(cat <<LAYOUT_END
layout: Split(
direction: Horizontal,
panes: [
(
size: "38",
pane: Split(
direction: Vertical,
panes: [
(size: "16", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(AlbumArt)),
(size: "5", borders: "ALL", border_symbols: $BORD_SYM, pane: Split(
direction: Vertical,
panes: [
(size: "1", pane: Component("title")),
(size: "1", pane: Component("artist_and_album")),
(size: "1", pane: Pane(Property(content: [(kind: Property(Status(QueueLength()))), (kind: Text(" songs / ")), (kind: Property(Status(QueueTimeTotal()))), (kind: Text(" total"))], align: Center))),
],
)),
(size: "100%", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Lyrics)),
],
),
),
(
size: "100%",
pane: Split(
direction: Vertical,
panes: [
(size: "3", borders: "ALL", border_symbols: $BORD_SYM, border_title: $PROG_TITLE, border_title_alignment: Left, pane: Pane(ProgressBar)),
(size: "1", pane: Pane(Tabs)),
(size: "100%", pane: Pane(TabContent)),
(size: "6", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Cava)),
],
),
),
],
),
LAYOUT_END
)

LAYOUT_COMPACT=$(cat <<LAYOUT_END
layout: Split(
direction: Horizontal,
panes: [
(
size: "24",
pane: Split(
direction: Vertical,
panes: [
(size: "12", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(AlbumArt)),
(size: "100%", borders: "ALL", border_symbols: $BORD_SYM, pane: Split(
direction: Vertical,
panes: [
(size: "1", pane: Component("title")),
(size: "1", pane: Component("artist_and_album")),
(size: "1", pane: Pane(Property(content: [(kind: Property(Status(QueueLength()))), (kind: Text(" songs / ")), (kind: Property(Status(QueueTimeTotal()))), (kind: Text(" total"))], align: Center))),
],
)),
],
),
),
(
size: "100%",
pane: Split(
direction: Vertical,
panes: [
(size: "5", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Cava)),
(size: "1", pane: Pane(Tabs)),
(
size: "100%",
pane: Split(
direction: Horizontal,
panes: [
(size: "20", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Lyrics)),
(size: "100%", pane: Pane(TabContent)),
],
),
),
(size: "3", borders: "ALL", border_symbols: $BORD_SYM, border_title: $PROG_TITLE, border_title_alignment: Left, pane: Pane(ProgressBar)),
],
),
),
],
),
LAYOUT_END
)

LAYOUT_WIDE=$(cat <<LAYOUT_END
layout: Split(
direction: Vertical,
panes: [
(
size: "100%",
pane: Split(
direction: Horizontal,
panes: [
(
size: "42",
pane: Split(
direction: Vertical,
panes: [
(size: "20", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(AlbumArt)),
(size: "100%", borders: "ALL", border_symbols: $BORD_SYM, pane: Split(
direction: Vertical,
panes: [
(size: "1", pane: Component("title")),
(size: "1", pane: Component("artist_and_album")),
(size: "1", pane: Pane(Property(content: [(kind: Property(Status(QueueLength()))), (kind: Text(" songs / ")), (kind: Property(Status(QueueTimeTotal()))), (kind: Text(" total"))], align: Center))),
],
)),
],
),
),
(
size: "100%",
pane: Split(
direction: Vertical,
panes: [
(size: "3", borders: "ALL", border_symbols: $BORD_SYM, border_title: $PROG_TITLE, border_title_alignment: Left, pane: Pane(ProgressBar)),
(size: "1", pane: Pane(Tabs)),
(size: "100%", pane: Pane(TabContent)),
],
),
),
(size: "38", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Lyrics)),
],
),
),
(size: "8", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Cava)),
],
),
LAYOUT_END
)

LAYOUT_MINI=$(cat <<LAYOUT_END
    layout: Split(
        direction: Horizontal,
        panes: [
            (size: "22", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(AlbumArt)),
            (
                size: "100%",
                pane: Split(
                    direction: Vertical,
                    panes: [
                        (size: "4", borders: "ALL", border_symbols: $BORD_SYM, pane: Split(
                            direction: Vertical,
                            panes: [
                                (size: "1", pane: Component("title")),
                                (size: "1", pane: Component("artist_and_album")),
                            ],
                        )),
                        (size: "3", borders: "ALL", border_symbols: $BORD_SYM, border_title: $PROG_TITLE, border_title_alignment: Left, pane: Pane(ProgressBar)),
                        (size: "100%", pane: Pane(TabContent)),
                        (size: "4", borders: "ALL", border_symbols: $BORD_SYM, pane: Pane(Cava)),
                    ],
                ),
            ),
        ],
    ),
LAYOUT_END
)

case "$layout" in
compact) LAYOUT="$LAYOUT_COMPACT" ;;
wide)    LAYOUT="$LAYOUT_WIDE" ;;
mini)    LAYOUT="$LAYOUT_MINI" ;;
esac

case "$progress" in
line)    pbsyms='["━", "━", "●", "─", "─"]' ;;
dots)    pbsyms='["●", "●", "●", "○", "○"]' ;;
rounded) pbsyms='["", "█", "█", "░", ""]' ;;
pacman)  pbsyms='[" ", " ", "ᗧ", "·", "ᗣ"]' ;;
*)       pbsyms='["█", "█", "█", " ", "█"]' ;;
esac
DIRBLOCK=""
if [[ "$dirs" == tree ]]; then
DIRBLOCK="$(printf '    browser_column_widths: [18, 32, 50],\n    symbols: (\n        song: "├─ 󰎆 ",\n        dir: " ",\n        playlist: "P",\n        marker: "M",\n        ellipsis: "...",\n        song_style: None,\n        dir_style: (fg: "%s"),\n        playlist_style: None,\n    ),' "$sec")"
fi

render_theme() {
cat <<EOF
#![enable(implicit_some)]
#![enable(unwrap_newtypes)]
#![enable(unwrap_variant_newtypes)]
(
background_color: "$bg",
text_color: "$fg",
header_background_color: "$bg",
modal_background_color: "$surf",
modal_backdrop: true,
preview_label_style: (fg: "$tert"),
preview_metadata_group_style: (fg: "$tert", modifiers: "Bold"),
highlighted_item_style: (fg: "$prim", modifiers: "Bold"),
current_item_style: $CURR_ITEM,
borders_style: (fg: "$outv"),
highlight_border_style: (fg: "$prim"),
level_styles: (
info: (fg: "$prim", bg: "$bg"),
warn: (fg: "$tert", bg: "$bg"),
error: (fg: "$err", bg: "$bg"),
debug: (fg: "$succ", bg: "$bg"),
trace: (fg: "$sec", bg: "$bg"),
),
progress_bar: (
symbols: $pbsyms,
track_style: (fg: "$outv"),
elapsed_style: (fg: "$prim"),
thumb_style: (fg: "$prim"),
use_track_when_empty: true,
),
scrollbar: (
symbols: ["│", "█", "▲", "▼"],
track_style: (fg: "$outv"),
ends_style: (fg: "$outv"),
thumb_style: (fg: "$prim"),
),
tab_bar: (
active_style: (fg: "$onprim", bg: "$prim", modifiers: "Bold"),
inactive_style: (fg: "$fg"),
),
$DIRBLOCK
$CAVA
$LAYOUT
)
EOF
}

mkdir -p "$(dirname "$OUT")"
tmp="$(mktemp "$OUT.XXXXXX")"
render_theme > "$tmp"
if [[ -f "$OUT" ]] && cmp -s "$tmp" "$OUT"; then
rm -f "$tmp"
exit 0
fi
chmod 644 "$tmp"
mv -f "$tmp" "$OUT"
if [[ -n "${PID:-}" ]]; then
timeout 5 rmpc remote --pid "$PID" set theme "$OUT" >/dev/null 2>&1 || timeout 5 rmpc remote set theme "$OUT" >/dev/null 2>&1 || true
else
timeout 5 rmpc remote set theme "$OUT" >/dev/null 2>&1 || true
fi
exit 0
