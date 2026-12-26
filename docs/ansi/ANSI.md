# ANSi

ANSi draws the whole desktop the way a terminal does: every surface stands on one grid of characters, in the sixteen
colours your terminal takes from the wallpaper. Everything here is set in **ANSi Settings**.

<!-- preview shot=ansi-looks -->

## On your screen

- **Status lines**: one or two, along the edge, floating or in separate blocks. The workspaces, the window, the clock,
  what plays, the tray, the network, the levels and power are words and gauges. A click opens a part's module under it,
  the other button its menu, and the wheel changes what has a level. They can hide until the pointer reaches the edge, and
  their parts can stand in segments that point the way.
- **Command line**: **Super** opens it. Write to find apps, windows, modules, looks, settings and actions; the preview beside the
  list shows what is marked.
- **Board**: tiled panes over the desktop, on pages of your own. It opens from the start of the status line or with
  `inir ansi toggle board`.
- **Desktop**: every widget is drawn as a pane. Right click › **Arrange the desktop** places widgets, both lines,
  notifications and levels by hand, with undo and cancel.
- **Dock**: the apps you keep and the ones that are open, on the foot or a side of the screen: icons drawn in cells that
  clear under the pointer, the icons themselves, two letters or names, with or without a frame. Drag a kept app to move
  it. It shows on an empty workspace, always, or when the pointer reaches the edge.
- **Wallpaper**: your picture, GIF or video written the way the look writes its pictures, behind the overview too. Its
  cells can be finer or coarser, or it can stay as it is. Rain, a swell, stars or the music can move in it, and the
  pointer clears the picture around it. It rests under windows, on battery and in game mode.
- **Apps**: terminals, GTK, Qt and the browsers wear the look's palette and accent.
- **Lock screen**: your wallpaper written in characters, or a scene (rain, fire, stars, a turning globe…), behind a
  login prompt.

## The board

The arrows move between panes, **Tab** and the numbers turn the page, **z** fills the board with one pane and **Escape**
closes it. Each pane writes its own keys along its lower line.

**e** starts arranging. Split a pane, choose what it holds, swap two by dragging one's title onto the other, drag a line
to resize, or add, name and delete pages. **c** gives a pane a colour of its own and **b** another border. A new page starts blank or
as one of the drawn templates. **Settings › Board** brings back the pages ANSi came with.

The modules are the clock, calendar, agenda, weather, world clocks, media, lyrics, spectrum, sound, controls, network,
Bluetooth, battery, system, processes, windows, notifications, clipboard, wallpapers, tasks, notes, timer, news, screen
time, a summary of this computer, the sky (sun and moon), your shortcuts, the system journal, a moving scene and a snake
to play. The same module opens under its part of the status line, and any desktop widget can show any of them:
**Shows**, in the widget's options.

**Settings › Board › Your commands** turns any command into a module: a name, the command and how often it runs. Its
output keeps its colours.

## Looks

**Settings › Looks** draws ten to start from: Box, System monitor, Commander, Teletype, Tube, Prompt, Bulletin board,
Rain, Blueprint and Quiet. Write a look's name in the command line to wear it, or from a terminal,
`inir ansi preset tube` wears one. Keep your own beside them, let chance deal one, or copy yours as a line of text and
paste someone else's.

**Settings › Appearance** changes each part of a look: the palette and accent, the frame and its title, the typeface, its
size and the letter case, gauges, graphs and figures, how pictures are written, glass, scan lines, the cursor and how
surfaces open. Pictures show themselves whole while the pointer rests on them.

## Keys

The keys reach everything. In Settings the arrows move and change, **Enter** opens a list, **u** undoes one option,
**Tab** goes through the pages and **/** searches. In lists **j** and **k** work too, and **/** filters.

## From a terminal

| Command | Does |
|---|---|
| `inir ansi toggle NAME` | Opens or closes `board`, `launcher`, `power` or a module, such as `calendar` |
| `inir ansi page NUMBER` | Opens the board on a page |
| `inir ansi arrange` | Opens the board ready to arrange |
| `inir ansi preset NAME` | Wears `box`, `monitor`, `commander`, `teletype`, `tube`, `prompt`, `board`, `rain`, `blueprint` or `quiet` |
| `inir ansi close` | Closes what is open |
