# NiHiL

NiHiL is a desktop family for iNiR. Its idea is one sheet of glass in front of the wallpaper, lit by one light.

## The idea

- **Glass, never boxes.** Every surface is a pane over the wallpaper: the bar, the dashboard, the dock, the popups. A
  place in a pane is pressed into it, never drawn as a box on top. You set how clear the glass is, its blur and its
  material, and every pane follows.
- **One light.** The mark is a dark disc with light caught along its lower edge. The same light crosses the page
  banners and what stands behind the overview, and it rises from the lower edge of what is on. On a dark sheet it shines;
  on a light one it tints the paper with its colour.
- **One accent.** What is chosen wears the accent, and nothing else does. It comes from the wallpaper or from a swatch
  you pick, or a custom colour you choose from the colour picker (including a screen sample).
- **One dashboard, or individual panels.** Apps, Control, Today, Media, Focus, Clipboard, Wallpapers and Calculator share the same
  services and controls. Alt and a number switch pages in the dashboard. Individual panels open beside their bar keys.
- **The compositor moves the windows.** The overview is Niri's or Umbriel's own, so the windows in it are live. NiHiL
  dresses it: the search line, the dash, the workspace list and what stands behind it.
- **Keys reach everything.** Each control shows a ring when the keys reach it. The arrows walk a page, Space or Enter
  acts, Delete lets go of an item, Escape goes one step back and Ctrl+F searches.
- **Sharp at any scale.** Glyphs and edges land on whole pixels, in light and dark, in every language.

## Using it

Pick NiHiL in the family switcher. Click NiHiL's mark on the bar to open the dashboard, or click the clock, the status or
the power key to open their own pages. Press Super to open the overview and type to search apps, windows and files;
Super+Space opens the launcher.
Write a sum there (`12*8`, `3 USD to EUR`) and its answer comes first; Enter copies it. The Calculator page has a key pad,
takes the keyboard and keeps what you worked out. It needs `qalc`, from the package libqalculate.

## Individual panels

In **Settings → Bar → On the bar → Panel mode**, select **Individual panels**. Network, Bluetooth (when available),
sound and battery (when available) open their own compact glass panes. Every page opens as large as what it holds,
without the dashboard sidebar or a desktop dim, and stacks its parts in one column. Focus, Clipboard, Wallpapers and
Calculator can also be placed on the bar.
A second click, Escape or clicking outside closes the pane. The NiHiL mark still opens the full dashboard.

## Settings

Settings opens on Home: the desktop over its wallpaper, the accent, the look, the parts you switch most and the keys.
Its search reaches every option, and Ctrl+Tab turns the page.

- **Profiles**: four whole desktop layouts, each drawn from its own values. Wear one, keep the current desktop over it,
  or restore it.
- **Appearance**: fixed or automatic light/dark scheme, wallpaper or custom accent, glass tint, shadow, shape, type and motion.
  The tint colours the glass itself; opacity keeps text readable over the wallpaper.
- **Dashboard**: alignment along the bar, width and height (960 × 600 by default, kept within the screen); the sidebar
  compacts on smaller screens.
- **Bar**, **Overview**, **Workspaces**, **Dash and dock**, **App grid**: where each part sits and what it holds.
- **Modules**: each surface on or off, and the volume popup, notifications and lock screen.
- **Widgets**: arrange the desktop, match the shared design, configure individual widgets and power saving. Settings
  and the edit inspector share the registry and values; they do not keep separate copies.
- **This computer**: screens, windows, keyboard and mouse, sound, power, wallpaper and system. Screens, windows and
  input write the compositor's own settings, on Niri and Umbriel alike.
- **About**: every option you changed, page by page, each with its own key back, and the way back to how NiHiL came.

## Editing the desktop

The desktop stays live at the left, while one glass pane at the right holds the gallery, saved desktops, screen edges
and a selected widget's inspector. Wallpapers remain above the desktop. Ctrl+F finds a widget; Enter puts it out;
drag carries it to an exact place. The editor keeps the same controls and names as Settings. Escape leaves the
current selection or page before closing the editor. Undo, redo, Cancel and Done stay in reach.
The panel and dock do not block widget placement. **Style › Every widget** changes shared options on compatible
widgets together. The wheel scrolls the editor without changing sliders.

## License

GPL-3.0-only.

Settings categories expand into their subsections in the navigation rail. Select a category for all its options, or a subsection for only that group. Appearance places accent swatches directly in its wallpaper header.
