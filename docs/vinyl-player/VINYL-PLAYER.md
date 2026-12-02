# Vinyl Player

A player card for Material (`ii`) and iRiS, in the top-left corner of the focused screen (bottom-left under iRiS). The cover spins as a record, the
music moves the spectrum around it and the wave on the seek bar, and under the player you have synced lyrics or the
EasyEffects equalizer. It plays nothing itself: it follows whatever player the shell sees (Spotify, a browser, mpv,
YT Music). Under iRiS it lies on iRiS's own glass or plate. Not offered in Waffle.

## Open it

- App launcher: **Vinyl Player**.
- Niri keybind: `Mod+Shift+Q { spawn "inir" "vinyl-player" "toggle"; }`. iNiR's default binds use `Mod+Shift+Q` for
  the session screen: change or remove that line in `~/.config/niri/config.d/70-binds.kdl` first.
- A click anywhere off the card, or Esc, closes it. Space plays or pauses.

## What it shows

| Part | What it does |
|---|---|
| The record | The cover over the whole disc with a vinyl centre, spinning while the track plays, a halo and a ring of spectrum bars that move with the bass |
| Track | Title, artist and the player it comes from |
| Seek bar | Click or drag to seek. The knob uncovers a wave of the music: the bass at the start, the highs near the end |
| Controls | Previous, play or pause, next, on quiet plates; the icon lights up under the pointer |
| Switch | **Equalizer** or **Lyrics**; the accent block slides to the one you pick |
| Lyrics | Synced lyrics from the shell's lyrics service, the current line in the accent colour. Click a line to jump to it (when the player can seek) |
| Equalizer | The ten bands of the EasyEffects output equalizer and eight presets |
| Background | Soft lights in the theme's colours drift behind the content and brighten on the bass |

## The equalizer

- Drag a band, scroll over it for half a decibel, double-click to reset it to 0.
- A preset (Flat, Bass, Treble, Vocal, Pop, Rock, Jazz, Classic) moves the knobs across in a wave.
- It needs EasyEffects running with an Equalizer on its output. The card says what is missing and, when the
  equalizer has another number of bands, offers **Make it 10 bands**.

## IPC

| Command | Does |
|---|---|
| `inir vinyl-player toggle` | Open or close the card |
| `inir vinyl-player open` / `close` | Open or close it |
| `inir vinyl-player lyrics` | Open it on the lyrics |
| `inir vinyl-player equalizer` | Open it on the equalizer |

## Needs

- `cava` for the spectrum and the seek bar wave (the shell already uses it).
- EasyEffects for the equalizer.

## Looks

Every colour, corner and font comes from the Material theme and its global style, the way the sidebars wear it:
glass over the blurred wallpaper in aurora and angel (with angel's offset shadow), zzz's chrome plate, regalia's plate,
editorial's paper, inir's flat layer with mono type, and the layer colour in material, cards and cookie; light and
dark alike. Styles with hard shapes (inir, zzz, angel, regalia, editorial) keep small corners where the rounder ones
draw pills.

When it opens, the parts come in one after another and the equalizer bands rise from the bottom. Nothing runs while
the card is closed; while it is open, the lights move twenty times a second and the spectrum only while music plays.

The design is inspired by the music popup of [Serpantinum](https://github.com/ilyamiro/serpantinum); the code is
written from scratch for iNiR.
