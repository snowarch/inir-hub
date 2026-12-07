#!/usr/bin/env python3
"""Distro-aware printer driver advisor, PPD matcher, and network reachability probe (stdlib only)."""

import os
import re
import shutil
import socket
import subprocess
from urllib.parse import urlparse

USB_PRINTER_VENDORS = {
    "04b8": "Epson",
    "03f0": "HP",
    "04f9": "Brother",
    "04a9": "Canon",
    "04e8": "Samsung",
    "0924": "Xerox",
    "0482": "Kyocera",
    "05ca": "Ricoh",
    "043d": "Lexmark",
    "06bc": "OKI",
    "1f6f": "Pantum",
    "04a5": "BenQ",
    "0922": "DYMO",
    "0a5f": "Zebra",
}

BRAND_DRIVER_DB = {
    "Epson": {
        "summary": "Epson ESC/P-R (EcoTank / Expression / WorkForce) + Gutenprint fallback",
        "url": "https://download.ebz.epson.net/dsc/search/01/search/?OSC=LX",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ epson-escpr epson-escpr2 gutenprint ];",
            "arch": "pacman -S epson-inkjet-printer-escpr gutenprint cups-filters",
            "fedora": "dnf install epson-inkjet-printer-escpr gutenprint-cups",
            "debian": "apt install printer-driver-escpr printer-driver-gutenprint",
            "opensuse": "zypper install epson-inkjet-printer-escpr gutenprint",
        },
        "ppdHints": ["escpr", "epson"],
    },
    "HP": {
        "summary": "HPLIP (HP Linux Imaging & Printing) or IPP Everywhere",
        "url": "https://developers.hp.com/hp-linux-imaging-and-printing",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ hplip ];",
            "arch": "pacman -S hplip python-pyqt5 cups-filters",
            "fedora": "dnf install hplip hplip-gui",
            "debian": "apt install hplip printer-driver-hpcups",
            "opensuse": "zypper install hplip",
        },
        "ppdHints": ["hpcups", "hpijs", "hp"],
    },
    "Brother": {
        "summary": "brlaser (monochrome laser), brgenml1 or IPP Everywhere",
        "url": "https://support.brother.com/g/b/oslist.aspx?c=us&lang=en",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ brlaser brgenml1lpr brgenml1cupswrapper ];",
            "arch": "pacman -S brlaser cups-filters",
            "fedora": "dnf install printer-driver-brlaser",
            "debian": "apt install printer-driver-brlaser",
            "opensuse": "zypper install brlaser",
        },
        "ppdHints": ["brlaser", "brother"],
    },
    "Canon": {
        "summary": "Canon IJ / UFR II (cnijfilter2 / cnrdrvcups-lb) + Gutenprint",
        "url": "https://www.openprinting.org/printers/manufacturer/Canon",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ cnijfilter2 canon-cups-ufr2 gutenprint ];",
            "arch": "pacman -S gutenprint cups-filters  # or AUR: cnijfilter2",
            "fedora": "dnf install gutenprint-cups",
            "debian": "apt install printer-driver-gutenprint",
            "opensuse": "zypper install gutenprint",
        },
        "ppdHints": ["cnij", "canon", "gutenprint"],
    },
    "Samsung": {
        "summary": "SpliX (SPL/SPLc laser printers) or Samsung Unified Linux Driver",
        "url": "https://www.openprinting.org/printers/manufacturer/Samsung",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ splix samsung-unified-linux-driver ];",
            "arch": "pacman -S splix",
            "fedora": "dnf install splix",
            "debian": "apt install printer-driver-splix",
            "opensuse": "zypper install splix",
        },
        "ppdHints": ["splix", "samsung"],
    },
    "Xerox": {
        "summary": "IPP Everywhere (driverless) + PostScript / Gutenprint / SpliX",
        "url": "https://www.support.xerox.com/",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ gutenprint splix cups-filters ];",
            "arch": "pacman -S cups-filters gutenprint splix foomatic-db-engine",
            "fedora": "dnf install cups-filters gutenprint-cups splix foomatic",
            "debian": "apt install cups-filters printer-driver-gutenprint printer-driver-splix",
            "opensuse": "zypper install cups-filters gutenprint splix",
        },
        "ppdHints": ["xerox", "everywhere", "splix"],
    },
    "Kyocera": {
        "summary": "Kyocera KPDL (PostScript) / IPP Everywhere + Foomatic",
        "url": "https://www.kyoceradocumentsolutions.com/support/",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ cups-filters foomatic-db-ppds ];",
            "arch": "pacman -S cups-filters foomatic-db-engine foomatic-db-ppds",
            "fedora": "dnf install cups-filters foomatic-db-ppds",
            "debian": "apt install cups-filters foomatic-db-compressed-ppds",
            "opensuse": "zypper install cups-filters foomatic-filters",
        },
        "ppdHints": ["kyocera", "kpdl", "everywhere"],
    },
    "Ricoh": {
        "summary": "Ricoh PostScript / PDF / IPP Everywhere + OpenPrinting PPDs",
        "url": "https://www.openprinting.org/printers/manufacturer/Ricoh",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ cups-filters foomatic-db-ppds gutenprint ];",
            "arch": "pacman -S cups-filters foomatic-db-engine foomatic-db-ppds",
            "fedora": "dnf install cups-filters foomatic-db-ppds",
            "debian": "apt install cups-filters openprinting-ppds",
            "opensuse": "zypper install cups-filters OpenPrintingPPDs-postscript",
        },
        "ppdHints": ["ricoh", "everywhere", "postscript"],
    },
    "Lexmark": {
        "summary": "IPP Everywhere (AirPrint/Mopria) + PostScript / Gutenprint",
        "url": "https://support.lexmark.com/",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ cups-filters gutenprint ];",
            "arch": "pacman -S cups-filters gutenprint foomatic-db-engine",
            "fedora": "dnf install cups-filters gutenprint-cups",
            "debian": "apt install cups-filters printer-driver-gutenprint",
            "opensuse": "zypper install cups-filters gutenprint",
        },
        "ppdHints": ["lexmark", "everywhere"],
    },
    "Pantum": {
        "summary": "IPP Everywhere (Wi-Fi models) or Pantum Linux driver (.ppd)",
        "url": "https://global.pantum.com/support/download/driver/",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ cups-filters ]; # or custom .ppd from Pantum",
            "arch": "pacman -S cups-filters  # or AUR: pantum-driver",
            "fedora": "dnf install cups-filters",
            "debian": "apt install cups-filters",
            "opensuse": "zypper install cups-filters",
        },
        "ppdHints": ["pantum", "everywhere"],
    },
    "Zebra": {
        "summary": "Built-in CUPS Zebra ZPL / EPL label printer drivers",
        "url": "https://www.zebra.com/us/en/support-downloads.html",
        "packages": {
            "nixos": "services.printing.enable = true; # ZPL/EPL included in CUPS",
            "arch": "pacman -S cups cups-filters",
            "fedora": "dnf install cups cups-filters",
            "debian": "apt install cups cups-filters",
            "opensuse": "zypper install cups cups-filters",
        },
        "ppdHints": ["zebra", "zpl", "epl"],
    },
    "DYMO": {
        "summary": "DYMO LabelWriter CUPS drivers",
        "url": "https://www.openprinting.org/printers/manufacturer/DYMO",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ dymo-cups-drivers ];",
            "arch": "pacman -S cups-filters  # or AUR: dymo-cups-drivers",
            "fedora": "dnf install cups-filters",
            "debian": "apt install printer-driver-dymo",
            "opensuse": "zypper install cups-filters",
        },
        "ppdHints": ["dymo", "labelwriter"],
    },
    "Generic": {
        "summary": "IPP Everywhere (driverless AirPrint / Mopria) + Gutenprint + Foomatic",
        "url": "https://www.openprinting.org/printers",
        "packages": {
            "nixos": "services.printing.drivers = with pkgs; [ gutenprint cups-filters ];",
            "arch": "pacman -S cups-filters gutenprint foomatic-db-engine",
            "fedora": "dnf install cups-filters gutenprint-cups foomatic",
            "debian": "apt install cups-filters printer-driver-gutenprint foomatic-db",
            "opensuse": "zypper install cups-filters gutenprint",
        },
        "ppdHints": ["everywhere", "gutenprint"],
    },
}


def detect_distro() -> dict:
    info = {"id": "linux", "family": "debian", "pretty": "Linux"}
    if not os.path.isfile("/etc/os-release"):
        return info
    kv = {}
    try:
        with open("/etc/os-release", "r", encoding="utf-8", errors="replace") as fh:
            for line in fh:
                if "=" in line:
                    k, v = line.strip().split("=", 1)
                    kv[k] = v.strip('"').strip("'")
    except OSError:
        return info
    did = kv.get("ID", "linux").lower()
    like = kv.get("ID_LIKE", "").lower()
    pretty = kv.get("PRETTY_NAME", did)
    if did == "nixos":
        fam = "nixos"
    elif did in ("arch", "cachyos", "endeavouros", "manjaro") or "arch" in like:
        fam = "arch"
    elif did in ("fedora", "rhel", "centos", "nobara") or "fedora" in like:
        fam = "fedora"
    elif "suse" in did or "suse" in like:
        fam = "opensuse"
    else:
        fam = "debian"
    return {"id": did, "family": fam, "pretty": pretty}


def detect_brand_name(text: str) -> str:
    low = (text or "").lower()
    for name in ("Epson", "HP", "Brother", "Canon", "Samsung", "Xerox", "Kyocera", "Ricoh", "Lexmark", "Pantum", "Zebra", "DYMO", "OKI"):
        if name.lower() in low:
            return name if name in BRAND_DRIVER_DB else "Generic"
    if any(k in low for k in ("hewlett", "deskjet", "laserjet", "officejet", "envy", "smart tank", "smarttank", "neverstop", "pagewide", "photosmart", "hpaio")):
        return "HP"
    if any(k in low for k in ("ecotank", "workforce", "stylus", "surecolor", "escpr")):
        return "Epson"
    if any(k in low for k in ("pixma", "imageclass", "imagerunner", "maxify", "selphy", "bjnp", "cnij")):
        return "Canon"
    if any(k in low for k in ("dcp-", "mfc-", "hl-l", "hl-", "brlaser")):
        return "Brother"
    if any(k in low for k in ("xpress", "proxpress", "scx-", "ml-", "clp-", "clx-", "splix")):
        return "Samsung"
    if any(k in low for k in ("phaser", "workcentre", "versalink")):
        return "Xerox"
    if any(k in low for k in ("ecosys", "taskalfa")):
        return "Kyocera"
    if any(k in low for k in ("aficio",)):
        return "Ricoh"
    if any(k in low for k in ("labelwriter",)):
        return "DYMO"
    return "Generic"


def score_ppd(ppd_entry: dict, model_text: str, brand: str, is_network: bool) -> int:
    ppd = str(ppd_entry.get("ppd") or "").lower()
    mm = str(ppd_entry.get("makeModel") or "").lower()
    make = str(ppd_entry.get("make") or "").lower()
    if ppd == "everywhere":
        return 85 if is_network else 20

    tokens = [t for t in re.findall(r"[a-z0-9]+", (model_text or "").lower()) if len(t) >= 2]
    model_nums = [t for t in tokens if any(ch.isdigit() for ch in t)]
    score = 0
    if brand != "Generic" and (brand.lower() in make or brand.lower() in mm):
        score += 20
    for tok in tokens:
        if tok in mm:
            score += 18 if any(ch.isdigit() for ch in tok) else 8
        elif tok in ppd:
            score += 12
    # Exact numeric model match bonus (e.g. L3150, M2070, HL-L2350DW)
    for num in model_nums:
        if re.search(rf"(?<![a-z0-9]){re.escape(num)}(?![a-z0-9])", mm):
            score += 65
        elif num in mm:
            score += 35
    # Prefer native manufacturer driver over generic gutenprint when exact match exists
    if score >= 60 and any(h in ppd for h in ("escpr", "hpcups", "brlaser", "cnij", "splix")):
        score += 15
    return score


def recommend_drivers(model_text: str, uri: str, all_ppds: list[dict]) -> dict:
    distro = detect_distro()
    brand = detect_brand_name(f"{model_text} {uri}")
    is_net = any((uri or "").lower().startswith(p) for p in ("ipp://", "ipps://", "dnssd://"))
    spec = BRAND_DRIVER_DB.get(brand, BRAND_DRIVER_DB["Generic"])
    install_cmd = spec["packages"].get(distro["family"], spec["packages"]["debian"])

    scored = []
    for entry in all_ppds:
        sc = score_ppd(entry, model_text, brand, is_net)
        if sc > 0:
            scored.append((sc, entry))
    scored.sort(key=lambda item: item[0], reverse=True)

    best_score = scored[0][0] if scored else 0
    installed_exact = best_score >= 70
    top_matches = []
    for sc, entry in scored[:12]:
        tag = "recommended" if sc == best_score and sc >= 70 else ("compatible" if sc >= 40 else "fallback")
        top_matches.append({**entry, "score": sc, "matchKind": tag})

    if not any(m["ppd"] == "everywhere" for m in top_matches):
        top_matches.insert(
            0 if is_net and not installed_exact else len(top_matches),
            {
                "ppd": "everywhere",
                "makeModel": "IPP Everywhere (Driverless / AirPrint)",
                "make": "Generic",
                "score": 85 if is_net else 20,
                "matchKind": "recommended" if is_net and not installed_exact else "fallback",
            },
        )

    if installed_exact:
        advice = f"Exact driver already installed locally for {brand}. Ready to connect."
    elif is_net:
        advice = f"No exact {brand} PPD found locally, but driverless IPP Everywhere works for most network printers. You can also install the {brand} package or pick a custom .ppd file."
    else:
        advice = f"No exact {brand} PPD found locally. Install the recommended {brand} driver package below or select a custom .ppd file."

    return {
        "ok": True,
        "brand": brand,
        "distro": distro,
        "installedExact": installed_exact,
        "summary": spec["summary"],
        "installCommand": install_cmd,
        "downloadUrl": spec["url"],
        "advice": advice,
        "matches": top_matches,
    }


def detect_usb_printers_lsusb() -> list[dict]:
    if not shutil.which("lsusb"):
        return []
    res = subprocess.run(["lsusb"], capture_output=True, text=True, timeout=3, check=False)
    found = []
    for line in res.stdout.splitlines():
        m = re.search(r"ID\s+([0-9a-fA-F]{4}):([0-9a-fA-F]{4})\s+(.+)$", line)
        if not m:
            continue
        vid = m.group(1).lower()
        desc = m.group(3).strip()
        low = desc.lower()
        if vid in USB_PRINTER_VENDORS and not any(x in low for x in ("keyboard", "mouse", "camera", "hub", "bluetooth", "audio")):
            found.append(
                {
                    "uri": "",
                    "makeModel": desc,
                    "info": f"{USB_PRINTER_VENDORS[vid]} USB hardware ({vid}:{m.group(2).lower()})",
                    "deviceClass": "usb-raw",
                    "connectionKind": "usb",
                    "needsDriver": True,
                }
            )
    return found


def probe_network_printer(target: str) -> dict:
    raw = (target or "").strip()
    if not raw:
        return {"ok": False, "error": "Enter a hostname or IP address"}
    host = urlparse(raw).hostname if "://" in raw else raw.split("/")[0].split(":")[0]
    if not host:
        return {"ok": False, "error": "Invalid host or URI"}

    ports = [
        (631, "IPP", f"ipp://{host}/ipp/print"),
        (9100, "AppSocket", f"socket://{host}:9100"),
        (515, "LPD", f"lpd://{host}/queue"),
        (80, "Web UI", f"http://{host}/"),
    ]
    open_ports = []
    suggested_uri = ""
    for port, proto, uri in ports:
        try:
            with socket.create_connection((host, port), timeout=1.2):
                open_ports.append({"port": port, "protocol": proto, "uri": uri})
                if not suggested_uri and port in (631, 9100, 515):
                    suggested_uri = uri
        except OSError:
            continue

    if not open_ports:
        return {
            "ok": False,
            "host": host,
            "openPorts": [],
            "suggestedUri": "",
            "error": f"Could not reach {host} on ports 631, 9100, 515, or 80",
        }
    return {
        "ok": True,
        "host": host,
        "openPorts": open_ports,
        "suggestedUri": suggested_uri or f"ipp://{host}/ipp/print",
        "message": f"Reachable on {', '.join(p['protocol'] + ':' + str(p['port']) for p in open_ports)}",
    }


OPTIONAL_TOOLS_DB = {
    "arch": {
        "ocr": "pacman -S tesseract tesseract-data-eng tesseract-data-spa",
        "usbInk": "pacman -S gutenprint",
        "pdfCompress": "pacman -S ghostscript",
        "scanner": "pacman -S sane sane-airscan simple-scan",
        "pkHelper": "pacman -S cups-pk-helper",
        "notify": "pacman -S libnotify",
    },
    "debian": {
        "ocr": "apt install tesseract-ocr tesseract-ocr-eng tesseract-ocr-spa",
        "usbInk": "apt install escputil ink",
        "pdfCompress": "apt install ghostscript",
        "scanner": "apt install sane-utils sane-airscan simple-scan",
        "pkHelper": "apt install cups-pk-helper",
        "notify": "apt install libnotify-bin",
    },
    "fedora": {
        "ocr": "dnf install tesseract tesseract-langpack-eng tesseract-langpack-spa",
        "usbInk": "dnf install gutenprint-extras",
        "pdfCompress": "dnf install ghostscript",
        "scanner": "dnf install sane-backends sane-airscan simple-scan",
        "pkHelper": "dnf install cups-pk-helper",
        "notify": "dnf install libnotify",
    },
    "nixos": {
        "ocr": "environment.systemPackages = with pkgs; [ tesseract ];",
        "usbInk": "environment.systemPackages = with pkgs; [ gutenprint ink ];",
        "pdfCompress": "environment.systemPackages = with pkgs; [ ghostscript ];",
        "scanner": "hardware.sane.enable = true; hardware.sane.extraBackends = [ pkgs.sane-airscan ];",
        "pkHelper": "services.printing.enable = true; # includes cups-pk-helper via polkit",
        "notify": "environment.systemPackages = with pkgs; [ libnotify ];",
    },
    "opensuse": {
        "ocr": "zypper install tesseract-ocr tesseract-ocr-traineddata-english",
        "usbInk": "zypper install gutenprint",
        "pdfCompress": "zypper install ghostscript",
        "scanner": "zypper install sane-backends sane-airscan simple-scan",
        "pkHelper": "zypper install cups-pk-helper",
        "notify": "zypper install libnotify-tools",
    },
}


def optional_tools_hints(distro_family: str) -> dict:
    return dict(OPTIONAL_TOOLS_DB.get(distro_family, OPTIONAL_TOOLS_DB["debian"]))
