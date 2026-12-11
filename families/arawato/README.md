# aRaWaTo `v0.1.0` *(Early Stage)*

> **Early-stage release:** Core cyber-TUI surfaces, multi-compositor IPC, and bilingual catalogs are functional and actively evolving.

Cyber-TUI panel family for **iNiR** in carbon (`#0A0A0A`), graphite (`#151011`), crimson (`#D10A12`), and bone (`#E8E8D5`). Built with native QML primitives for low-resource Wayland setups across **Niri**, **Hyprland**, and **Umbriel**.

![aRaWaTo Preview](preview.webp)

| Surface | Details |
| --- | --- |
| Top & Bottom Chevron Bars | Collapsible segments on top/bottom edges (`Chevron`, `Round`, `Puzzle`, `Step`, `Node Link`) |
| Docked Popup Cards | Workspaces, running windows/tray, MPRIS media with `cava` bars, quick toggles, vitals, clock, notes |
| Two-Column Overview | Fuzzy app & shell launcher (`$` terminal, `!` background) paired with live CPU/RAM/Battery telemetry |
| TUI Notifications | Stacked notification cards with urgency borders, action buttons, and timeout progress |
| Localization | Built-in `en_US` and `es_ES` catalogs configurable from **Settings -> System -> Interface language** |

## Previews

### General View — Top & Bottom Chevron Bars

![General View — Top & Bottom Chevron Bars](previews/general_view.webp)

### Two-Column Overview — Launcher & Telemetry

![Two-Column Overview — Launcher & Telemetry](previews/overview.webp)

### Quick Panel — Toggles, Audio & Notifications

![Quick Panel — Toggles, Audio & Notifications](previews/quick_panel.webp)

### Desktop TUI Widgets — Clock, Weather & Vinyl Media

![Desktop TUI Widgets — Clock, Weather & Vinyl Media](previews/own_widgets.webp)

### SYS.CFG — Native TUI Settings

![SYS.CFG — Native TUI Settings](previews/own_sett_panel.webp)

### Wallpaper Selector — Reel / Gallery / Grid

![Wallpaper Selector — Reel / Gallery / Grid](previews/edited_wallpaper_selector.webp)

### Notifications — Cyber-TUI Popups & Actions

![Notifications — Cyber-TUI Popups & Actions](previews/own_notifications.webp)

## Switching Family

Select **aRaWaTo** in Settings or switch via CLI:

```sh
inir panel-family set arawato
```

## IPC & Diagnostics

```sh
# Toggle the two-column overview (core / launcher / system / overview)
inir ipc arawato toggle core

# Toggle the top quick-settings popup (quickpanel / menu)
inir ipc arawato toggle quickpanel

# Close active popups and dismiss the overview
inir ipc arawato close

# Check runtime warnings or errors
inir logs --issues
```

Made by [Imperiumjervi](https://github.com/Imperiumjervi).
