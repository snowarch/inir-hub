# iNiRPrint

![iNiRPrint Preview](preview.webp)

> **Native CUPS / IPP printer manager & SANE scanner dashboard for [iNiR Shell](https://github.com/snowarch/inir) on Niri & Wayland.**

**Version:** `1.0.3` · **License:** MIT · **Backend:** Pure Python stdlib (zero `pip` packages, zero root elevation in plugin) · **Families:** ANSi, NiHiL, iRiS, Material (`ii`), Waffle · **Languages:** English (`en_US`), Spanish (`es_419`)

---

## Table of Contents

- [Quick Start & Commands](#quick-start--commands)
- [Complete System Dependencies](#complete-system-dependencies)
- [Printer & Scanner Drivers by Brand / Type](#printer--scanner-drivers-by-brand--type)
- [Dashboard Pages & Options Explained](#dashboard-pages--options-explained)
- [Supported iNiR Families & Windowed Mode](#supported-inir-families--windowed-mode)
- [Storage, Privacy & Architecture](#storage-privacy--architecture)
- [Localization](#localization)
- [Troubleshooting](#troubleshooting)
- [Development & Testing](#development--testing)
- [License](#license)

---

## Quick Start & Commands

### Install
```bash
# Via iNiR Hub (once published)
inir hub install inirprint

# Manual install
git clone https://github.com/LATAR-web/inirprint.git ~/.local/share/inir/plugins/inirprint
inir restart
```

`iNiRPrint` also appears automatically in the app launcher of every supported family (clicking it runs `inir inirprint toggle`).

### IPC Commands
```bash
inir inirprint toggle            # Open or close the dashboard panel
inir inirprint open              # Open panel
inir inirprint close             # Close panel
inir inirprint refresh           # Refresh CUPS printers, alerts, ink levels & queues
inir inirprint indicator         # Toggle the optional floating status indicator pill
inir inirprint windowed          # Toggle between overlay surface and floating window mode
inir inirprint pin               # Pin or unpin the overlay panel
inir inirprint sheet connect     # Open Connect Printer (auto-discover USB/Wi-Fi/IP)
inir inirprint sheet print       # Open Print Document (drag & drop + presets)
inir inirprint sheet options     # Open PPD Options (paper, quality, color, duplex)
inir inirprint sheet admin       # Open Admin & CUPS (policies, pools, maintenance, server)
inir inirprint scan              # Launch the detected external SANE scanner app
inir inirprint preview           # Preview the minimal English iNiR Shell Test Page PDF
inir inirprint testpage          # Print the iNiR Shell Test Page PDF to the active printer
```

### Niri Keybind (`~/.config/niri/config.d/70-binds.kdl`)
```kdl
Mod+Ctrl+P { spawn "inir" "inirprint" "toggle"; }
```

### In-Panel Keyboard Shortcuts
| Shortcut | Action |
| :--- | :--- |
| `Alt+1` | Printers (Overview & quick controls) |
| `Alt+2` | Print Queue & History |
| `Alt+3` | Print Document (Drag & Drop + Presets + Clipboard) |
| `Alt+4` | PPD Print Options |
| `Alt+5` | SANE Scanner (PDF, Multi-page PDF, OCR, Preview) |
| `Alt+6` | Admin & CUPS (Policies, Pools, Maintenance & Server) |
| `Esc` | Close the panel |

---

## Complete System Dependencies

Only **CUPS** and **Python 3** are strictly required to view printers and queues. Installing the core and optional toolset unlocks zero-`sudo` PolicyKit administration, automatic USB/Wi-Fi discovery, SANE scanning, searchable OCR PDFs, USB/HPLIP ink gauges, hardware head cleaning, clipboard printing, and desktop notifications.

### Dependency Matrix
| Package / Tool | Role in `iNiRPrint` | Level |
| :--- | :--- | :--- |
| `cups` (`lp`, `lpoptions`, `cancel`, `lpmove`) | Core printing, `/run/cups/cups.sock` IPP socket, queues & PPD defaults | **Required** |
| `python3` | Pure-stdlib IPP, SNMP (RFC 3805/2790), PDF & SANE backend | **Required** |
| `cups-filters` | Universal PDF / PostScript / raster print filters | **Required** |
| `cups-pk-helper` | Zero-`sudo` PolicyKit admin (add/remove printers, CUPS Classes, server toggles) | **Recommended** |
| `avahi` + `nss-mdns` | Automatic Wi-Fi / LAN discovery (AirPrint / mDNS / Bonjour / IPP / SNMP companion match) | **Recommended** |
| `sane` (`scanimage`) + `sane-airscan` | Built-in scanner workspace (PDF, multi-page PDF, 75 DPI preview, photocopy) | **For Scanner** |
| `tesseract` + language data | Optional **Searchable PDF (OCR)** selectable text layer | Optional |
| `ghostscript` (`gs`) | Optional **Compact PDF** size optimization | Optional |
| `gutenprint` (`escputil`) / `hplip` / `ink` | Chipped USB/HPLIP ink levels & hardware head cleaning / alignment | Optional |
| `wl-clipboard` (`wl-paste`, `wl-copy`) | 1-click Wayland clipboard printing & copying install snippets | Optional |
| `libnotify` (`notify-send`) | Desktop notifications for job completion/failure & hardware alerts | Optional |
| `zenity` or `kdialog` | Native file chooser for printing documents & picking custom `.ppd` files | Optional |
| `simple-scan` / `skanpage` / `epsonscan2` | External GUI scanner app shortcut | Optional |
| `smbclient` / `samba` | Printing to Windows / Samba shared printers (`smb://`) | Optional |

### Base Install by Distro (Core + All Optional Tools)

#### Arch Linux / CachyOS / EndeavourOS
```bash
# Core printing, PolicyKit admin, mDNS discovery & SANE scanning
pacman -S cups cups-filters cups-pk-helper avahi nss-mdns sane sane-airscan

# Optional power features (OCR, compact PDF, clipboard, notifications, file picker, scanner app)
pacman -S tesseract tesseract-data-eng tesseract-data-spa ghostscript wl-clipboard libnotify zenity simple-scan

# Enable services & groups (log out and back in after usermod)
# Enable and start the cups and avahi-daemon system services
usermod -aG lp,scanner "$USER"
```

#### Ubuntu / Debian / Pop!_OS / Linux Mint
```bash
# Core printing, PolicyKit admin, mDNS discovery & SANE scanning
apt update
apt install cups cups-filters cups-pk-helper avahi-daemon libnss-mdns sane-utils sane-airscan

# Optional power features
apt install tesseract-ocr tesseract-ocr-eng tesseract-ocr-spa ghostscript wl-clipboard libnotify-bin zenity simple-scan

# Enable services & groups
# Enable and start the cups and avahi-daemon system services
usermod -aG lp,lpadmin,scanner "$USER"
```

#### Fedora / Nobara / RHEL
```bash
# Core printing, PolicyKit admin, mDNS discovery & SANE scanning
dnf install cups cups-filters cups-pk-helper avahi nss-mdns sane-backends sane-airscan

# Optional power features
dnf install tesseract tesseract-langpack-eng tesseract-langpack-spa ghostscript wl-clipboard libnotify zenity simple-scan

# Enable services & groups
# Enable and start the cups and avahi-daemon system services
usermod -aG lp,scanner "$USER"
```

#### openSUSE (Tumbleweed / Leap)
```bash
# Core printing, PolicyKit admin, mDNS discovery & SANE scanning
zypper install cups cups-filters cups-pk-helper avahi nss-mdns sane-backends sane-airscan

# Optional power features
zypper install tesseract-ocr tesseract-ocr-traineddata-english tesseract-ocr-traineddata-spanish ghostscript wl-clipboard libnotify-tools zenity simple-scan

# Enable services & groups
# Enable and start the cups and avahi-daemon system services
usermod -aG lp,scanner "$USER"
```

#### NixOS (`configuration.nix` / hardware module)
```nix
{ pkgs, ... }:
{
  services.printing = {
    enable = true;
    browsing = true;
    browsed.enable = true;
    drivers = with pkgs; [
      gutenprint
      # Add brand-specific drivers from the section below as needed
    ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  hardware.sane = {
    enable = true;
    openFirewall = true;
    extraBackends = with pkgs; [ sane-airscan ];
  };

  users.users.<your-user>.extraGroups = [ "lp" "scanner" ];

  environment.systemPackages = with pkgs; [
    simple-scan
    tesseract    # Searchable PDF (OCR)
    ghostscript  # Compact PDF optimization
    wl-clipboard # Clipboard print & copy snippets
    libnotify    # Desktop print & hardware notifications
    zenity       # Native file & .ppd picker
  ];
}
```

---

## Printer & Scanner Drivers by Brand / Type

Modern Wi-Fi and Ethernet printers (2015+) usually work **driverless** via **IPP Everywhere / AirPrint / Mopria** and **SANE AirScan / eSCL**. For USB printers, older models, laser/thermal printers, or brand-specific maintenance tools, install the packages for your printer below.

### 1. Driverless / Modern Wi-Fi, Ethernet & IPP-USB Printers (All Brands)
Works out of the box with most modern HP, Epson, Brother, Canon, Xerox, Ricoh, Kyocera, and Lexmark devices.
- **Arch:** `pacman -S cups cups-filters avahi nss-mdns ipp-usb sane-airscan`
- **Ubuntu / Debian:** `apt install cups cups-filters avahi-daemon ipp-usb sane-airscan`
- **Fedora:** `dnf install cups cups-filters avahi ipp-usb sane-airscan`
- **openSUSE:** `zypper install cups cups-filters avahi ipp-usb sane-airscan`
- **NixOS:** `services.printing.enable = true; services.ipp-usb.enable = true; services.avahi = { enable = true; nssmdns4 = true; }; hardware.sane.extraBackends = [ pkgs.sane-airscan ];`

### 2. Epson (EcoTank L / ET, Expression XP, WorkForce WF, Stylus, SureColor)
- **Printing:** `epson-escpr` (ESC/P-R), `epson-escpr2` (newer models), `gutenprint` (fallback + `escputil` for chipped USB ink & head cleaning)
- **Scanning:** `sane-airscan` (Wi-Fi / WSD), `epsonds` (built into `sane`), `epsonscan2` (official Epson USB/network backend; open UDP port `3289` for ENPC discovery)
- **Arch:**
  ```bash
  pacman -S gutenprint cups-filters sane-airscan
  yay -S epson-inkjet-printer-escpr epson-inkjet-printer-escpr2 epsonscan2
  ```
- **Ubuntu / Debian:** `apt install printer-driver-escpr printer-driver-gutenprint escputil sane-airscan`
- **Fedora:** `dnf install epson-inkjet-printer-escpr gutenprint-cups gutenprint-extras sane-airscan`
- **openSUSE:** `zypper install epson-inkjet-printer-escpr gutenprint sane-airscan`
- **NixOS:**
  ```nix
  services.printing.drivers = with pkgs; [ epson-escpr epson-escpr2 gutenprint ];
  hardware.sane.extraBackends = with pkgs; [
    sane-airscan
    (epsonscan2.override { withNonFreePlugins = true; })
  ];
  networking.firewall.allowedUDPPorts = [ 3289 ]; # Epson ENPC network scan discovery
  environment.systemPackages = with pkgs; [ gutenprint ink ]; # exposes escputil & ink
  ```

### 3. HP (DeskJet, LaserJet, OfficeJet, ENVY, Smart Tank, Neverstop, PageWide, Photosmart)
- **Printing, Scanning & Maintenance:** `hplip` (`hpcups` driver, `hpaio` SANE scanner backend, `hp-levels` ink/toner, `hp-clean`, `hp-align`). Some LaserJet models require the proprietary HP plugin (`hp-plugin` / `hplipWithPlugin` on NixOS).
- **Arch:** `pacman -S hplip python-pyqt5 cups-filters sane-airscan` *(run `hp-plugin` if your LaserJet needs the binary plugin)*
- **Ubuntu / Debian:** `apt install hplip printer-driver-hpcups hplip-gui libsane-hpaio sane-airscan`
- **Fedora:** `dnf install hplip hplip-gui libsane-hpaio sane-airscan`
- **openSUSE:** `zypper install hplip hplip-sane sane-airscan`
- **NixOS:**
  ```nix
  services.printing.drivers = with pkgs; [ hplip ]; # or hplipWithPlugin
  hardware.sane.extraBackends = with pkgs; [ hplip sane-airscan ];
  environment.systemPackages = with pkgs; [ hplip ]; # exposes hp-levels, hp-clean, hp-align
  ```

### 4. Brother (HL, DCP, MFC — Monochrome & Color Laser / Inkjet)
- **Printing:** `brlaser` (monochrome laser), `brgenml1` (generic Brother ML1), or IPP Everywhere (modern Wi-Fi models)
- **Scanning:** `sane-airscan` (modern models) or `brscan4` / `brscan5` (older USB/network models)
- **Arch:** `pacman -S cups-filters sane-airscan` + AUR: `yay -S brlaser brscan4` *(or `brscan5`)*
- **Ubuntu / Debian:** `apt install printer-driver-brlaser printer-driver-gutenprint sane-airscan`
- **Fedora:** `dnf install printer-driver-brlaser gutenprint-cups sane-airscan`
- **openSUSE:** `zypper install brlaser gutenprint sane-airscan`
- **NixOS:**
  ```nix
  services.printing.drivers = with pkgs; [ brlaser brgenml1lpr brgenml1cupswrapper gutenprint ];
  hardware.sane.extraBackends = with pkgs; [ sane-airscan ];
  # Optional legacy USB scanner module: hardware.sane.brscan4.enable = true; (or brscan5.enable = true;)
  ```

### 5. Canon (PIXMA, MegaTank G-Series, MAXIFY, imageCLASS, imageRUNNER, SELPHY)
- **Printing:** `cnijfilter2` (PIXMA/MegaTank IJ), `canon-cups-ufr2` / `cnrdrvcups-lb` (imageCLASS/UFR II laser), `gutenprint`
- **Scanning & Ink:** `pixma` (built into `sane`), `sane-airscan`, `ink` (`libinklevel` over USB & Canon `bjnp://`)
- **Arch:** `pacman -S gutenprint cups-filters sane-airscan` + AUR: `yay -S cnijfilter2 cnrdrvcups-lb ink`
- **Ubuntu / Debian:** `apt install printer-driver-gutenprint ink sane-airscan`
- **Fedora:** `dnf install gutenprint-cups sane-airscan`
- **openSUSE:** `zypper install gutenprint sane-airscan`
- **NixOS:**
  ```nix
  services.printing.drivers = with pkgs; [ cnijfilter2 canon-cups-ufr2 gutenprint ];
  hardware.sane.extraBackends = with pkgs; [ sane-airscan ];
  environment.systemPackages = with pkgs; [ ink ];
  ```

### 6. Samsung (Xpress, ProXpress, ML, SCX, CLP, CLX)
- **Printing:** `splix` (open-source SPL / SPLc) or `samsung-unified-linux-driver` (ULD)
- **Scanning:** `xerox_mfp` (built into `sane`) + `sane-airscan`
- **Arch:** `pacman -S splix cups-filters sane-airscan` *(or AUR: `samsung-unified-driver`)*
- **Ubuntu / Debian:** `apt install printer-driver-splix cups-filters sane-airscan`
- **Fedora:** `dnf install splix cups-filters sane-airscan`
- **openSUSE:** `zypper install splix cups-filters sane-airscan`
- **NixOS:** `services.printing.drivers = with pkgs; [ splix samsung-unified-linux-driver ];`

### 7. Xerox (Phaser, WorkCentre, VersaLink, AltaLink)
- **Printing:** IPP Everywhere, PostScript/Foomatic, `splix` (Samsung-engine Phaser models), `gutenprint`
- **Scanning:** `xerox_mfp` (built into `sane`) + `sane-airscan`
- **Arch:** `pacman -S cups-filters splix gutenprint foomatic-db-engine foomatic-db-ppds sane-airscan`
- **Ubuntu / Debian:** `apt install cups-filters printer-driver-splix printer-driver-gutenprint foomatic-db-compressed-ppds sane-airscan`
- **Fedora:** `dnf install cups-filters splix gutenprint-cups foomatic-db-ppds sane-airscan`
- **openSUSE:** `zypper install cups-filters splix gutenprint OpenPrintingPPDs-postscript sane-airscan`
- **NixOS:** `services.printing.drivers = with pkgs; [ splix gutenprint foomatic-db-ppds ];`

### 8. Kyocera (ECOSYS, TASKalfa)
- **Printing:** Kyocera KPDL (PostScript), IPP Everywhere, `foomatic-db-ppds`, or official Kyocera `.ppd` via **Connect → Custom .ppd file**
- **Arch:** `pacman -S cups-filters foomatic-db-engine foomatic-db-ppds sane-airscan`
- **Ubuntu / Debian:** `apt install cups-filters foomatic-db-compressed-ppds openprinting-ppds sane-airscan`
- **Fedora:** `dnf install cups-filters foomatic-db-ppds sane-airscan`
- **openSUSE:** `zypper install cups-filters foomatic-filters OpenPrintingPPDs-postscript sane-airscan`
- **NixOS:** `services.printing.drivers = with pkgs; [ foomatic-db-ppds cups-filters ];`

### 9. Ricoh / Lanier / Savin (Aficio, SP, MP, IM C)
- **Printing:** IPP Everywhere, PostScript / PDF, `openprinting-ppds` / `foomatic-db-ppds`, `gutenprint`
- **Arch:** `pacman -S cups-filters foomatic-db-engine foomatic-db-ppds gutenprint sane-airscan`
- **Ubuntu / Debian:** `apt install cups-filters openprinting-ppds printer-driver-gutenprint sane-airscan`
- **Fedora:** `dnf install cups-filters foomatic-db-ppds gutenprint-cups sane-airscan`
- **openSUSE:** `zypper install cups-filters OpenPrintingPPDs-postscript gutenprint sane-airscan`
- **NixOS:** `services.printing.drivers = with pkgs; [ foomatic-db-ppds gutenprint ];`

### 10. Lexmark
- **Printing:** IPP Everywhere, PostScript (`foomatic-db-ppds`), `gutenprint`, or official `.ppd`
- **Arch:** `pacman -S cups-filters foomatic-db-engine foomatic-db-ppds gutenprint sane-airscan`
- **Ubuntu / Debian:** `apt install cups-filters foomatic-db-compressed-ppds printer-driver-gutenprint sane-airscan`
- **Fedora:** `dnf install cups-filters foomatic-db-ppds gutenprint-cups sane-airscan`
- **openSUSE:** `zypper install cups-filters gutenprint sane-airscan`
- **NixOS:** `services.printing.drivers = with pkgs; [ foomatic-db-ppds gutenprint ];`

### 11. Pantum (P-Series, M-Series)
- **Printing:** IPP Everywhere (modern Wi-Fi models) or custom Pantum `.ppd` via **Connect → Custom .ppd file**
- **Arch:** `pacman -S cups-filters sane-airscan` *(or AUR: `pantum-driver`)*
- **Ubuntu / Debian / Fedora / openSUSE / NixOS:** Use IPP Everywhere or download the Linux `.ppd` from [Pantum Support](https://global.pantum.com/support/download/driver/) and pick it in **Connect → Custom .ppd file**.

### 12. OKI, Konica Minolta, Sharp & Toshiba (Office MFPs)
- **Arch:** `pacman -S cups-filters foomatic-db-engine foomatic-db-ppds gutenprint`
- **Ubuntu / Debian:** `apt install cups-filters foomatic-db-compressed-ppds openprinting-ppds printer-driver-gutenprint`
- **Fedora:** `dnf install cups-filters foomatic-db-ppds gutenprint-cups`
- **openSUSE:** `zypper install cups-filters OpenPrintingPPDs-postscript gutenprint`
- **NixOS:** `services.printing.drivers = with pkgs; [ foomatic-db-ppds gutenprint ];`

### 13. Thermal & Label Printers (Zebra, DYMO, Brother QL / P-Touch, Rollo, Munbyn)
- **Zebra (ZPL / EPL):** Built into `cups` + `cups-filters` on all distros (choose Zebra ZPL/EPL in **Connect**).
- **DYMO LabelWriter:**
  - **Arch:** `yay -S dymo-cups-drivers`
  - **Ubuntu / Debian:** `apt install printer-driver-dymo`
  - **Fedora / openSUSE:** Install `dymo-cups-drivers` or select the `.ppd` in **Connect → Custom .ppd file**
  - **NixOS:** `services.printing.drivers = with pkgs; [ dymo-cups-drivers ];`
- **Brother QL / P-Touch:**
  - **Arch:** `pacman -S cups-filters` *(AUR: `brother-ql-cups` / `ptouch-driver`)*
  - **Ubuntu / Debian / Fedora:** `printer-driver-ptouch`
  - **NixOS:** `services.printing.drivers = with pkgs; [ ptouch-driver ];`
- **Rollo / Munbyn / Generic 4×6 Thermal:** Load the vendor `.ppd` via **Connect → Custom .ppd file**.

### 14. Windows / Samba Shared Printers (`smb://`)
Use the **SMB** URI template in **Connect Printer** (`smb://host/share`):
- **Arch:** `pacman -S smbclient`
- **Ubuntu / Debian:** `apt install smbclient`
- **Fedora / openSUSE:** `samba-client`
- **NixOS:** `environment.systemPackages = with pkgs; [ samba ];`

### 15. Virtual PDF Printer (`CUPS-PDF`)
Prints any document directly to a PDF file:
- **Arch / Fedora / openSUSE:** `cups-pdf`
- **Ubuntu / Debian:** `printer-driver-cups-pdf`
- **NixOS:** `services.printing.drivers = with pkgs; [ cups-pdf-to-pdf ];`

---

## Dashboard Pages & Options Explained

### 1. Printers (Overview)
- **Multi-printer switcher bar**: Automatically appears across all printer tabs whenever 2+ printers are configured (with `★` marking the default printer).
- **Device hero card**: Live state badge (`Ready`, `Printing`, `Paused`, `Rejecting`), brand & driver info, URI, and 1-click **Print document**, **Print test PDF**, **Preview PDF**, and **Set default** actions.
- **Real ink & toner gauges**: Displays strictly measured percentages (`0–100%`) from CUPS IPP `marker-levels`, **SNMP RFC 3805** (`prtMarkerSuppliesTable`), or chipped cartridge CLIs (`hp-levels`, `escputil`, `ink`). Intentionally hidden on sensorless refillable tank printers (EcoTank / MegaTank / Smart Tank) so fake percentages are never shown.
- **Live hardware alerts (RFC 8011 + SNMP RFC 3805 / 2790)**: Automatically flags **Out of paper**, **Low paper**, **Paper jam**, **Empty / low ink or toner** (with exact color & %), **Waste ink/toner container full**, **Cover or door open**, **Output tray full**, **Offline**, **Driver filter error**, and **Paused** (with 1-click **Resume**). Even USB-added printers automatically query their LAN companion IP via mDNS when also connected to Wi-Fi.
- **Quick switches & Quick PPD Defaults**: Animated switches for **Printer enabled**, **Accepting jobs**, and **Share on LAN**, plus 1-click cycling pills for **Paper**, **Mode**, **Quality**, and **Duplex** across IPP Everywhere, HP, Brother, Canon, Samsung, Xerox, Kyocera, Ricoh, and Epson PPDs.

### 2. Queue & History
- Switch between **Active** and **History** jobs, filter by **All printers** or **This printer**, and **Hold**, **Resume**, **Restart**, **Cancel**, **Move to another printer** (`lpmove`), or **Clear queue**.

### 3. Print Document
- **Drag & drop** single or multiple PDFs, images, or text files directly onto the Document card (multi-file drops print together in one `lp` call), pick files via native dialog (`zenity`/`kdialog`), or reuse **Recent files**.
- **Print Presets**: 4 built-in profiles (**Standard**, **Eco draft**, **Photo / Fit**, **2-up duplex**) plus custom saved presets stored per user.
- **Layout controls**: Copies (`1–99`), page ranges (`1-3,5`), 1-sided / Duplex (Long / Short), Grayscale, Portrait / Landscape, N-up (`1 / 2 / 4 per sheet`), Fit to page, and 1-click **Print clipboard** (`wl-paste`).

### 4. PPD Options
- Reads real per-printer capabilities via `lpoptions -l` with category filters (**All**, **Paper**, **Quality**, **Color**), instant search, numeric steppers, **User vs System-wide (PolicyKit)** scope switch, and **Reset** to defaults.

### 5. SANE Scanner
- Auto-discovers USB & network SANE scanners (automatically filtering out `v4l:` webcams), queries real hardware capabilities (`scanimage -A`), and **auto-failovers** across backends (`AirScan / eSCL`, `hpaio`, `pixma`, `brscan`, `epsonds`, `epsonscan2`) if an ID goes stale or a USB lock occurs.
- **Quick 75 DPI inline Preview**, **Brightness / Contrast** steppers, **Cancel** scan anytime, **PDF / PNG / JPEG / TIFF** output, **Multi-page PDF** batch builder, optional **Searchable PDF (Tesseract OCR)** with auto-detected language presets (`ENG+SPA`, `ENG`, `SPA`, etc.), optional **Compact PDF (Ghostscript)**, **Open automatically**, **Scans folder** shortcut, and 1-click **Copy / Print** photocopy.

### 6. Connect Printer
- **Live 5s Auto-watch** (runs strictly while the Connect page and panel are open) that badges already-connected printers by exact USB serial or network URI.
- Quick `IPP / Socket / LPD / SMB` templates + **Test IP** TCP port reachability check (`631`, `9100`, `515`, `80`).
- **Distro-aware Driver Advisor**: Recommends the exact package command for your Linux distribution only when a matching local driver is missing; collapses cleanly when the exact driver is already installed.
- Choose **Installed / Search PPD**, **Driverless (IPP Everywhere)**, or **Custom `.ppd` / `.ppd.gz` file**, with an optional **Print test PDF on connect** toggle and **Preview PDF** button.

### 7. Admin & CUPS
- **General & URI**: Rename queue, edit description/location/URI/error policy, and switch drivers or upload a custom `.ppd`.
- **Policies & Access**: Configure start/end banner sheets and per-user allow/deny policies.
- **Maintenance**: Preview/print the minimal English vector **iNiR Shell Test PDF**, run universal CMYK **Nozzle check**, **Clean printheads** (`escputil` / `hp-clean`), **Align printheads** (`hp-align`), clear queue, or remove printer.
- **Server & Pools**:
  - **System health badges** & copyable distro install hints for any missing optional tools.
  - **Panel position**: `Auto`, `Center`, `Left`, `Right`, `Top`, or `Bottom`.
  - **Floating status indicator** *(off by default)*: Toggleable compact status pill with 6 positions (`Top/Bottom × Left/Center/Right`) and **Only when active / alert** auto-hide mode.
  - **Desktop notifications**: Toggle native `notify-send` alerts for completed/failed print jobs, scans, and hardware alerts (out of paper, jam, cover open, low ink).
  - **CUPS Server PolicyKit switches**: Share local printers, allow LAN access, remote admin, users cancel any job, debug logging.
  - **CUPS Printer Pools (Classes)**: Create failover/load-balanced printer pools and add/remove member printers.
  - **Remote IPP Server (`host:port`)**, CUPS Web UI / Admin links, and live CUPS error logs.

---

## Supported iNiR Families & Windowed Mode

| Family | Overlay Surface | Floating Window Mode |
| :--- | :--- | :--- |
| **ANSi** | Broken-line `AnsiPrintFrame` + native compositor blur + `[x]/[ ]` switches + character-cell ink gauges + draw/fade reveal | Frameless terminal `AnsiPrintFrame` window honoring `FamilyStyle` & `ansi.look.*` |
| **NiHiL** | `NGlass` + native compositor blur (`ext-background-effect`) + `NFold` | `NGlass` self-rendered frosted glass shader (`blurArea: "widgets"`) — zero compositor rules required |
| **iRiS** | `IrisMorphSurface` + `IrisFrame` bubble/island join | Clean opaque `IrisStyle.surface` window |
| **Material (`ii`)** | Material 3 card surface + `Appearance` palette | Clean Material card window |
| **Waffle** | Waffle acrylic card surface + `Looks` tokens | Clean Waffle surface window |

---

## Storage, Privacy & Architecture

- **User options**: Saved exclusively in `~/.config/inir/plugins/inirprint.json` via `FileView` + `JsonAdapter` (never modifies iNiR's `config.json` or any family's files).
- **Temporary cache**: Preview images, multi-page scan batches, and short-lived local LAN/ink caches live under `$XDG_CACHE_HOME/inirprint/` (`~/.cache/inirprint/`).
- **Zero idle cost**: All timers and polling stop completely when the panel is closed (and the optional floating status indicator is disabled by default).
- **Permissions**: Declares `process` and `files`. Uses Python standard library only, zero root elevation in plugin, zero analytics, and zero external internet requests (only local CUPS Unix socket and local LAN IPP/SNMP/mDNS when interacting with local printers).

---

## Localization

- Ships with complete (`369/369` keys) **English (`en_US`)** and **Spanish (`es_419`)** catalogs under `translations/`.
- The backend speaks binary IPP and runs `scanimage` with `LC_ALL=C`, making it completely immune to OS locale differences.
- **Adding a language**: Copy `translations/en_US.json` to `translations/<locale>.json` (e.g. `pt_BR.json`, `fr_FR.json`, `de_DE.json`, `ja_JP.json`, `zh_CN.json`, `ru_RU.json`) and translate every key. iNiR loads it automatically based on the user's locale.

---

## Troubleshooting

- **Scanner reports `Device busy` or `Error during device I/O`**: Close any other open scanner app (such as `simple-scan` / Document Scanner) holding the USB handle, or select **AirScan / eSCL** in the scanner list. If the printer firmware itself is stuck in `Processing`, press **Stop/Cancel** on the printer or power-cycle it once.
- **Administration toggles are disabled**: Install `cups-pk-helper` and make sure a PolicyKit authentication agent is running.
- **USB printer or scanner not detected / permission denied**: Add your user to the `lp` and `scanner` groups, then log out and back in.
- **Ink bars not shown on refillable tank printers**: EcoTank, MegaTank, and Smart Tank printers without optical sensors do not report electronic percentages; `iNiRPrint` hides ink bars rather than inventing fake numbers while still reporting live hardware alerts (out of paper, jam, cover open). For chipped cartridge/toner printers, install `gutenprint` (`escputil`), `hplip` (`hp-levels`), or `ink`; network printers with sensors report automatically via IPP or SNMP (UDP `161`).

---

## Development & Testing

Run the pure-stdlib unit test suite (no printer hardware required):
```bash
python3 -W default -m unittest discover -s scripts -v
```

---

## License

MIT © [LATAR-web](https://github.com/LATAR-web)
