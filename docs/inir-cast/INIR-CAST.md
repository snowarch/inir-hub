# iNiR Cast

Use browser casting only on trusted Wi-Fi. HTTP is unencrypted. Anyone with the link or QR code can watch until you stop. Each session has a new private link. VNC is view-only on 127.0.0.1. Use an SSH tunnel for remote viewing. Choosing a discovered device opens the matching controls. Start sharing explicitly.

Unified wired display projection, LAN Smart TV discovery, and low-latency wireless casting or extension for **iNiR**. Worn with every desktop family (including **ANSi**) through `FamilyStyle`, across **Niri**, **Umbriel**, and **Hyprland**.

## Open it

- **App launcher:** **iNiR Cast** (discovered natively from `plugin.json`).
- **Niri keybind:** `Mod+P repeat=false { spawn "env" "INIR_NO_CLI=1" "inir" "inir-cast" "toggle"; }`
- **Umbriel keybind:** `chord = "Mod+P"`, `action = "spawn env INIR_NO_CLI=1 inir inir-cast toggle"`
- **Hyprland keybind:** `bind = SUPER, P, exec, env INIR_NO_CLI=1 inir inir-cast toggle`
- Close it with its `×` button, `Escape`, or a click outside when unpinned.

## Wired projection (`Win+P`)

| Mode | What happens |
| --- | --- |
| **PC screen only** | Keeps the primary/built-in screen on and turns external displays off |
| **Duplicate** | Keeps both screens on and mirrors the primary display fullscreen via `wl-mirror` |
| **Extend** | Keeps both screens on side by side as separate desktop workspaces |
| **Second screen only** | Turns the external display on first, then turns the built-in panel off |

Every transition activates the destination display before disabling an active display so you are never left without a screen. Runtime commands (`niri msg output`, `umbriel msg output-enable/output-disable`, `hyprctl keyword monitor`) never modify your compositor configuration files.

## Wireless & Smart TV casting

- **Browser / QR (`/<token>/stream.mp4`, `/<token>/stream.mjpg`, `/<token>/stream.ts`):** serves a local HTTP viewer (`private LAN address`, default port `8765`) with a scannable QR code (`qrencode`) and a rate-limited ephemeral **6-digit session PIN** form at `/` (zero desktop or stream data before pairing; unauthorized stream paths return `403`). Uses hardware-accelerated H.264 VA-API fMP4 (`/dev/dri/renderD*` + `wf-recorder` + `ffmpeg -c:v copy`) with exact `avcC` `X-Codec` negotiation, IDR keyframe caching, explicit `video.play()`, and automatic 5.5 s MJPEG fallback.
- **Universal 1-click Smart TV push (`scripts/tv_push.py` + `scripts/tv_drivers/`):** stdlib-only drivers for **LG webOS** (SSAP WS `3001`/`3000`), **Samsung Tizen** (WS `8002`/`8001`), **UPnP/DLNA** (`AVTransport` SOAP streaming on-demand `/<token>/stream.ts`), and optional **Chromecast** (`catt` / `go-chromecast`). Pairing keys are saved with `0600` permissions in `~/.config/inir/plugins/inir-cast/` (transparently reading legacy `~/.config/inir-cast/` keys).
- **Wired Duplicate resolution matching:** automatically selects a target output mode matching the primary display resolution/aspect ratio (≤ 1920×1200) on Duplicate and restores `mode auto` when switching to Extend or Second screen only.
- **Extend wirelessly (virtual secondary display):**
  - On **Hyprland** and **Umbriel**, creates and cleans up a headless virtual output automatically.
  - On **Niri**, detects any `Virtual-*` output provided by the kernel `vkms` module, automatically enables it when casting starts, and turns it off (`niri msg output <name> off`) when stopped.
- **VNC / Virtual (`wayvnc`, port `5900`):** view-only on `127.0.0.1` (use an SSH tunnel for remote viewing), mirroring a physical display (with GPU capture `-g` and automatic CPU fallback) or streaming a virtual display without `-g`.
- **Miracast (`gnome-network-displays`):** detects Wi-Fi Direct (`P2P-client`/`P2P-GO`) via `iw list` and guides users to Browser / QR when the Wi-Fi adapter lacks P2P support.
- **LAN Network discovery:** on-demand SSDP/UPnP and optional Avahi mDNS (`avahi-browse`) scan for Smart TVs (`webos`, `tizen`, `dlna`, `cast`, `browser`) and VNC receivers (zero background polling).

## IPC commands

```sh
inir inir-cast toggle           # open or close the console
inir inir-cast open
inir inir-cast close
inir inir-cast windowed         # toggle Overlay vs FloatingWindow
inir inir-cast pin              # keep overlay open while using other apps
inir inir-cast layout           # switch Wide vs Compact layout
inir inir-cast mode extend      # pcOnly, duplicate, extend, or secondOnly
inir inir-cast cast browser     # browser, miracast, or vnc
inir inir-cast stopCast         # stop active cast and disable virtual output
inir inir-cast refresh          # re-probe displays and tools
inir inir-cast scan             # scan LAN for Smart TVs and receivers
```

## Optional packages and firewall

All optional tools are detected dynamically at runtime; missing tools disable only their specific mode:

- `wl-mirror` — wired Duplicate mode
- `wf-recorder` + `ffmpeg` — low-latency H.264 VA-API / CPU Browser cast
- `qrencode` — QR code display
- `wl-clipboard` (`wl-copy`) — one-click URL copy
- `wayvnc` — VNC server (`5900/tcp`)
- `gnome-network-displays` — Miracast Wi-Fi P2P
- `avahi` (`avahi-browse`) — mDNS device discovery

Keep both devices on the same local Wi-Fi network and allow `8765/tcp` (Browser/QR) or `5900/tcp` (VNC) in your firewall if blocked.

## Permissions

- `process`: runs compositor output queries/toggles, `wl-mirror`, `wf-recorder`, `ffmpeg`, `wayvnc`, `qrencode`, `gnome-network-displays`, and the Python probe/LAN helpers.
- `files`: persists plugin preferences in `Directories.pluginFile("inir-cast")` (`~/.config/inir/plugins/inir-cast.json`) and writes/cleans the ephemeral QR PNG in `$XDG_CACHE_HOME/inir/inir-cast/qr.png`.
