# Zen Surface

The shell's own glass behind Zen Browser's windows, and Zen made see-through for it. Change the bar's glass, or the whole
panel family, and the pane behind the window changes with it, without a restart. Worn with every panel family, on Niri.

## In each panel family

| Family | As the bar | To choose instead | On the edge |
|---|---|---|---|
| Material | Liquid while the Liquid style is worn, else blur, in the surface's colour and as dense as the style's own glass | blur, glass, liquid | A hairline |
| iRiS | The glass its bodies are made of, in the worn Design's paper; blur where the bodies are flat | blur, glass, liquid | The light iRiS puts on its glass |
| Waffle | Its acrylic, or its liquid. Mica and Solid let nothing through, so Zen gets acrylic there | blur, glass, liquid | Its hairline and its light |
| NiHiL | The panel's material | smoke, frost, fluted, prism, glass, liquid, blur | NiHiL's own |

Each family remembers a choice of its own, and the options wear its letters, colours, switches and sliders. In Material and
Waffle the glass is made denser where text over a bright wallpaper would be hard to read. A family iNiR gets later, which this
component does not know, has Material's kind of glass in its own colours.

## Open it

- App launcher: **Zen Surface** opens its options, in a small window that floats: put it beside Zen while you try things. The glass itself is there as soon as Zen has a window.
- Niri keybind: `Mod+Shift+G { spawn "inir" "zen-surface" "flip"; }` turns the glass on and off.

## Options

Four pages: **Glass**, **Zen's window**, **Address bar** and **Extras**. The last two are there while Zen is see-through, and an
option that only counts once another is on shows up then.

### Glass

| Option | What it does |
|---|---|
| Glass behind Zen | Turns the glass on or off. Off, nothing is drawn |
| Material | As the bar, or another for these windows alone: [what the family offers](#in-each-panel-family). Kept for each family by itself |
| How dense | At 100 the glass is as dense as the bar's, but for liquid, whose lens holds back the light by itself and needs about half. Less shows more of the wallpaper |
| Wallpaper colour | At 0 the glass is as neutral as the bar's. Higher lets the wallpaper's colour in |
| Only the wallpaper shows through | On, the glass over other windows is the same as anywhere. Off, Niri blurs the windows under a floating Zen |

A setting that is not at its default has an arrow beside its name that takes it back there. **Everything back to the
defaults**, at the bottom, does it for all of them, and **Back to my settings** then brings yours back, whenever you like:
they are kept in the options file. The two switches, for the glass and for Zen, stay as they are.

## What Zen needs

Turn on **See-through Zen** under **Zen's window** and start Zen again. No Zen mod is needed: what Transparent Zen does is among
[the options](#how-zen-looks), and its settings are taken over the first time.

**Recommended: the [Zen Internet](https://addons.mozilla.org/en-US/firefox/addon/zen-internet/) extension.**
Websites paint a background of their own, which hides the glass. Zen Internet clears it on the sites it supports. Zen
Surface works without it; the glass then shows around the page and on pages without a background.

The glass is for Zen alone. Most other apps paint a solid background, and no glass behind them would be seen.

**Niri's own blur has to be off for tiled windows.** It is drawn over the desktop layer this glass is on, and covers it.
Turn off **Glass behind apps** in Settings, and take `background-effect { blur true; }` out of the window's own rule if
it has one. The options say so when they find the general one on.

### How Zen looks

Zen paints its window over the glass, and a pale mist under every page that has no background. The switch clears both. The
rest is yours to choose. Zen reads all of it when it starts: the options say so for as long as Zen
is open with the old look.

**Zen's window**

| Option | What it does |
|---|---|
| Colour over the glass | A thin colour and how dense it is. At 0, as it begins, Zen is as clear as the bar. Above that you choose which; empty is a neutral tone, light or dark |
| Under the page | See-through, darker, or Zen's mist as it was |
| Clear bookmarks and history · Clear Glance | The glass shows through Zen's side panel and through a page opened in Glance |
| Shadow around the page · Grey when not in use | Zen's own shadow and greying, both off to begin with |

**Address bar**, the one that opens over the page

| Option | What it does |
|---|---|
| On glass | The page is blurred right behind the bar, as strongly as behind the shell's own blurred glass and with less light, and stays as it is everywhere else. Where Zen opens the bar at the top instead of over the page, it is frosted. Off, it is Zen's own nearly solid bar |
| The page fades | The whole page steps back while the bar is open, as far as you set. Off to begin with |

**Extras**, all off to begin with

| Option | What it does |
|---|---|
| Picture behind Zen | A picture in place of the glass, always or in full screen only, with its opacity and blur |
| Logo on an empty tab | A picture in the middle of an empty tab: as it is, grey, or grey and turned round in a light scheme |
| Compact sidebar | In Zen's compact mode: over the page as in Zen, or see-through, and the page pushed aside or cut off there |
| Movement | Tabs that fade and grow in, a page that follows a swipe back or forward, one that grows a little while the address bar is open, and their pace |

A picture is a file on your disk or a web address. Zen fetches a web address itself, each time it needs it.

If the profile has settings of the Transparent Zen mod, turning the switch on for the first time takes them over, so the
window looks as you made it. The mod can then be turned off.

### What the Zen switch does

It writes to the profile Zen opens (`~/.config/zen` or `~/.zen`), and only there:

- a marked block at the end of `user.js` with four settings: `zen.widget.linux.transparency`,
  `browser.tabs.allow_transparent_browser`, `toolkit.legacyUserProfileCustomizations.stylesheets` and
  `zen.view.grey-out-inactive-windows`;
- one `@import` line at the top of `chrome/userChrome.css`, for the `zen.css` it makes of these options in
  the component's folder.

Your own lines in both files stay. Turned off, the import goes at once, and the block puts back the settings that were
otherwise before. Once Zen has started with those, the block goes too, the next time the shell starts. **Turn it off before
you remove the component.** If you forget, Zen stays half see-through with no glass behind it: install the component again
and turn the switch off, or delete the marked block from `user.js` and set the four settings back in `about:config`.
Flatpak's Zen cannot read the component's folder and is left alone.

## Over other windows, and while you drag

A floating window with nothing but the wallpaper behind it stands on the same glass as a tiled one. Over another window
the glass is hidden, and while the mouse drags a window Niri does not say where it is. Niri can help with both. Zen
Surface writes the rules for it; Niri takes them in once you add this line to `~/.config/niri/config.d/90-user-extra.kdl`
(the options have a button that copies it):

```kdl
include optional=true "~/.local/share/inir/plugins/zen-surface/niri.kdl"
```

Then **Only the wallpaper shows through** offers two ways:

- **On**, to begin with: the same glass as anywhere. The panes lie on Niri's background layer, just over the wallpaper, and Niri shows that
  layer through whatever is between (`background-effect { xray true; }`). Fluted keeps its ribs and liquid its lens, over
  any window. The windows behind are not seen at all: the glass has the wallpaper in it.
- **Off**. The windows behind are seen, blurred by Niri. Each material keeps what Niri can draw of it, its
  colours, grain and edge, not its ribs or lens. Niri calls this blur experimental, and it costs more than the glass does.

While you drag, both use Niri's blur, in the material's colours: with the first it is the wallpaper's, otherwise that
of the windows you pass. The glass itself is back when you let go.

Niri loads its config again each time a drag begins or ends, and with the second way each time a window comes to lie over
another. Zen Surface keeps iNiR's "Niri config reloaded" quiet for those; a config that fails to load is still reported.

## IPC

| Call | Does |
|---|---|
| `inir zen-surface toggle` · `close` | Opens or closes the options |
| `inir zen-surface flip` | Turns the glass on or off |
| `inir zen-surface zen` | Turns Zen Surface on or off; Zen shows it when it starts again |
| `inir zen-surface material <name>` | For the family worn now: `glass`, `liquid`, `blur`, in NiHiL also `smoke`, `frost`, `fluted`, `prism`, or `bar` to follow the bar |

## How it stays behind the window

Niri tells the shell where a window will be, not where it is on its way there. So an edge that moves out is there at
once, and an edge that moves in follows on the same kind of spring Niri uses.

## Limits

- **While windows move**, the pane is a few frames behind Niri. For about a fifth of a second a strip of glass can show
  in the gap beside the window, or behind a see-through neighbour. When a window grows, its new edge can be without glass
  for a frame.
- **Dragging the view with a touchpad** reports nothing until it ends: the pane catches up when you let go.
- **Centring a column** (`center-column`, Mod+C in iNiR) is not reported by Niri either: the pane can stand beside a tiled
  window until the view moves again.
- **In Niri's overview** the panes stay as they are, as long as iNiR blurs the wallpaper behind windows, which hides
  them everywhere but behind Zen. On an empty workspace a copy of the desktop hides them: the sharp wallpaper and a
  picture of its widgets, taken anew every five seconds. With that blur off, and for a window that reaches past the
  screen or partly lies where another workspace's Zen does, Niri's own glass takes the pane's place, in the material's
  colours but without ribs or lens. Without the include line the panes step aside there, and the windows show the
  wallpaper.
- **Liquid under Niri's glass**: while that is there, and while the mouse carries Zen, every blur Niri draws is as light
  as liquid's, for it has one strength for all.
- **Liquid** bends the wallpaper at the window's edge as on the bar. Its swell and the split of its colours are kept to what
  a panel has: grown with the window they would pull a detailed wallpaper apart.
- **While switching workspaces** the pane fades out or in, and for that moment it shows on both.
- **Without the line above**, a floating window over another shows that window, not the glass, and a window you drag has no
  glass until it lands. With it, Niri's blur takes about a tenth of a second to come.
- **While you drag**, there are no ribs and no lens.
- **A tiled Zen in the hand** is a quarter see-through: Niri does that to every tiled window it carries. Where iNiR blurs the
  wallpaper behind windows, the wallpaper stays blurred until it lands, so that nothing sharp stands behind the text.
- **Two windows of one app** with the same title cannot be told apart by a rule: Niri blurs behind both.
- **A wallpaper moved into Niri's backdrop** (`place-within-backdrop`, which iNiR does not do with its own) is not behind the
  panes any more: with the same glass, liquid and glass look as ever and the other five darker.
- **While the panel family changes** Zen stands without glass until the new family is up.
- **Bars and docks on opposite sides**: Niri tells how much both hold together, the family which side holds what. A bar of
  another program beside iNiR's can put the pane off by its height.
- **After a restart of the shell** with several windows side by side, a pane may wait for the next change of focus, until
  its place is certain.
- **Only Niri**, and layouts from its own config file.

## Files

Options: `~/.config/inir/plugins/zen-surface.json`. The rules for Niri are `niri.kdl` in the component's own folder.
With **See-through Zen** on, also `zen.css` there and the two files of Zen's named above. The widgets' pictures for the
overview lie in iNiR's cache folder, under `zen-surface/`. Nothing else is written; iNiR's and Niri's settings
are only read.
Once the component is removed, the glass goes with the next start of the shell. The rules go with it, and the line in
Niri's config then does nothing. The options file stays for the next time.
