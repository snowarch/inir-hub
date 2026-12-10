# iNiRCalendar

A native GNOME Calendar-style app and unified Tasks manager for iNiR on Niri and Wayland, styled after Media Corner. Plan your schedule across **Year, Month, Week, Day, Agenda, and Tasks**, sync multiple Google and Microsoft accounts plus CalDAV/ICS feeds, drag-to-create events, invite attendees, pick per-event time zones, and receive desktop reminders. Worn natively with **NiHiL**, **iRiS**, **Material (`ii`)**, and **Waffle**.

## Open it

- App launcher: **iNiRCalendar**.
- Niri keybind (`~/.config/niri/config.d/70-binds.kdl`):
  ```kdl
  Mod+Shift+C { spawn "inir" "inircalendar" "toggle"; }
  ```
- Close with its `×` button, `Escape`, or clicking outside the overlay panel.

## Views & Shortcuts

| Shortcut | View | What it does |
| :--- | :--- | :--- |
| `Alt+1` | **Year** | 12-month heatmap overview with event density dots and instant day jump |
| `Alt+2` | **Month** | Full monthly grid with drag-across-days creation, multi-day bars, overflow popover, and integrated due tasks |
| `Alt+3` | **Week** | 7-day × 24-hour timeline with drag-to-create (15-min snap), drag-to-move/resize, and live current-time line |
| `Alt+4` | **Day** | Single-day 24-hour timeline with live current-time indicator and drag editing |
| `Alt+5` | **Agenda** | Chronological upcoming list with search, next-event highlights, one-click meeting link joining (**Meet**, **Zoom**, **Teams**, **Jitsi**), and event preview |
| `Alt+6` | **Tasks** | Unified **Local**, **Google Tasks**, and **Microsoft To Do** workspace with smart filters, sorting, priorities, and per-account task lists |

Additional shortcuts: `Alt+Left` / `Alt+Right` (previous/next period), `Ctrl+N` (new event), `Ctrl+Shift+T` (new task), `Ctrl+F` (search), `Ctrl+R` (sync all), `Escape` (close sheet/window).

## IPC

```sh
inir inircalendar toggle                 # Open or close iNiRCalendar
inir inircalendar open                   # Open window / overlay
inir inircalendar close                  # Close window / overlay
inir inircalendar view month             # Open on a view: year | month | week | day | agenda | tasks
inir inircalendar tasks                  # Open the unified Tasks view
inir inircalendar today                  # Jump to today's date
inir inircalendar add                    # Open the quick Event / Task composer
inir inircalendar sync                   # Sync all connected providers
inir inircalendar windowed               # Toggle standalone window vs overlay mode
inir inircalendar accounts               # Open the 1-click Sign-In & Accounts manager
inir inircalendar search "<query>"       # Search events in Agenda view
```

## Accounts & Dependencies

- **Core**: `python3` (pure standard library — zero `pip` packages). Local calendars/tasks, CalDAV, ICS feeds, and OAuth2 + PKCE work out of the box.
- **Recommended**: `gnome-online-accounts` (`libgoa-backend-1.0`) for direct 1-click Google and Microsoft browser sign-in without opening GNOME Settings.
- **Optional**: `libnotify` (`notify-send`) for desktop reminder notifications, `wl-clipboard` (`wl-copy`) for 1-click copying of meeting links.

## Permissions & Storage

- `process`: runs the bundled pure-stdlib Python backend scripts (`calendar_backend.py`) and optional system helpers (`busctl`, `notify-send`, `wl-copy`, `xdg-open`).
- `network`: talks directly to official calendar and task endpoints declared in `hub.json` `hosts` (Google Calendar/Tasks/OAuth2, Microsoft Graph/Outlook/To Do, plus user-configured CalDAV/ICS URLs).
- `files`: stores plugin settings in `~/.config/inir/plugins/inircalendar.json`, calendars/caches/widget feed in `$XDG_STATE_HOME/inir/inircalendar-*.json` (`0600` for tokens/credentials), and reads/writes user-chosen `.ics` files.

## Localization

Ships with complete **English (`en_US`)** and **Spanish (`es_419`)** catalogs (`244` keys).
