# NiHiL

NiHiL is a floating glass bar on any edge and one dashboard beside it that holds every page. Its glass is neutral and
smoked, with a bright edge and one accent for what is on. Everything here is set in **NiHiL Settings**.

**Settings › Hub** browses and manages community items. Search by name, tag or author; filter installed items
and available updates, or inspect an item's permissions, compatibility, author profiles and support links before
installing it. Desktop widgets can be added from their detail page. Items made for other families remain available
in the catalogue, with their supported families named. `inir hub open ITEM_ID` opens an item's details.

<!-- preview shot=nihil-dashboard -->

## On your screen

- Drag parts into five **Bar** zones or hide them. Use the two **Flexible space** pieces to separate groups. **Module icons** can use the distribution logo.
- **Transparent shell** clears the bar and dock. **Screen vignette** darkens the edges independently and turns off at zero.
- **Bar click** opens the Focus or Today sidebar from empty bar space. **Both sides** uses the first half for Focus and the second for Today. The unread dot stays on the clock or dashboard key when the notifications key is hidden.
- **Dashboard**: one frame beside the bar with a sidebar of pages: Apps, Control, Today, Media, Focus, Clipboard and
  Wallpapers, plus Weather when enabled. **Alt** and a number, or **Ctrl+Tab**, move between them, and the frame keeps one size for every page.
  Settings can open each page as its own glass panel at the bar instead.
- **Control**: the sound, microphone and brightness dials, the radios and the cover of what plays.
  Control also offers game mode, an on-screen keyboard and a colour picker.
- **Today** lets you select a date, add, edit or remove local events with notes, and read notifications. Synced events appear on every day they span. Rest the pointer on a title for the full name, time, place and notes. Use the arrows to move by day or week, Page Up/Down to change month and Home to return to today.
- **Weather** shows the current conditions, the next hours and the daily forecast. It uses the system weather and location privacy settings.
- **Media**: the cover, the timeline, the controls and every player.
- **Focus**: tasks, a Pomodoro or a countdown, and a note.
- **Overview**: the compositor's own on Niri and Umbriel, with NiHiL's search over it: typing searches.
  **Super+Space** opens the launcher: a grid of pages and folders, or a plain list with the most used first
  (**Settings › App grid › Opens as**).
- **Dock**: icons swell under the pointer; pinned apps drag to reorder. Resting on an icon shows its windows, and the
  right click carries the app's own actions.
- **Power**: five keys around a ring, by pointer, wheel or arrows.
- **Lock screen**: the time inside a ring that tells the minute and counts the password as you type.

## Colours

NiHiL has its own dark and light scheme, or follows the system's. The accent is White, Blue, Green, Orange,
Yellow, one of your own or the wallpaper's own colour. The glass can take a tint, and its shadows are adjustable.

## Layouts

**Bar › Dashboard › Navigation** chooses icons and names, icons only, or a row of top tabs. The top row scrolls on
narrow screens and brings the selected page into view; arrows move between tabs and Ctrl+Tab moves through pages.
The same pages remain available as individual panels.

**This computer › Desktop** adjusts Settings density and navigation width. These choices apply to both the overlay
and the separate Settings window, while preserving the page groups and their subsections.

Four desktop profiles start you off: vertical, horizontal, corner and dock. Each one draws its layout over your
wallpaper in Settings before you wear it. `inir nihil profile <name>` applies one from a terminal.

## Keys

The keys reach everything: a ring shows where you are, the arrows walk, **Space** or **Enter** acts, **Delete** lets
go, **Ctrl+F** searches Settings and **Alt+1** to **Alt+9** turn its pages.

## Jay compositor

On Jay, Settings exposes supported window, input and graphics configuration through the family’s native controls. Display exposes the active monitor’s tearing policy and, when supported by the monitor, variable refresh policy. Changes apply immediately through Jay and are saved as output-specific TOML rules when the compatible iNiR accelerator is installed. With an older accelerator, monitor policy changes apply to the current session only; other configuration controls wait for the updated helper. Graphics defaults are separate from the active monitor’s policy; other per-device and output options remain in Jay’s Control Center. Settings preserves existing TOML rules and shortcuts. Changes take effect on Jay’s reload; options that require a new login are marked in their descriptions.

## Release history before the version reset

The experimental numbering is retained here. NiHiL 1.4.0 starts the new release sequence without reusing a package identity. It requires iNiR 3.2.1 or newer with the migration-aware CLI. Configuration and the family ID remain unchanged.

### 4.9.6

- Browse, install and manage Hub items in Settings, with author profiles and item-specific support links.
- Jay: native compositor settings, monitor tearing and VRR policies, and capability-aware controls.
- Share common Settings translations with the base.
- Review new permissions and network destinations before updating Hub items; other updates can proceed.

### 4.9.5

- Glass, Liquid and Compositor blur join the original finishes, with live wallpaper sampling and adjustable lens controls.
- Toggle Glyph in the wallpaper picker or Settings; wallpaper accents and previews follow its colours.

### 4.9.4

- The welcome wizard sets the bar's edge and whether it floats or meets the edge

### 4.9.3

- The bar's parts drag into place in Settings, on the bar or hidden, by pointer or keys

### 4.9.0

- Custom and wallpaper accents, tinted glass, automatic scheme and adjustable shadows
- Dashboard alignment, responsive sidebar, consistent profile restoration and dock preview timing
- Shared window identities, blur boundaries, reduced motion and panel focus improvements

### 4.7.0

- Settings uses a single wallpaper header with contextual state and subsections in the navigation rail
- Native glyphs use curve rendering; edit mode keeps the previous wallpaper until the next is ready

### 4.6.0

- Wallpaper drafts apply when desktop editing finishes; controls and profile pictures have clean edges
- Settings has contextual wallpaper headers, section navigation and clearer typography

### 4.5.0

- Choose individual glass panels anchored to the bar, or keep the unified dashboard

### 4.4.0

- Widget faces adapt to their actual card size, with clearer readings, controls, calendars and weather forecasts
- A desktop editing pane and shared widget settings keep the layout, appearance and options together

### 4.3.0

- One overview, the compositor's own on Niri and Umbriel: it moves the live windows, and typing searches; Super+Space is the launcher
- Settings opens on Home with the accent, the look and the keys; panes rise in a blink, or unfold, fade or come at once
- The keys reach everything: a ring shows where, arrows walk, Space or Enter acts, Delete lets go, Ctrl+F searches, Alt+1-9 turns pages
- About lists every option you changed, each live with its key back; each profile draws its own layout over your wallpaper
- The dials name the device in use; dock previews stay by their icon and show every window; banners and levels step clear of the dashboard
- Scroll bars show only while moving; glyphs are sharp and full; page heads read in light; Today holds banners back; no icon shows an initial

### 4.2.0

- The bar has start, centre and end zones; Settings puts each part in one of them or hides it, and nothing overlaps
- What plays can sit on the bar: cover and title, click for Media, middle click pauses, right click skips
- Workspaces as dots or numbers; the tray keeps a set number of icons and the rest behind one key
- A new dock: icons swell under the pointer, pinned apps drag to reorder, running apps follow a parting
- Resting on a dock icon shows its windows to pick or close; the right click menu carries the app's own actions

### 4.1.0

- Plain names everywhere: Settings speaks of the bar, the dashboard, the accent, edge light and edge glow
- The dashboard keeps one size for every page, set in Settings, so moving between pages never moves the frame
- Control shows the sound, microphone and brightness dials together; empty pages share one quiet empty state
- Escape follows its setting in the overview and the app grid; options that did nothing are gone
- The accents are White, Blue, Green, Orange, Yellow or the wallpaper's own colour

### 4.0.0

- A floating glass bar on any edge, left by default, or right, top or bottom, floating or attached
- The bar shows the workspace's windows, the tray, the status, the clock and power; each key names itself on hover
- One dashboard beside the bar holds every page, with a sidebar to move between them (Alt and a number, Ctrl and Tab)
- New pages: Media (cover, timeline, controls, every player) and Focus (tasks, Pomodoro or a countdown, a note)
- Neutral smoked glass with a bright edge, and one accent for what is active
- Settings shares the dashboard's layout: a sidebar and the options in grouped plates

### 3.1.1

- The hot corner opens the overview once per arrival: it no longer jumps back to the workspace

### 3.1.0

- Power is a selector you turn: five keys around a ring, by pointer, wheel or arrows
- The lock shows the time inside a ring that tells the minute and counts the password as you type
- The clipboard reads the marked entry in full, text or picture, and filters by kind
- Wallpapers show the marked picture large before you wear it
- Notifications, the tray menu, network and sound lists and the overview cards use the new controls

### 3.0.0

- Instrument: warm black glass and one light replace the violet; what is on is solid in that light
- NiHiL drops the Material colours: its own dark and light scheme, its own lights or the wallpaper's most vivid colour
- Control is an instrument panel: two dials, wide radios, round keys and the cover of what plays
- Settings, Today, the launcher, the bar, the dock and the OSD are rebuilt on the new controls

### 2.1.0

- Horizon: every surface is now one sheet of black glass whose edge is a line of light that travels to what is active
- Apps and search open as a page of the bar, with the kinds of app, a larger search field and results in place
- Control, Today, Clipboard, Wallpapers, notifications and the OSD are redrawn as parts of the same sheet
- Power and the lock screen bend the bar into the horizon of a dark planet, with the password resting on it
- Settings is one sheet with lit pages and quiet groups, and Appearance opens with the wallpaper and its lights
- Shared surfaces and widgets without their own face now wear NiHiL

### 2.0.0

- NiHiL is rebuilt as quiet premium glass: graphite smoked glass, Geist in sentence case and one accent for what is on
- The overview is the compositor's own on Niri and Umbriel, with NiHiL's search, dash and workspace strip over the blurred wallpaper
- New Settings: every NiHiL option and the computer's own, from screens, windows, keyboard and mouse to sound, power and wallpaper
- Bar, Control, Today, Power, lock, OSD, notifications, the app grid and the desktop widgets redrawn on the same glass
- A dock on the desktop with its own size and glass, tray menus with checks, radios and submenus, four layouts to start from
- Settings opens over the desktop or as a window with move, maximize and close keys; menus stay readable over anything

### 1.3.0

- NiHiL is rebuilt as a rack: packed black, paper and signal tiles, heavy figures and its own glyphs in every panel
- Bar, Start, Control, Today, Power, Menu, Wallpapers and Clipboard share one player, faders and stat tiles

### 1.2.0

- NiHiL's own Today (the month and every notification), wallpapers, clipboard and password asks, with nothing of Material's under them
- Control leads to the Wi-Fi networks, the Bluetooth devices and the sound outputs and inputs, in its own piece
- The bar shows the screen's workspaces as dots; the time opens Today and a dot marks notifications
- New type: Hanken Grotesk for reading, Doto for the dot figures

### 1.1.0

- NiHiL has its own Settings window: every page, live search, and full control of the signal colour, pieces, corners, dots, type and motion

### 1.0.0

- NiHiL: a floating bar, dot-matrix clock and widgets, Start, quick controls, a power card and its own menu, in one signal colour
