# iNiRPrint

A native CUPS/IPP printer manager and SANE scanner dashboard for iNiR on Niri and Wayland. Manage local and network printers across brands, control print queues, tune PPD options, drag-and-drop print files with saved presets, connect USB or Wi-Fi printers with distro-aware driver recommendations, and scan single- or multi-page PDFs (with optional OCR). Worn natively with **NiHiL**, **iRiS**, **Material (`ii`)**, and **Waffle**.

## Open it

- App launcher: **iNiRPrint**.
- Niri keybind (`~/.config/niri/config.d/70-binds.kdl`):
  ```kdl
  Mod+Ctrl+P { spawn "inir" "inirprint" "toggle"; }
  ```
- Close with its `×` button, `Escape`, or clicking outside the overlay panel.

## Pages & Shortcuts

| Shortcut | Page | What it does |
| :--- | :--- | :--- |
| `Alt+1` | **Printers** | Active printer status, real ink/toner levels & page count, RFC 8011/SNMP hardware alerts, quick toggles, 1-click Test PDF, and quick PPD defaults |
| `Alt+2` | **Queue** | Active print jobs & history; hold, resume, restart, cancel, move (`lpmove`), filter by printer, or clear queue |
| `Alt+3` | **Print** | Drag-and-drop single or multi-file printing, built-in & custom saved presets, copies, page range, duplex, grayscale, N-up, and Wayland clipboard print |
| `Alt+4` | **Options** | Dynamic PPD options (`lpoptions -l`) with Paper / Quality / Color tabs, search, user vs PolicyKit system scope, and reset |
| `Alt+5` | **Scanner** | SANE scanner discovery (filters webcams), hardware capabilities (`scanimage -A`), 75 DPI quick preview, brightness/contrast, PDF / multi-page PDF, optional Tesseract OCR & Ghostscript compact PDF, and 1-click photocopy |
| `Alt+6` | **Admin & CUPS** | Rename, URI, driver/custom `.ppd`, banners, user access lists, maintenance (Test PDF, nozzle check, head clean/align), panel position, optional floating indicator pill, desktop notifications, PolicyKit CUPS server settings, CUPS printer pools (Classes), remote IPP, and logs |

## IPC

```sh
inir inirprint toggle            # Open or close the panel
inir inirprint open
inir inirprint close
inir inirprint refresh
inir inirprint indicator         # Toggle optional floating status pill
inir inirprint windowed          # Toggle overlay / floating window mode
inir inirprint pin               # Pin overlay panel
inir inirprint sheet connect     # Open Connect Printer
inir inirprint sheet print       # Open Print Document
inir inirprint sheet options     # Open PPD Options
inir inirprint sheet admin       # Open Admin & CUPS
inir inirprint scan              # Launch detected SANE scanner app
inir inirprint preview           # Preview iNiR Shell Test Page PDF
inir inirprint testpage          # Print iNiR Shell Test Page PDF
```

## Dependencies

- **Core**: `cups`, `cups-filters`, `python3` (standard library only — zero `pip` packages).
- **Recommended**: `cups-pk-helper` (zero-`sudo` PolicyKit admin), `avahi` + `nss-mdns` (Wi-Fi/mDNS discovery), `sane` + `sane-airscan` (built-in scanner).
- **Optional**: `tesseract` (searchable PDF OCR), `ghostscript` (compact PDF), `gutenprint` / `hplip` / `ink` (chipped USB ink levels & hardware head cleaning), `wl-clipboard`, `libnotify`, `zenity` or `kdialog`, `simple-scan`, `smbclient`.

See the component's `README.md` for full per-distro (**Arch, Ubuntu/Debian, Fedora, openSUSE, NixOS**) and per-brand driver commands across 15 printer & scanner categories.

## Permissions & Storage

- `process`: runs the bundled pure-stdlib Python helpers (`cups_backend.py`) and standard system CLI tools (`lp`, `lpoptions`, `cancel`, `lpmove`, `busctl`, `scanimage`, `avahi-browse`, `notify-send`, `xdg-open`).
- `files`: reads files selected/dropped by the user for printing or custom `.ppd` setup, saves scanned documents to `~/Pictures/Scans`, and stores plugin options in `~/.config/inir/plugins/inirprint.json` and cache under `$XDG_CACHE_HOME/inirprint/`.
- Zero background timers while closed unless the user explicitly enables the optional Floating Status Indicator.

## Localization

Ships with complete **English (`en_US`)** and **Spanish (`es_419`)** catalogs (`372` keys).
