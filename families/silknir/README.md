# SiLKNiR

Hollow Knight: Silksong inspired family for iNiR (Quickshell / Qt 6 / QML), designed for low-resource Wayland setups (Niri, Umbriel, Hyprland) with zero real-time blur or shaders.

## Features (v1)

- Three configurable border frame modes (`hidden`, `ambient`, `interactive`) with `exclusiveZone: 0` and ornamental `QtQuick.Shapes` (`CurveRenderer`).
- Shared desktop widget integration (`sharedDesktop: true`) via lightweight `SilkWidgetLook` and `SilkWidgetPlate`.
- Six fixed-window dark-glass capsules (Utilities, Notifications + passive Toasts, Weather, Clock, Music, Resources).
- Multi-compositor workspace/window rail (`SilkRail` + `SilkTab`), on-demand `Exclusive` app drawer (`SilkDrawer`) and minimal settings overlay (`SilkSettings` + `parts.settingsHost`).
- Isolated configuration persisted in `~/.config/inir/plugins/silknir.json` (`frameMode`, `panelAlpha` 45–96 %, `halo`, `eco`, `widgets`, plus `resetDefaults()`).

## Setup & IPC

Switch to SiLKNiR from iNiR:

```sh
inir panelFamily set silknir
```

Keyboard-first IPC commands:

```sh
inir silknir toggle drawer       # Toggle app drawer (also: inir overview toggle)
inir silknir toggle settings     # Toggle settings overlay (also: inir settings)
inir silknir toggle utilities    # Toggle capsule (utilities|notifications|weather|clock|music|resources|rail)
inir silknir frame ambient       # Switch frame mode (interactive|ambient|hidden)
inir silknir close               # Close active surface and release keyboard focus
inir silknir status              # Print JSON state and active preferences
```
