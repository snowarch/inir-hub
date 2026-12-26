# ANSi

ANSi is a desktop family for iNiR: the whole desktop as a terminal draws it.

## The idea

- **One grid.** Every surface sits on the same cells of one monospaced face: the status lines, the board, the menus,
  the lock screen, the widgets. Change the face or its size and the whole desktop follows.
- **Your terminal's colours.** The sixteen colours come from the wallpaper, the same ones your terminal gets. Or one
  ink, or the phosphor of an old tube.
- **One module, one pane.** The calendar, the mixer, the processes or a command of your own is the same pane wherever it
  opens: under its part of the status line, on the board, or on the desktop as a widget.
- **Words and drawings, no icons.** A part says its name; levels are gauges, histories are graphs, and pictures are
  written in half blocks, braille or letters until the pointer rests on them.
- **Keys first.** Each pane writes its own keys along its lower line. The pointer reaches everything too.

## Using it

Pick ANSi in the family switcher. Super opens the command line: write to find apps, windows, files, settings and
actions, or to give an order such as `timer 10m`. The board key at the start of the status line opens the board. Every part of the line opens its module with a
click, and its own menu with the other button.

On the board, the arrows move between panes, **Tab** and the numbers turn the page, and **e** starts arranging: split a
pane, change what it holds, swap two of them, resize, or add a page. The mouse does the same by dragging lines and titles.

`inir ansi toggle leader` puts everything under a letter: press it and it opens.

`inir ansi toggle NAME` opens any of it by name (`board`, `launcher`, `leader`, `power`, or a module such as
`calendar`), `inir ansi preset NAME` wears a look and `inir ansi list` prints every name.

## Making it yours

- **Looks**: fourteen to start from, each drawn as itself in Settings. Keep your own, let chance deal one, or copy yours as a
  line of text to give away.
- **Appearance**: the palette and accent, eight frames, five ways to write a title, the face and its size, gauges,
  graphs, figures, how pictures are written, glass, scan lines, the cursor and how surfaces open. Every colour of the
  palette takes one of your own, and so does what each thing is written in: lines, titles, gauges, graphs, the row in hand.
- **Each surface**: a frame, a line, a title, a ground and a thickness of its own for the bar, the dock, the board, the
  launcher, the menus, notifications and the rest. What you leave alone follows the look.
- **Status lines**: one or two, along the edge, floating or in separate blocks, with any part in any place and in any colour.
- **Wallpapers**: four ways to go through them. Slats that open, a map of the whole folder by colour, a tuner with a
  channel for each picture, or a list. **Ctrl+S** goes from one to the next.
- **Video wallpapers** are written in characters too, with the same rain, swell, stars and pointer lens over them.
- **Alt+Tab**: panes with the windows inside, a reel, a stack, icons, a list, a tree of the workspaces, the status line
  itself, nothing, or Niri's own. **S** goes from one to the next while it is open.
- **Dock**: the windows of an app under the pointer, in cells or as they are, as wide as you say.
- **Board**: your own pages and panes, and any command as a module with its own refresh.
- **Desktop**: right click › Arrange the desktop. Widgets, looks, both lines and the places of notifications and levels,
  moved by hand on the live desktop, with undo and cancel. A widget can show any module.

## Thanks

[Evoker Shell](https://github.com/Imperiumjervi/evoker-shell), by [Imperiumjervi](https://github.com/Imperiumjervi), drew a
whole Niri desktop in characters first, in pure Rust and 8.7 MB. ANSi took the hint and got carried away.

## License

GPL-3.0-only.
