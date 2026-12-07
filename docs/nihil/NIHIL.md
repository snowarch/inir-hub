# NiHiL

NiHiL is a floating glass bar on any edge and one dashboard beside it that holds every page. Its glass is neutral and
smoked, with a bright edge and one accent for what is on. Everything here is set in **NiHiL Settings**.

**Settings › Hub** browses and manages community items. Search by name, tag or author; filter installed items
and available updates, or inspect an item's permissions, compatibility, author profiles and support links before
installing it. Desktop widgets can be added from their detail page. Items made for other families remain available
in the catalogue, with their supported families named. `inir hub open ITEM_ID` opens an item's details.

<!-- preview shot=nihil-dashboard -->

## On your screen

- **Bar**: on the left by default, or the right, top or bottom; floating or on the edge. It has start, centre and end
  zones: the workspaces as dots or numbers, the windows, what plays, the tray, the status, the clock and power. Each
  key names itself on hover. **NiHiL Settings** drags each part into a zone, or hides it, by pointer or keys.
- **Dashboard**: one frame beside the bar with a sidebar of pages: Apps, Control, Today, Media, Focus, Clipboard and
  Wallpapers. **Alt** and a number, or **Ctrl+Tab**, move between them, and the frame keeps one size for every page.
  Settings can open each page as its own glass panel at the bar instead.
- **Control**: the sound, microphone and brightness dials, the radios and the cover of what plays.
- **Today**: the month, your events and every notification.
- **Media**: the cover, the timeline, the controls and every player.
- **Focus**: tasks, a Pomodoro or a countdown, and a note.
- **Overview**: the compositor's own on Niri and Umbriel, with NiHiL's search over it: typing searches.
  **Super+Space** opens the launcher.
- **Dock**: icons swell under the pointer; pinned apps drag to reorder. Resting on an icon shows its windows, and the
  right click carries the app's own actions.
- **Power**: five keys around a ring, by pointer, wheel or arrows.
- **Lock screen**: the time inside a ring that tells the minute and counts the password as you type.

## Colours

NiHiL has its own dark and light scheme, or follows the system's. The accent is White, Blue, Green, Orange,
Yellow, one of your own or the wallpaper's own colour. The glass can take a tint, and its shadows are adjustable.

## Layouts

Four desktop profiles start you off: vertical, horizontal, corner and dock. Each one draws its layout over your
wallpaper in Settings before you wear it. `inir nihil profile <name>` applies one from a terminal.

## Keys

The keys reach everything: a ring shows where you are, the arrows walk, **Space** or **Enter** acts, **Delete** lets
go, **Ctrl+F** searches Settings and **Alt+1** to **Alt+9** turn its pages.

## Jay compositor

On Jay, Settings exposes supported window, input and graphics configuration through the family’s native controls. Display exposes the active monitor’s tearing policy and, when supported by the monitor, variable refresh policy. Changes apply immediately through Jay and are saved as output-specific TOML rules when the compatible iNiR accelerator is installed. With an older accelerator, monitor policy changes apply to the current session only; other configuration controls wait for the updated helper. Graphics defaults are separate from the active monitor’s policy; other per-device and output options remain in Jay’s Control Center. Settings preserves existing TOML rules and shortcuts. Changes take effect on Jay’s reload; options that require a new login are marked in their descriptions.
