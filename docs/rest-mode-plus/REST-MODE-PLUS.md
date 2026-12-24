# Rest Mode+

Does everything iNiR's idle screen can, but better!

![The desktop fades into Rest Mode+: bars move with the music over a live wallpaper, then the cover and the lyrics take their place](demo.webp)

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

## Get started

1. Install **Rest Mode+** from the Hub.
2. Open **Rest Mode+** in your app launcher.
3. Press **Preview** to see it right away, and pick how long it should wait.

That is all. Any key, or a click beside the controls, brings your desktop back.

## What you get

### Your music, across the whole screen

The bars are windows: through them you see your sharp wallpaper, live wallpapers included.

![Bars cut out of a softened sunset, with a round clock above and a glass player below](shots/bars.webp)

The glass player at the bottom pauses and skips, and you can drag its bar to any point of the song. Under it are the
**volume** and the **brightness**. Scroll up on the volume to go past 100 %, up to 150 % (or iNiR's own volume limit, if
that is lower); the slider stays full and the number shows how far.

### Lyrics that sing along

Press the last button on the player to swap the bars for the cover and the lyrics. Move the mouse and the controls come
under the song's name; leave it still and they go again. The lyrics fill in word by word as the song is sung,
and each word swells letter by letter: a word the singer holds swells slower, and keeps going until it ends even
when the next line has come. Backing vocals (the words in brackets) sing along in a smaller row under the line. A
pause of two seconds or more shows three breathing dots. Scroll to read ahead or back; five seconds after you stop,
the lyrics return to the line being sung. Click a line to play the song from there. No lyrics for a song? The cover
moves to the middle until the next one.

Slowed and sped up songs sing along too, on Spotify, YouTube or Apple Music. When a song's title (or album) says
"slowed", "sped up", nightcore or daycore, Rest Mode+ finds the original's lyrics on [LRCLIB](https://lrclib.net) and
plays them at the song's speed: a slowed copy that lasts 4:22 of a 3:30 song runs at 0.8×, and so do its lyrics.

With the Music Speed widget from the hub, the lyrics of a song on Spotify follow the speed you set there.

![The cover with its controls on the left, the lyrics on the right, the current line filling in](shots/lyrics.webp)

### A calm clock without music

![A big clock with the date under it](shots/clock.webp)

## Make it yours

![The settings of Rest Mode+](shots/settings.webp)

| Option | What it does |
|---|---|
| **Look** | New, as in the pictures here. Classic: how it was before 1.3.0, with the lyrics in the middle and three cards at the bottom |
| **Rest screen time** | How long to wait without music. 2 minutes at first |
| **Rest screen time (when listening to music)** | How long to wait while music plays. 30 seconds at first |
| **Don't open when focused on a window** | On: it only opens on the empty desktop. Off: it opens over your windows too. Each time has its own |
| **Music from** | Any music app, or only Spotify |
| **While music plays, show** | Bars or lyrics |

## Good to know

- It never opens over a full screen app, so your games and films are safe. Game mode keeps it away too.
- It stays away while a browser or a video player is playing, unless the browser plays YouTube Music, Spotify or
  Apple Music: that counts as music. A YouTube video counts as music once lyrics are found for it, so a video without
  lyrics doesn't open it. Twitch, Kick and other video sites never count as music.
- It works with every version of Spotify (your distribution's package, `spotify-launcher`, Flatpak, Snap) and other music
  apps that show up in iNiR's media controls.
- iNiR has a simpler rest screen of its own. Leave that one on **Never**, so only one opens.

## Known issues

- Lyrics may still show on instrumental versions of songs.
- Lyrics may not sync exactly: the swelling can be a word or two ahead of or behind the singer.
- On a slowed or sped up song the lyrics can drift a second or two by the end when the upload adds or cuts a part
  (a long reverb tail, a shorter intro).

## It does not open?

Run `inir rest-mode-plus status` in a terminal. It tells you what it is waiting for, like `you are in a window`.

## For your keybinds

| Command | What it does |
|---|---|
| `inir rest-mode-plus show` | Opens it now |
| `inir rest-mode-plus hide` | Closes it |
| `inir rest-mode-plus toggle` | Opens or closes its settings |

In Niri: `Mod+Shift+M { spawn "inir" "rest-mode-plus" "show"; }`

Made with Claude, an AI model. The wallpaper in the pictures was drawn for this page, and the song in them is made up.
