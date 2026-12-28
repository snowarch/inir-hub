# ANSi

ANSi draws the whole desktop the way a terminal does: every surface stands on one grid of characters, in the sixteen
colours your terminal takes from the wallpaper. Everything here is set in **ANSi Settings**, which opens on
a Home of your own: your picture and your name in cells, the families with their turn on the switch shortcut, what your
desktop is made of, each line a way to its page, your computer, and your year a day at a time. **E** or a right click
arranges it: drop a pane in the middle of another to swap them or on its edge to stand beside it, find a module by
writing its name, undo with **U**, and keep the arrangements you like under **Layouts**. The board is arranged the same way.

<!-- preview shot=ansi-looks -->

## On your screen

- **Status lines**: one or two, along the edge, floating or in separate blocks. The workspaces, the window, the clock,
  what plays, the tray, the network, the levels and power are words and gauges. With several players a count goes round them. A click opens a part's module under it,
  the other button its menu, and the wheel changes what has a level. They can hide until the pointer reaches the edge, and
  their parts can stand in segments that point the way.
- **Command line**: **Super** opens it. Write to find apps, windows, modules, looks, settings and actions; the preview beside the
  list shows what is marked. It takes orders too: `timer 10m`, `todo buy milk`, `volume 40`, `brightness 60` or
  `ask` and a question for the assistant.
- **Board**: tiled panes over the desktop, on pages of your own. It opens from the start of the status line or with
  `inir ansi toggle board`.
- **Leader keys**: `inir ansi toggle leader` writes every module, action and look along the foot of the screen with a
  letter each. Press the letter. **Tab** goes from one set to the next.
- **Desktop**: every widget is drawn as a pane. Right click › **Arrange the desktop** places widgets, both lines,
  notifications and levels by hand, with undo and cancel.
- **Dock**: the apps you keep and the ones that are open, on the foot or a side of the screen: icons drawn in cells that
  clear under the pointer, the icons themselves, two letters or names, with or without a frame. Drag a kept app to move
  it. It shows on an empty workspace, always, or when the pointer reaches the edge. The pointer on an open app shows its
  windows: press one to go to it, **x** to close it.
- **Wallpaper**: your picture, GIF or video written the way the look writes its pictures, behind the overview too. Its
  cells can be finer or coarser, or it can stay as it is. Rain, a swell, stars or the music can move in it, and with
  **The pointer clears the wallpaper** the real picture shows around the pointer. Both start off. The motion rests under
  windows, on battery and in game mode.
- **Alt+Tab**: panes with the windows inside, a reel, a stack, the apps' icons, a list, a tree of the workspaces or a line
  in place of the status line. It can also draw nothing and step from window to window, or be Niri's own on Niri. While it
  is open **S** goes to the next style. **Settings › Window switcher** draws them all, with their size and what they dim.
- **Commands**: **Settings › Commands** finds everything the shell can do in plain words, tries it and puts it on a key.
- **Record**: **Super+Alt+R** records the whole screen with sound, and the same key stops it. The status line shows the time.
- **While you record the screen**: a strip with the time, the way to stop and what is heard. Drag it by its title, fold
  it to one word, or let it hide until the pointer comes. **Settings › Captures** has its quality, sound and folder.
- **What you connect**: headphones, a drive or a network say their name for a moment where the volume shows.
- **On-screen keyboard**: `inir osk toggle` opens it, drawn as a table. Drag it by its title to the head or the foot of the screen.
- **Apps**: terminals, GTK, Qt and the browsers wear the look's palette and accent.
- **Lock screen**: your wallpaper written in characters, or a scene (rain, fire, stars, a turning globe…), behind a
  login prompt. The login screen before the session can match it: **Settings › Power and lock › Login screen**.

## The board

The arrows move between panes, **Tab** and the numbers turn the page, **z** fills the board with one pane and **Escape**
closes it. Each pane writes its own keys along its lower line.

**e** starts arranging. Split a pane, choose what it holds, swap two by dragging one's title onto the other, drag a line
to resize, or add, name and delete pages. **c** gives a pane a colour of its own and **b** another border. A new page starts blank or
as one of the drawn templates. **Settings › Board** brings back the pages ANSi came with.

What a pane can hold:

- **Time**: clock, calendar, agenda, the day, the year, world clocks, timer, the sky (sun and moon).
- **Media**: what plays, lyrics, spectrum, sound.
- **This computer**: system, processes, disks, packages waiting for an update, the system journal, network, Bluetooth,
  VPN, power, controls, a summary of the machine, screen time, the iNiR version and what the next one brings.
- **Work**: windows, notifications, clipboard, tasks, notes, news, calculator, characters to copy, your shortcuts, the
  assistant.
- **And**: weather, wallpapers, the periodic table, a moving scene, and a snake to play.

The same module opens under its part of the status line, and any desktop widget can show any of them:
**Shows**, in the widget's options.

**Settings › Board › Your commands** turns any command into a module: a name, the command and how often it runs. Its
output keeps its colours.

## Wallpapers

**Ctrl+Alt+T** opens the picker. **Ctrl+S** goes from one style to the next, and **Settings › Wallpaper and
themes › Wallpaper picker** draws all four.

<!-- preview shot=ansi-wallpapers -->

- **Slats**: the pictures stand like the slats of a blind and the marked one opens. The whole screen shows it as your
  desktop would. The arrows, the wheel or a drag move along.
- **Map**: every picture of the folder at once, sorted by colour. The more you narrow the search, the larger they get.
  **Ctrl+O** puts them back in the order of the folder.
- **Tuner**: a television with a channel for each picture. Up and down change channel, a number tunes one, **Space** runs
  through them all. Left alone, only the picture stays.
- **List**: the folder beside the picture, in a small pane.

The line at the start says where you are, and finds the rest:

- **Write a word** and it looks in the folder and in every folder inside it, by picture or by folder name.
- **Write or paste a path** and it goes there: `~/Pictures/` lists what it holds, **Tab** completes it. The path of a
  picture goes to that picture.
- **Press a part of the path** to go to that folder. The last part opens the folders, and so does **Tab**.

At the top of every picker: **Folder**, **Favorites**, **Recent** and **Web**. **Ctrl+Tab** goes through them, **Ctrl+H**
goes to your favorites and **Ctrl+W** to the web, where a wall of pictures has their size, colors and tags beside it.
**Tab** goes through the ideas, **Ctrl+O** changes the order, and a color or a tag looks for more like it.

The folders show your favorites, the last ones worn, the usual places, the folders you pinned (**Ctrl+P**) and the ones
inside, each with how many pictures it holds. **Everything inside** puts them all together. The right arrow goes in and
the left one goes up.

**Enter** or a click on the marked picture wears it, and **Shift+Enter** wears it and stays. **Ctrl+F** keeps it with a
heart, **Ctrl+R** picks one by chance, **Ctrl+D** changes between dark and light, and **Ctrl+W** searches the web. The
keys written under each picker can be pressed with the mouse too.

## Looks

**Settings › Looks** draws fourteen to start from: Box, System monitor, Commander, Teletype, Tube, Prompt, Bulletin
board, Rain, Blueprint, Quiet, Editor, Newsprint, Darkroom and Arcade. Write a look's name in the command line to wear
it, or from a terminal, `inir ansi preset tube` wears one. Keep your own beside them, let chance deal one, or copy yours
as a line of text and paste someone else's.

**Settings › Appearance** changes each part of a look:

- **Colours**: your terminal's, one ink, the phosphor of an old tube (amber, green or ice), the red light of a darkroom,
  VGA, CGA, warm paper, or a ground and an ink of your own, with an accent to match. Over any of them, each colour takes
  one of yours, and so does what each thing is written in: lines, titles, big figures, gauges, graphs, the selected row.
- **Outlines and letters**: eight frames, the colour and thickness of every line and of the one in use, five ways to write a title, any typeface of one width on your computer, its size
  and the letter case.
- **Drawings**: gauges, graphs, clocks and big figures, and how pictures are written. Pictures show themselves whole
  while the pointer rests on them. Rain, swell, stars, sound and the pointer's lens go over pictures and videos alike.
- **Glass and motion**: how much shows through, scan lines, the cursor and how surfaces open.

**Settings › Each surface** gives the bar, the dock, the board, the panes, the launcher, the menus, the window switcher,
notifications, the levels, the power menu and the widgets a frame, colours and a ground of their own. In **Settings ›
Status lines**, **C** colours the part in hand.

## Keys

The keys reach everything. **Super+/** lists every shortcut of your desktop. In Settings the arrows move and change, **Enter** opens a list, **u** undoes one option,
**Tab** goes through the pages and **/** searches. The wheel turns the slider or the choice under the pointer. In lists **j** and **k** work too, and **/** filters.

## From a terminal

| Command | Does |
|---|---|
| `inir ansi toggle NAME` | Opens or closes `board`, `launcher`, `leader`, `power` or a module, such as `calendar` |
| `inir ansi page NUMBER` | Opens the board on a page |
| `inir ansi arrange` | Opens the board ready to arrange |
| `inir ansi preset NAME` | Wears a look: `box`, `monitor`, `commander`, `teletype`, `tube`, `prompt`, `board`, `rain`, `blueprint`, `quiet`, `editor`, `print`, `darkroom` or `arcade` |
| `inir ansi list` | Everything the other commands take, as JSON |
| `inir ansi close` | Closes what is open |

## Who got here first

[Evoker Shell](https://github.com/Imperiumjervi/evoker-shell), by [Imperiumjervi](https://github.com/Imperiumjervi), drew a whole
Niri desktop in characters before ANSi did, in pure Rust and under 9 MB. ANSi took the hint and got carried away. If you
want a desktop like this that weighs next to nothing, go there.
