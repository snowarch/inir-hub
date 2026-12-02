# Vinyl Player

A player card for Material (`ii`) and iRiS: in the top-left corner of the focused screen under Material, in the
bottom-left one under iRiS. It plays nothing itself: it follows
whatever player the shell sees (Spotify, a browser, mpv, YT Music).

- the cover fills a spinning record with a vinyl centre, ringed by spectrum bars and a halo that move with the bass (cava);
- the seek bar: the knob uncovers a wave of the music, the bass at the start and the highs near the end;
- title, artist and the player it comes from; previous / play-pause / next on quiet plates;
- a segmented switch under the player: **Lyrics** or **Equalizer**;
- synced lyrics from the shell's own lyrics service, the current line in the accent; click a line to jump there;
- the EasyEffects output equalizer right in the card: ten bands (drag, scroll, double-click to reset) and eight presets
  that sweep the knobs across in a wave;
- soft lights drifting behind the content, knobs and record glowing on the bass, a cascading reveal when it opens;
- a click anywhere off the card, or Esc, closes it; Space plays or pauses.

Under Material every colour, corner and font comes from the theme and its global style (material, cards, aurora, inir,
angel, regalia, zzz, cookie, editorial), light or dark, the way the sidebars wear it. Under iRiS the card lies on
iRiS's own body and opens the way its panels do: glass over the wallpaper or the plain plate, as iRiS's glass is set,
with iRiS's corners and ink. It is not offered in Waffle. Nothing runs while the card is closed.

Open it from the app launcher (**Vinyl Player**), or bind a key:

```kdl
Mod+Shift+Q { spawn "inir" "vinyl-player" "toggle"; }
```

iNiR's default binds already use `Mod+Shift+Q` for the session screen: change or remove that line in
`~/.config/niri/config.d/70-binds.kdl` first.

IPC: `inir vinyl-player toggle | open | close | lyrics | equalizer`.

Needs `cava` for the spectrum and the wave (the shell already uses it) and EasyEffects for the equalizer.

Design inspired by the music popup of [Serpantinum](https://github.com/ilyamiro/serpantinum); the code is written
from scratch for iNiR (no Serpantinum code is included).
