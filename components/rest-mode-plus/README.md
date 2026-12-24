# Rest Mode+

Does everything iNiR's idle screen can, but better!

![Rest Mode+ with music: bars cut out of a softened sunset, a round clock above and a glass player below](preview.webp)

**What is it?**\
A better looking and friendlier rest screen that matches iNiR's style.

**What do I get?**\
Two rest screens. Normally, a clear clock over your blurred wallpaper, like the ii-pixel SDDM theme. With music, a visualizer over a glass player, or the cover large beside the lyrics, with song, volume and brightness controls.

**Can I change when it opens?**\
Yes! Pick how long it waits, turn it off, or only let it open when you're not focused on a window.

**Will it interrupt my games?**\
No, it never opens over full screen apps.

**Anything else?**\
Lyrics, live wallpapers & more!

## Use it

1. Open **Rest Mode+** in your app launcher (or run `inir rest-mode-plus toggle`).
2. Press **Preview** to see it right away.
3. Pick how long it waits. That is all: any key, or a click beside the controls, brings your desktop back.

| Option | What it does |
|---|---|
| Look | New: the cover beside the lyrics, one glass player under the bars, round clocks. Classic: how it was before 1.3.0 |
| Rest screen time | How long to wait without music. 2 minutes at first |
| Don't open when focused on a window | It only opens on the empty desktop. Only for the time above |
| Rest screen time (when listening to music) | How long to wait while music plays. 30 seconds at first |
| Don't open when focused on a window (for music) | The same choice, only for the music time |
| Music from | Any music app, or only Spotify |
| While music plays, show | Bars or lyrics |

It never opens over a full screen app, in game mode, on the lock screen, or while a browser or video player plays. A
browser playing YouTube Music, Spotify or Apple Music counts as music; a YouTube video counts once lyrics are found
for it. Twitch, Kick and other video sites never do.

## Good to know

- It does not open? `inir rest-mode-plus status` says what it is waiting for.
- Open it with a key: `Mod+Shift+M { spawn "inir" "rest-mode-plus" "show"; }`
- Music apps are known by the name they announce (MPRIS), never by their package, so every build of Spotify works.
- iNiR has a simpler rest screen of its own (`idle.restTimeout`). Leave that one on **Never**.
- With lyrics, move the mouse for the controls: they come under the song's name and go away again.
- Scroll up on the volume to go past 100 %, up to 150 % or iNiR's own volume limit, whichever is lower. Dragging stops at 100 %.
- Scroll over the lyrics to read ahead or back. Five seconds after you stop, they go back to the line being sung.
- Slowed and sped up songs get lyrics too, at the song's speed: when the title (or album) says "slowed", "sped up",
  nightcore or daycore, the original's lyrics come from [LRCLIB](https://lrclib.net), and the speed from how much
  longer or shorter the song is than the original.
- With the Music Speed widget from the hub, the lyrics of a song on Spotify follow the speed you set there.
- Options are kept in `~/.config/inir/plugins/rest-mode-plus.json`.

## Known issues

- Lyrics may still show on instrumental versions of songs.
- Lyrics may not sync exactly: the swelling can be a word or two ahead of or behind the singer.
- On a slowed or sped up song the lyrics can drift a second or two by the end when the upload adds or cuts a part
  (a long reverb tail, a shorter intro).

Made with Claude, an AI model.
