# iNiR Cast (`inir-cast`)

Use browser casting only on trusted Wi-Fi. HTTP is unencrypted. Anyone with the link or QR code can watch until you stop. Each session has a new private link. VNC is view-only on 127.0.0.1. Use an SSH tunnel for remote viewing. Choosing a discovered device opens the matching controls. Start sharing explicitly.

Unified wired projection, LAN Smart TV discovery, and wireless casting/extension component for **iNiR** across every desktop family (Material, iRiS, NiHiL, Waffle, ANSi, SiLKNiR, aRaWaTo) and Wayland compositor (**Niri**, **Umbriel**, **Hyprland**).

## Features

- **Safe Multi-Compositor Wired Modes (`Win+P` workflow):**
  - **PC screen only (`pcOnly`)**, **Duplicate (`duplicate` via `wl-mirror`)**, **Extend (`extend`)**, and **Second screen only (`secondOnly`)**.
  - Always activates the destination display before turning off an active display so you are never left with zero active screens.
  - Runtime-only switches (`niri msg output`, `umbriel msg output-enable/output-disable`, `hyprctl keyword monitor`) — your compositor configuration files are never modified.
- **Browser / QR Cast + Universal Smart TV 1-Click Push + Wireless Extend:**
  - Zero-app LAN streaming over HTTP (`private LAN address`) with an instant scannable **QR code**, copyable `http://<LAN-IP>:<port>/<session>/` link, and an ephemeral **6-digit PIN** form at `http://<LAN-IP>:<port>/` (rate-limited, zero stream data exposed before pairing).
  - **1-click Smart TV drivers (Python stdlib only):** LG **webOS** (SSAP WS `3001`/`3000`), Samsung **Tizen** (WS `8002`/`8001`), universal **UPnP/DLNA** (`AVTransport` SOAP pushing `/<session>/stream.ts` on-demand MPEG-TS), and optional **Chromecast** (`catt` / `go-chromecast`). Pairing keys are stored with `0600` permissions in `~/.config/inir/plugins/inir-cast/`.
  - Minimalist full-screen HTML5 TV viewer (`scripts/viewer.html`) with exact `avcC` `X-Codec` negotiation, explicit `video.play()`, and automatic 5.5 s MJPEG fallback.
  - **Mirror** or **Extend wirelessly** as a secondary monitor: creates and cleans up headless virtual outputs automatically on **Hyprland** and **Umbriel**, or projects any active `Virtual-*` (`vkms`) output on **Niri**.
  - Hardware-accelerated zero-copy **VA-API** encoding (`/dev/dri/renderD*` + `wf-recorder`) for ultra-low CPU usage on Intel QuickSync / N100 laptops, with automatic fallback to software H.264 or MJPEG.
- **On-Demand LAN Device Discovery (0 background polling):**
  - Discovers Smart TVs (Samsung Tizen, LG webOS, Roku, Sony, DLNA) via SSDP/UPnP and Chromecast, AirPlay, and VNC receivers via Avahi mDNS when installed.
- **Optional Wireless Backends (Dynamic Detection):**
  - **Miracast** (`gnome-network-displays`) and **VNC / Virtual Extend** (`wayvnc`).

## Optional System Packages

| Tool | Purpose | Arch / CachyOS | Fedora | Debian / Ubuntu | openSUSE |
| --- | --- | --- | --- | --- | --- |
| `wl-mirror` | Wired Duplicate mode | `wl-mirror` | `wl-mirror` | `wl-mirror` | `wl-mirror` |
| `wf-recorder` | Browser LAN cast (VA-API / CPU) | `wf-recorder` | `wf-recorder` | `wf-recorder` | `wf-recorder` |
| `ffmpeg` | Hardware VA-API & stream muxing | `ffmpeg` | `ffmpeg-free` | `ffmpeg` | `ffmpeg` |
| `qrencode` | QR code generation for TVs/phones | `qrencode` | `qrencode` | `qrencode` | `qrencode` |
| `wl-copy` | Copy LAN URL button | `wl-clipboard` | `wl-clipboard` | `wl-clipboard` | `wl-clipboard` |
| `avahi-browse` | mDNS discovery (Chromecast/AirPlay/VNC) | `avahi` | `avahi-tools` | `avahi-utils` | `avahi-utils` |
| `gnome-network-displays` | Miracast Wi-Fi P2P TVs | `gnome-network-displays` | `gnome-network-displays` | `gnome-network-displays` | `gnome-network-displays` |
| `wayvnc` | VNC server & virtual headless extend | `wayvnc` | `wayvnc` | `wayvnc` | `wayvnc` |

## IPC Commands

```fish
inir inir-cast toggle
inir inir-cast open
inir inir-cast close
inir inir-cast windowed
inir inir-cast pin
inir inir-cast layout
inir inir-cast mode duplicate    # pcOnly | duplicate | extend | secondOnly
inir inir-cast cast browser      # browser | miracast | vnc
inir inir-cast stopCast
inir inir-cast refresh
inir inir-cast scan
```

## Compositor Keybind Examples

### Niri (`~/.config/niri/config.kdl`)

```kdl
binds {
    Mod+P repeat=false { spawn "env" "INIR_NO_CLI=1" "inir" "inir-cast" "toggle"; }
}
```

### Umbriel (`~/.config/umbriel/config.d/70-binds.toml`)

```toml
[[bind]]
chord = "Mod+P"
repeat = false
action = "spawn env INIR_NO_CLI=1 inir inir-cast toggle"
```

### Hyprland (`~/.config/hypr/hyprland.conf`)

```ini
bind = SUPER, P, exec, env INIR_NO_CLI=1 inir inir-cast toggle
```
