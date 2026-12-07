# Rmpc

A theme for the [rmpc](https://github.com/mierak/rmpc) music player that follows your iNiR colours or adapts live to the playing song cover.

It brings four layouts, starting from a balanced view made for small screens (tested at 130x32 characters):

```
+-------------+--------------------------+
| album art   | progress + time [R z c 1]|
+-------------+--------------------------+
| title       | tabs                     |
| artist      | queue / directories ...  |
| queue time  |                          |
+-------------+                          |
| lyrics      +--------------------------+
|             | cava                     |
+-------------+--------------------------+
```

This component only writes its own theme file. It never touches your MPD, your rmpc config or your services: the one-time setup below is yours to do, and each step is optional except the first two.

## What it needs

- iNiR and [rmpc](https://github.com/mierak/rmpc) 0.11 or newer
- `jq` (the theme is built from the active palette)
- `ffmpeg` (optional, only needed if you turn on **Album cover colours**; falls back to iNiR colours when missing)
- `cava` for the visualiser, and an MPD that can feed it (step 3)

## Install

```
inir hub install rmpc
```

It writes `~/.config/inir/plugins/rmpc/theme.ron` on the next theme change. To get it now, change the wallpaper, or run:

```
bash ~/.config/quickshell/inir/scripts/colors/apply-targets.sh rmpc
```

## Set it up (once)

No `config.ron` yet? rmpc runs with its defaults until you create one: `rmpc config > ~/.config/rmpc/config.ron` writes the default file for you to edit, and the steps below start from it.

### 1. Link the theme into rmpc

```
mkdir -p ~/.config/rmpc/themes
ln -sfn ~/.config/inir/plugins/rmpc/theme.ron ~/.config/rmpc/themes/inir.ron
```

In `~/.config/rmpc/config.ron`:

```ron
theme: "inir",
```

### 2. Free the panes the layout uses

rmpc refuses a pane that is in both the layout and a tab. The layout holds `AlbumArt` and `Lyrics`, so in `config.ron` replace the default `Queue` tab with this one (leave the other tabs as they are):

```ron
(
name: "Queue",
pane: Split(
direction: Vertical,
panes: [
(size: "3", borders: "ALL", border_symbols: Inherited(parent: Rounded, bottom_left: "├", bottom_right: "┤",), pane: Pane(QueueHeader())),
(size: "100%", borders: "LEFT | RIGHT | BOTTOM", border_symbols: Rounded, pane: Pane(Queue)),
],
),
),
```

### 3. The cava visualiser

rmpc runs its own cava, fed by an MPD output of type `fifo`. This does not touch iNiR's cava config. Add the output to your `mpd.conf` (keep your existing outputs), replacing `1000` with your user id (`id -u`):

```
audio_output {
type    "fifo"
name    "rmpc-cava"
path    "/run/user/1000/mpd.fifo"
format  "44100:16:2"
}
```

Restart MPD, then tell rmpc where to read, in `config.ron`:

```ron
cava: (
framerate: 60,
input: (method: Fifo, source: "/run/user/1000/mpd.fifo", sample_rate: 44100, channels: 2),
),
```

Without this, the cava pane stays empty; the rest of the layout works.

### 4. Synced lyrics (optional)

The lyrics pane shows `.lrc` files. Point rmpc at a folder in `config.ron`:

```ron
lyrics_dir: Some("/home/you/.local/share/rmpc/lyrics"),
```

The file for `Artist/Album/song.flac` is `<lyrics_dir>/Artist/Album/song.lrc`. rmpc's guide on [`on_song_change`](https://mierak.github.io/rmpc/next/guides/on_song_change) shows how to download them automatically while you listen.

### 5. Show what MPD plays in iNiR's media widgets (optional)

MPD does not speak MPRIS by itself. Install a bridge such as `mpd-mpris` and run it with your session (the package ships a systemd user unit; follow your distro's notes for it).

iNiR's media widgets and the `inir mpris` actions then see MPD like any other player.

### 6. Play from YouTube with yt-dlp (optional)

rmpc can add songs from YouTube:

```
rmpc addyt <url>
rmpc searchyt <search terms>
```

It needs `yt-dlp` and `ffmpeg` on your PATH (and `python3`), and a folder to keep what it downloads, in `config.ron`:

```ron
cache_dir: Some("/home/you/.cache/rmpc"),
```

Run `rmpc debuginfo` and read the "Youtube playback" section: it lists what is installed and what is missing (for example `python-mutagen`).

What to expect, from trying it: it takes regular YouTube links only (YouTube Music links are not accepted), and it brings no lyrics. If you want a music library to live with, pick a provider you are comfortable with: it will give you better files and tags than this. Only download what you have the right to.

### 7. A keybind to pause (optional)

In your Niri config (`inir` itself speaks MPRIS, but rmpc's own command works with plain MPD):

```kdl
Mod+Shift+P { spawn "rmpc" "togglepause"; }
```

## Colour source & notification switches

The switches at the top of rmpc's page in the Hub control how and when the theme updates:

- **Use the dynamic theme:** while on, this component writes `theme.ron` and tells a running rmpc to reload it. Turn it off to stop writing and let rmpc keep whatever theme your `config.ron` names.
- **Album cover colours:** when on, colours are sampled from the currently playing album cover (with WCAG contrast checks so text stays readable, falling back to your iNiR palette when a track has no cover). When off, colours follow your iNiR wallpaper palette.
- **Song notifications:** saves `"notify": "on"` or `"off"` in `~/.config/inir/plugins/rmpc.json` for your `on_song_change` hook.

## Appearance options

Pick how each part looks under **Appearance** on rmpc's page in the Hub. All choices are saved in `~/.config/inir/plugins/rmpc.json`:

- **Layout:** `full` (default), `compact` (for smaller terminals around 80x24 to 110x28), `wide` (three columns with a larger cover, dedicated lyrics column and a taller cava bar at the bottom) and `mini` (floating compact view with cover, song info, progress bar, active tab and cava, hiding the tab bar and lyrics; switch tabs with `1` to `7` or `Tab`).
- **Cava shape:** `spectrum` (bars from the bottom, default), `mirror` (from the centre), `top` (hanging from the top), `dense` (no gap between bars), `chunky` (wider bars) and `densemirror` (no gaps, from the centre).
- **Cava colour:** `gradient` (default), `solid` (one colour), `layers` (a colour band per row), `rainbow` (eleven fixed steps from red to purple) and `inir` (reads iNiR's managed cava gradient from `~/.config/cava/config`, falling back to your iNiR palette).
- **Cava symbols:** `blocks` (default), `braille` and `shades`. Braille and shades need a font that has those glyphs, and with `top` and mirrored shapes rmpc warns that non-default symbols can look wrong.
- **Progress bar:** `plain` (default), `line`, `dots`, `rounded` and `pacman`. `rounded` uses round caps that need a Nerd Font. The top border shows elapsed time, bitrate and `[R z c 1]` playback mode indicators (`Repeat`, `Random`, `Consume`, `Single`).
- **Directories:** `columns` (default) or `tree` (folder and branch symbols `├─` on entries and a wider preview column; needs a Nerd Font).
- **Borders:** `rounded` (default), `plain`, `double` and `thick`.
- **Selection:** `filled` (accent background on the active row, default) or `soft` (elevated surface background with primary text).

## Hook script for cover colours, notifications and lyrics (optional)

Because this component runs no background daemon, rmpc's `on_song_change` hook is what triggers live updates when a new song starts. A hook script can refresh **Album cover colours**, attach the extracted album cover to desktop notifications (when **Song notifications** is on) and fetch missing `.lrc` lyrics:

```bash
#!/usr/bin/env bash
# rmpc gives the hook ARTIST, ALBUM, TITLE, FILE, DURATION and PID
PLUGIN_DATA="${XDG_DATA_HOME:-$HOME/.local/share}/inir/plugins/rmpc"
PLUGIN_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/rmpc"

# 1. Refresh theme when Album cover colours is enabled (no-op otherwise)
if [[ -f "$PLUGIN_DATA/render.sh" ]]; then
bash "$PLUGIN_DATA/render.sh" --on-song-change >/dev/null 2>&1 || true
fi

# 2. Send a desktop notification with album art unless Song notifications is turned off
if ! grep -qs '"notify"[[:space:]]*:[[:space:]]*"off"' "$PLUGIN_CFG/rmpc.json" 2>/dev/null; then
mkdir -p "$CACHE"
find "$CACHE" -maxdepth 1 -name "cover-*" -mmin +10 -delete 2>/dev/null || true
cover="$CACHE/cover-$(date +%s)-$$"
icon=audio-x-generic
if timeout 5 rmpc albumart -o "$cover" >/dev/null 2>&1 && [[ -s "$cover" ]]; then
icon="$cover"
else
rm -f "$cover"
fi
notify-send -a rmpc -t 4000 -i "$icon" "${TITLE:-Unknown}" "${ARTIST:-}${ALBUM:+ - $ALBUM}"
fi
```

In `config.ron`:

```ron
on_song_change: ["/home/you/.config/rmpc/on-song-change"],
```

To also download synced lyrics automatically in the same script, follow rmpc's official [`on_song_change` guide](https://mierak.github.io/rmpc/next/guides/on_song_change) (which queries LRCLIB with `curl` and `jq` and triggers `rmpc remote --pid "$PID" indexlrc`). Notifications arrive through the shell's service, so its Do Not Disturb mode silences them too.

## What it does to your system

- Writes `~/.config/inir/plugins/rmpc/theme.ron`, `~/.config/inir/plugins/rmpc.json` and, when **Album cover colours** is used, `~/.cache/rmpc-cover-palette.json`; it tells a running rmpc to reload the theme (`rmpc remote set theme`).
- Needs the `process` permission (it runs small scripts on palette or choice changes) and `files` (it writes its own theme and cache files).
- Does not use the network.

## Remove

```
inir hub remove rmpc
rm ~/.config/rmpc/themes/inir.ron
```

and set `theme: None,` in `config.ron`. Your MPD and rmpc settings stay as you left them.
