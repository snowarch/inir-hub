# iNiRCalendar

![iNiRCalendar Preview](preview.webp)

> **Native GNOME Calendar & Tasks suite for [iNiR Shell](https://github.com/snowarch/inir) on Niri & Wayland, styled after Media Corner.**

**Version:** `1.0.4` · **License:** MIT · **Backend:** Pure Python stdlib (zero `pip` packages, incremental cache patching) · **Families:** NiHiL, iRiS, Material (`ii`), Waffle · **Languages:** English (`en_US`), Spanish (`es_419`)

---

## Table of Contents

- [Quick Start & Commands](#quick-start--commands)
- [Features & Views](#features--views)
- [Providers & Multi-Account Sync](#providers--multi-account-sync)
- [Optional Dependencies & Distro Packages](#optional-dependencies--distro-packages)
- [Supported iNiR Families & Windowed Mode](#supported-inir-families--windowed-mode)
- [Architecture & File Structure](#architecture--file-structure)
- [Storage, Privacy & Security](#storage-privacy--security)
- [Localization](#localization)
- [Companion Widget](#companion-widget)
- [Development & Testing](#development--testing)
- [License](#license)

---

## Quick Start & Commands

### Install
```bash
# Via iNiR Hub (once published)
inir hub install inircalendar

# Manual install
git clone https://github.com/LATAR-web/inircalendar.git ~/.local/share/inir/plugins/inircalendar
inir restart
```

`iNiRCalendar` appears automatically in the app launcher of every supported family (clicking it runs `inir inircalendar toggle`).

### IPC Commands
```bash
inir inircalendar toggle                 # Open or close iNiRCalendar
inir inircalendar open                   # Open window / overlay
inir inircalendar close                  # Close window / overlay
inir inircalendar view month             # Open on a view: year | month | week | day | agenda | tasks
inir inircalendar tasks                  # Jump directly to the unified Tasks view
inir inircalendar today                  # Jump to today's date
inir inircalendar add                    # Open the quick Event / Task composer
inir inircalendar sync                   # Sync all connected providers in parallel
inir inircalendar windowed               # Toggle standalone floating window vs overlay mode
inir inircalendar accounts               # Open the 1-click Sign-In & Accounts manager
inir inircalendar search "<query>"       # Search events and open Agenda view
```

### Niri Keybind (`~/.config/niri/config.d/70-binds.kdl`)
```kdl
Mod+Shift+C { spawn "inir" "inircalendar" "toggle"; }
```

### In-App Keyboard Shortcuts
| Shortcut | Action |
| :--- | :--- |
| `Alt+1` … `Alt+6` | Switch views (**Year**, **Month**, **Week**, **Day**, **Agenda**, **Tasks**) |
| `Alt+Left` / `Alt+Right` | Navigate to previous / next period |
| `Ctrl+N` | Create a new event |
| `Ctrl+Shift+T` | Create a new task |
| `Ctrl+F` | Focus event & task search |
| `Ctrl+R` | Sync all accounts and calendars |
| `Escape` | Close active sheet, clear search, or close window |

---

## Features & Views

- **6 Full Views**:
  - **Year**: 12-month heatmap overview with event density indicators and instant day navigation.
  - **Month**: Multi-week grid with drag-across-days creation, multi-day event bars, day overflow popover, and integrated due tasks.
  - **Week** & **Day**: 24-hour interactive timelines with live current-time line, drag-to-create (15-minute snap + live preview block), and drag-to-move / resize events.
  - **Agenda**: Chronological feed with instant search, next-event highlights, one-click meeting link joining (**Google Meet**, **Zoom**, **Microsoft Teams**, **Jitsi**), and event preview/duplication.
  - **Tasks**: Unified **Local Tasks** + **Google Tasks** + **Microsoft To Do** workspace with smart filters (**All pending**, **Due today**, **Overdue**, **Completed**), sorting, priorities, due dates/times, and per-account task lists.
- **Google Calendar-Style Quick Composer**:
  - Floating sheet with 3 mode chips (`Event` · `All day` · `Task`), **12 Google Calendar colors** synced bi-directionally via `colorId`, quick duration pills (`30m`, `1h`, `2h`), desktop reminder alerts (`5m`, `15m`, `30m`, `1h`), recurrence (`daily`, `weekly`, `monthly`, `yearly`), **Invite guests** (`attendees` + `sendUpdates=all`), and **per-event IANA Time Zone** selector.
- **Fast Incremental Saves & Parallel Sync**:
  - Creating, editing, moving, resizing, or deleting an event or task updates the remote provider in one HTTP call and patches the local cache immediately without re-downloading all calendars. Full manual/background syncs run across active providers and calendars concurrently (`ThreadPoolExecutor`).
- **Background Reminders & Notification Timing**:
  - Gentle 15-minute background refresh with desktop reminder notifications (`notify-send`) for upcoming Google, Microsoft, CalDAV, ICS, and local events/tasks even while the window is closed.
- **Collapsible Per-Email Groups & Privacy Mode**:
  - Multi-account calendars and task lists are organized into collapsible per-email dropdowns with one-click group show/hide and an optional **Hide account emails** toggle in Shell options (`choices.sh`).

---

## Providers & Multi-Account Sync

| Provider | Features Supported | Sign-In Options |
| :--- | :--- | :--- |
| **Google Calendar & Google Tasks** | Multi-account bi-directional CRUD, 12 `colorId`s, attendees & email updates, time zones, task lists | **1-click direct GOA (`libgoa-backend-1.0`)**, OAuth Broker, or custom OAuth2 + PKCE |
| **Microsoft Outlook / 365 & To Do** | Multi-account bi-directional CRUD, categories, attendees, Microsoft To Do lists & priorities | **1-click direct GOA (`libgoa-backend-1.0`)** or Azure OAuth2 + PKCE |
| **CalDAV (Nextcloud, iCloud, Fastmail, Radicale)** | Two-way calendar sync & event creation/editing/deletion + automatic GOA Nextcloud/WebDAV bridge | App password / GOA WebDAV |
| **Subscribed ICS Feeds** | Read-only remote `.ics` subscriptions + local `.ics` import & export | Public / private calendar URL |
| **Local Calendars & Shell Sync** | Multi-calendar local `.json` store + optional read integration with iNiR `CalendarSync` | Zero setup required |

---

## Optional Dependencies & Distro Packages

**Only Python 3** (standard library) is strictly required. Local calendars/tasks, CalDAV, ICS feeds, and OAuth2 + PKCE work with zero extra system dependencies.

| Package | Role in `iNiRCalendar` | Level |
| :--- | :--- | :--- |
| `python3` | Pure-stdlib backend for Google, Microsoft, CalDAV, ICS, Tasks & reminders | **Required** |
| `gnome-online-accounts` (`libgoa-backend-1.0`) | Direct 1-click Google & Microsoft browser sign-in without opening GNOME Settings | **Recommended** |
| `libnotify` (`notify-send`) | Desktop reminder notifications for upcoming events & due tasks | Optional |
| `wl-clipboard` (`wl-copy`) | One-click **Copy meeting link** from event previews and context menus | Optional |

### Distro Install Commands (Optional Tools)
- **Arch Linux / CachyOS**: `pacman -S gnome-online-accounts libnotify wl-clipboard`
- **Ubuntu / Debian**: `apt install gnome-online-accounts libnotify-bin wl-clipboard`
- **Fedora / RHEL**: `dnf install gnome-online-accounts libnotify wl-clipboard`
- **openSUSE**: `zypper install gnome-online-accounts libnotify-tools wl-clipboard`
- **NixOS**: Add `pkgs.gnome-online-accounts`, `pkgs.libnotify`, and `pkgs.wl-clipboard` to `environment.systemPackages` (for GOA native sign-in outside GNOME, enable `services.gnome.gnome-online-accounts.enable = true;` or ensure `goa-daemon` is available in your session).

---

## Supported iNiR Families & Windowed Mode

| Family | Overlay Mode (`pinned` / dimmed backdrop) | Standalone Window (`windowed: true`) |
| :--- | :--- | :--- |
| **ANSi** | Broken-line `AnsiCalFrame` + native compositor blur + `[x]/[ ]` switches + square terminal cells + draw/fade reveal | Frameless terminal `AnsiCalFrame` window honoring `FamilyStyle` & `ansi.look.*` |
| **NiHiL** | Procedural frosted glass (`NGlass`) + native compositor blur (`BackgroundEffect.blurRegion`) | Frameless floating `NGlass` window styled after Media Corner |
| **iRiS** | `IrisFrame` / `IrisStyle` adaptive card & spring transitions | Clean `IrisStyle` window following your active iRiS theme |
| **Material (`ii`)** | Material 3 surface container + `Appearance` palette | Clean Material card window |
| **Waffle** | Fluent surface + `Looks` tokens | Clean Waffle surface window |

---

## Architecture & File Structure

```
inircalendar/
├── assets/icons/            # Provider SVG logos (Google, Microsoft, Nextcloud, CalDAV, ICS)
├── components/              # Shared calendar views, editors, account tabs, and iris bridges
├── scripts/                 # Pure Python stdlib backends (Google, MS, CalDAV, ICS, GOA, Tasks)
│   ├── calendar_backend.py  # Unified CLI dispatcher (load, sync, CRUD, reminders, widget feed)
│   ├── goa_native_signin.py # Direct libgoa-backend-1.0 ctypes sign-in launcher
│   ├── google_calendar.py   # Google Calendar API v3 + OAuth2 + PKCE + incremental cache
│   ├── microsoft_calendar.py# Microsoft Graph Calendar API v1.0 + parallel calendar sync
│   ├── caldav_client.py     # Bidirectional CalDAV & GOA WebDAV client
│   ├── tasks_backend.py     # Local + Google Tasks + Microsoft To Do backend
│   └── test_calendar_backend.py # Offline unittest suite
├── state/                   # Reactive QML state (CalendarState, CalendarActions, CalendarStyle)
├── translations/            # Complete localization (en_US.json, es_419.json)
├── views/                   # Family host wrappers (NihilView, IrisView, MaterialView, WaffleView)
├── choices.sh               # Hub shell options handler (windowed, reminders, hideEmails, etc.)
├── hub.json                 # Community Hub metadata & permissions
├── icon.svg                 # Launcher squircle icon
├── Panel.qml                # Root Scope, LazyLoader hosts & IpcHandler
├── plugin.json              # iNiR component manifest
└── preview.webp             # 1280x800 Hub preview
```

---

## Storage, Privacy & Security

- **Plugin Options**: Stored exclusively in `~/.config/inir/plugins/inircalendar.json` via `FileView` + `JsonAdapter`.
- **Calendars, Caches & Tokens**: Stored strictly under `$XDG_STATE_HOME/inir/` (`~/.local/state/inir/inircalendar-*.json`) with `0600` file permissions for OAuth tokens and CalDAV credentials.
- **Zero Bundled Secrets**: Ships with zero embedded API client secrets or private keys.
- **Idle-Zero**: The UI window sits inside a `LazyLoader` unloaded while closed; only the optional user-controlled background reminder timer polls gently every 15 minutes when desktop reminders are enabled.
- **Permissions**: Declares `process`, `network`, and `files`, plus exact API domains in `hub.json` `hosts`.

---

## Localization

- Ships with **100% parity (`244/244` keys)** in **English (`en_US`)** and **Spanish (`es_419`)** under `translations/`.
- To contribute another language, copy `translations/en_US.json` to `translations/<locale>.json` and translate every key.

---

## Companion Widget

Pairs seamlessly with **Calendar Agenda (`inircalendar-widget`)**, which reads the lightweight feed at `~/.local/state/inir/inircalendar-widget.json` to show today's date, a live countdown + **Join** pill, upcoming events, and pending tasks across **Material**, **iRiS** (Island, Standard, Nothing, Editorial & Prism), **NiHiL**, and **Waffle**.

---

## Development & Testing

Run the pure-stdlib offline test suite (`unittest`):
```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s scripts -p "test_*.py" -v
```

---

## License

MIT © [LATAR-web](https://github.com/LATAR-web)
