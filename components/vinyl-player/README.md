# Vinyl Player

A compact player card for all five official iNiR families (**Material**, **iRiS**, **Waffle**, **NiHiL**, and **ANSi**).
It plays nothing itself: it follows whatever player the shell sees (Spotify, a browser, mpv, YT Music).

- choose between five persisted deck visuals: spinning **Vinyl** turntable with articulated tonearm (default), iridescent **CD**, retro twin-reel **Cassette**, translucent sliding-shutter **MiniDisc**, or **Studio Reel-to-Reel** open tape deck with twin analog VU meters;
- the seek bar: the knob uncovers a wave of the music, the bass at the start and the highs near the end;
- title, artist and the player it comes from; previous / play-pause / next on quiet plates;
- a segmented switch under the player: **Lyrics** or **Equalizer**;
- synced lyrics from the shell's own lyrics service, the current line in the accent; scroll freely or click a line to jump there;
- the EasyEffects output equalizer right in the card: ten bands (drag, scroll, double-click to reset) and eight presets
  that sweep the knobs across in a wave;
- soft lights drifting behind the content, knobs and record glowing on the bass, a cascading reveal when it opens;
- a click anywhere off the card or `Esc` closes it; `Space` plays or pauses (including YT Music); `Left`/`Right` seek ±5 s.

## Families

- **Material (`ii`):** top-left card wearing every global style (`material`, `cards`, `aurora`, `inir`, `angel`, `regalia`, `zzz`, `cookie`, `editorial`, `shadow`), light or dark.
- **iRiS:** bottom-left card on `IrisMorphSurface` (glass or plate, iRiS corners and ink).
- **Waffle:** Fluent flyout built with `Lattice` tokens (`qs.modules.waffle.looks`), anchored clear of the taskbar.
- **NiHiL:** bottom-left glass/solid surface built with `FamilyStyle` tokens and compositor blur.
- **ANSi:** crisp monospace terminal deck honoring `FamilyStyle` and `ansi.look.*` (`frame`, `stroke`, `letterCase`, `blur`), with square controls, Unicode block seek/EQ bars, and soft drifting lights matching the terminal palette.

Nothing runs while the card is closed.

Open it from the app launcher (**Vinyl Player**), or bind a key in `~/.config/niri/config.d/90-user-extra.kdl`:

```kdl
Mod+M repeat=false { spawn "inir" "vinyl-player" "toggle"; }
```

IPC: `inir vinyl-player toggle | open | close | lyrics | equalizer | position <pos> | style <vinyl|cd|cassette|minidisc|reel|next>`.
Positions (`auto` family default, `top-left`, `top-center`, `top-right`, `center`, `bottom-left`, `bottom-center`, `bottom-right`, `next`) and deck styles (`vinyl`, `cd`, `cassette`, `minidisc`, `reel`) can also be switched directly from the inline buttons on the card (right-click cycles) and persist across sessions.

Needs `cava` for the spectrum and the wave (the shell already uses it) and EasyEffects for the equalizer.

Includes translations for English (`en_US`), Spanish (`es_419`), Russian (`ru_RU`), Portuguese (`pt_BR`), French (`fr_FR`),
German (`de_DE`), Italian (`it_IT`), Japanese (`ja_JP`), Korean (`ko_KR`), Simplified Chinese (`zh_CN`), Ukrainian (`uk_UA`),
and Turkish (`tr_TR`).

Design inspired by the music popup of [Serpantinum](https://github.com/ilyamiro/serpantinum); the code is written
from scratch for iNiR (no Serpantinum code is included).
