from __future__ import annotations
from vb_common import *

def _norm(s: str) -> str:
    s = unicodedata.normalize("NFD", s.lower())
    s = "".join(ch for ch in s if unicodedata.category(ch) != "Mn")
    return re.sub(r"[^\w\s]+", " ", s, flags=re.UNICODE).strip()


BUILTIN_COMMANDS: list[tuple[list[str], str, list[str]]] = [
    (
        ["switch to ansi", "ansi family", "cambia a ansi", "pon ansi", "modo ansi",
         "passe a ansi", "wechsel zu ansi", "muda para ansi", "passa a ansi", "включи ansi", "ansiにして", "ansi로", "切换到ansi"],
        "Family → ANSi",
        ["inir", "panelFamily", "set", "ansi"],
    ),
    (
        ["switch to iris", "iris family", "cambia a iris", "pon iris", "modo iris",
         "passe a iris", "wechsel zu iris", "muda para iris", "passa a iris", "включи iris", "irisにして", "iris로", "切换到iris"],
        "Family → iRiS",
        ["inir", "panelFamily", "set", "iris"],
    ),
    (
        ["switch to waffle", "waffle family", "cambia a waffle", "pon waffle", "modo waffle",
         "passe a waffle", "wechsel zu waffle", "muda para waffle", "passa a waffle", "включи waffle"],
        "Family → Waffle",
        ["inir", "panelFamily", "set", "waffle"],
    ),
    (
        ["switch to nihil", "nihil family", "cambia a nihil", "pon nihil", "modo nihil",
         "passe a nihil", "wechsel zu nihil", "muda para nihil", "passa a nihil", "включи nihil"],
        "Family → NiHiL",
        ["inir", "panelFamily", "set", "nihil"],
    ),
    (
        ["switch to material", "material family", "cambia a material", "pon material", "modo material",
         "passe a material", "wechsel zu material", "muda para material", "passa a material"],
        "Family → Material",
        ["inir", "panelFamily", "set", "ii"],
    ),
    (
        ["next family", "cycle family", "siguiente familia", "cambia familia",
         "famille suivante", "nachste familie", "proxima familia", "prossima famiglia",
         "следующая тема", "次のテーマ", "다음 테마", "下一个主题"],
        "Cycle family",
        ["inir", "panelFamily", "cycle"],
    ),
    (
        ["volume up", "louder", "sube volumen", "subir volumen", "mas volumen",
         "monte le volume", "lauter", "aumenta volume", "alza volume",
         "громче", "音量上げて", "볼륨 올려", "调高音量"],
        "Volume +10%",
        ["wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", "10%+"],
    ),
    (
        ["volume down", "quieter", "baja volumen", "bajar volumen", "menos volumen",
         "baisse le volume", "leiser", "abaixa volume", "abbassa volume",
         "тише", "音量下げて", "볼륨 내려", "调低音量"],
        "Volume -10%",
        ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "10%-"],
    ),
    (
        ["mute", "silencia", "silenciar", "quitar sonido", "sin sonido",
         "muet", "stumm", "muto", "без звука", "ミュート", "음소거", "静音"],
        "Toggle mute",
        ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"],
    ),
    (
        ["pause music", "play music", "play pause", "pausa", "pausar", "reproduce", "deten musica",
         "pause", "pausar", "пауза", "一時停止", "일시정지", "暂停"],
        "Media Play/Pause",
        ["inir", "mpris", "playPause"],
    ),
    (
        ["next track", "next song", "skip song", "siguiente cancion", "otra cancion",
         "piste suivante", "nachster titel", "proxima musica", "brano successivo",
         "следующий трек", "次の曲", "다음 곡", "下一首"],
        "Next track",
        ["inir", "mpris", "next"],
    ),
    (
        ["previous track", "previous song", "cancion anterior", "anterior cancion",
         "piste precedente", "vorheriger titel", "musica anterior", "brano precedente",
         "предыдущий трек", "前の曲", "이전 곡", "上一首"],
        "Previous track",
        ["inir", "mpris", "previous"],
    ),
    (
        ["left sidebar", "open left", "panel izquierdo", "barra izquierda",
         "panneau gauche", "linke leiste", "painel esquerdo", "barra sinistra",
         "левая панель", "左サイドバー", "왼쪽 패널", "左侧栏"],
        "Toggle Left Sidebar",
        ["inir", "sidebarLeft", "toggle"],
    ),
    (
        ["right sidebar", "open right", "panel derecho", "barra derecha",
         "panneau droit", "rechte leiste", "painel direito", "barra destra",
         "правая панель", "右サイドバー", "오른쪽 패널", "右侧栏"],
        "Toggle Right Sidebar",
        ["inir", "sidebarRight", "toggle"],
    ),
    (
        ["overview", "vista general", "ventanas", "apercu", "ubersicht", "visao geral",
         "panoramica", "обзор", "オーバービュー", "개요", "概览"],
        "Toggle Overview",
        ["inir", "overview", "toggle"],
    ),
    (
        ["screenshot", "screen snip", "captura de pantalla", "tomar captura",
         "capture d ecran", "bildschirmfoto", "captura de tela", "скриншот",
         "スクリーンショット", "스크린샷", "截图"],
        "Screenshot",
        ["inir", "region", "screenshot"],
    ),
    (
        ["lock screen", "lock", "bloquea pantalla", "bloquear pantalla",
         "verrouiller", "sperren", "bloquear tela", "blocca schermo", "заблокировать", "画面ロック", "화면 잠금", "锁屏"],
        "Lock screen",
        ["inir", "lock", "activate"],
    ),
    (
        ["open terminal", "kitty", "abre terminal", "abrir terminal",
         "ouvre terminal", "terminal offnen", "abrir terminal", "apri terminale", "открой терминал", "ターミナル", "터미널", "打开终端"],
        "Launch terminal",
        ["inir", "terminal"],
    ),
    (
        ["open browser", "open firefox", "abre navegador", "abrir navegador", "abre firefox",
         "ouvre navigateur", "browser offnen", "abrir navegador", "apri browser"],
        "Launch browser",
        ["inir", "browser"],
    ),
    (
        ["open files", "nautilus", "abre archivos", "abrir archivos",
         "ouvre fichiers", "dateien offnen", "abrir arquivos", "apri file"],
        "Launch Files",
        ["gio", "open", str(Path.home())],
    ),
    (["open calendar", "inir calendar", "abre calendario"], "Toggle iNiRCalendar", ["inir", "inircalendar", "toggle"]),
    (["open printer", "inir print", "abre impresora"], "Toggle iNiRPrint", ["inir", "inirprint", "toggle"]),
    (["open phone", "inir connect", "abre telefono"], "Toggle iNiRConnect", ["inir", "inirconnect", "toggle"]),
    (
        ["do not disturb", "silence notifications", "silenciar notificaciones", "silencia notificaciones",
         "no molestar", "ne pas deranger", "nicht storen", "nao perturbe"],
        "Toggle Do Not Disturb",
        ["inir", "notifications", "toggleSilent"],
    ),
    (
        ["clear notifications", "limpiar notificaciones", "borra notificaciones", "limpia notificaciones"],
        "Clear notifications",
        ["inir", "notifications", "clearAll"],
    ),
    (
        ["pomodoro", "start pomodoro", "iniciar pomodoro", "pon pomodoro", "modo pomodoro"],
        "Toggle Pomodoro",
        ["inir", "timer", "pomodoro"],
    ),
    (
        ["dark mode", "modo oscuro", "tema oscuro", "mode sombre", "dunkelmodus"],
        "Dark mode",
        ["inir", "color-mode", "set", "dark"],
    ),
    (
        ["light mode", "modo claro", "tema claro", "mode clair", "hellmodus"],
        "Light mode",
        ["inir", "color-mode", "set", "light"],
    ),
    (
        ["game mode", "modo juego", "modo gaming", "activar modo juego"],
        "Toggle Game Mode",
        ["inir", "gamemode", "toggle"],
    ),
]


SHELL_ACTIONS: dict[str, tuple[str, list[str]]] = {
    # Focus & Notifications
    "dnd_toggle":       ("Toggle Do Not Disturb", ["inir", "notifications", "toggleSilent"]),
    "notif_clear":      ("Clear notifications", ["inir", "notifications", "clearAll"]),
    "pomodoro_toggle":  ("Start / Pause Pomodoro", ["inir", "timer", "pomodoro"]),
    "countdown_5m":     ("Countdown 5 min", ["inir", "timer", "countdown", "300"]),
    "countdown_15m":    ("Countdown 15 min", ["inir", "timer", "countdown", "900"]),
    "countdown_25m":    ("Countdown 25 min", ["inir", "timer", "countdown", "1500"]),
    "stopwatch_toggle": ("Toggle Stopwatch", ["inir", "timer", "stopwatch"]),
    "timer_stop":       ("Stop all timers", ["inir", "timer", "stop"]),
    # Appearance & Modes
    "theme_dark":       ("Dark mode", ["inir", "color-mode", "set", "dark"]),
    "theme_light":      ("Light mode", ["inir", "color-mode", "set", "light"]),
    "theme_toggle":     ("Toggle Dark/Light", ["inir", "color-mode", "set", "toggle"]),
    "gamemode_on":      ("Enable Game Mode", ["inir", "gamemode", "activate"]),
    "gamemode_off":     ("Disable Game Mode", ["inir", "gamemode", "deactivate"]),
    "gamemode_toggle":  ("Toggle Game Mode", ["inir", "gamemode", "toggle"]),
    "family_ii":        ("Family → Material ii", ["inir", "panelFamily", "set", "ii"]),
    "family_ansi":      ("Family → ANSi", ["inir", "panelFamily", "set", "ansi"]),
    "family_iris":      ("Family → iRiS", ["inir", "panelFamily", "set", "iris"]),
    "family_waffle":    ("Family → Waffle", ["inir", "panelFamily", "set", "waffle"]),
    "family_nihil":     ("Family → NiHiL", ["inir", "panelFamily", "set", "nihil"]),
    "family_cycle":     ("Cycle Family", ["inir", "panelFamily", "cycle"]),
    # Audio, Media & Brightness
    "vol_mute":         ("Toggle Mute", ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]),
    "vol_up":           ("Volume +10%", ["wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", "10%+"]),
    "vol_down":         ("Volume -10%", ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "10%-"]),
    "vol_30":           ("Volume 30%", ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "30%"]),
    "vol_50":           ("Volume 50%", ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "50%"]),
    "vol_80":           ("Volume 80%", ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "80%"]),
    "mic_mute":         ("Toggle Mic Mute", ["inir", "audio", "micMute"]),
    "media_playpause":  ("Media Play/Pause", ["inir", "mpris", "playPause"]),
    "media_next":       ("Next Track", ["inir", "mpris", "next"]),
    "media_prev":       ("Previous Track", ["inir", "mpris", "previous"]),
    "ytmusic_play":     ("YtMusic Play/Pause", ["inir", "ytmusic", "playPause"]),
    "ytmusic_stop":     ("YtMusic Stop", ["inir", "ytmusic", "stop"]),
    "stop_bg_media":    ("Stop Background Media", [sys.executable, "-B", str(BACKEND_SCRIPT), "stop-bg-media"]),
    "bright_30":        ("Brightness 30%", ["inir", "brightness", "set", "30"]),
    "bright_70":        ("Brightness 70%", ["inir", "brightness", "set", "70"]),
    "bright_100":       ("Brightness 100%", ["inir", "brightness", "set", "100"]),
    # Panels & Tools
    "overview":         ("Toggle Overview", ["inir", "overview", "toggle"]),
    "sidebar_left":     ("Toggle Left Sidebar", ["inir", "sidebarLeft", "toggle"]),
    "sidebar_right":    ("Toggle Right Sidebar", ["inir", "sidebarRight", "toggle"]),
    "clipboard":        ("Clipboard History", ["inir", "clipboard", "toggle"]),
    "screenshot":       ("Region Screenshot", ["inir", "region", "screenshot"]),
    "record_toggle":    ("Screen Record Toggle", ["inir", "record", "toggle"]),
    "color_picker":     ("Color Picker", ["inir", "color-picker"]),
    "wallpaper_picker": ("Wallpaper Selector", ["inir", "wallpaper-selector", "toggle"]),
    "lock":             ("Lock Screen", ["inir", "lock", "activate"]),
    "open_calendar":    ("Toggle iNiRCalendar", ["inir", "inircalendar", "toggle"]),
    "open_print":       ("Toggle iNiRPrint", ["inir", "inirprint", "toggle"]),
    "open_connect":     ("Toggle iNiRConnect", ["inir", "inirconnect", "toggle"]),
}


_DESKTOP_FIELD_CODES_RE = re.compile(r"\s+%[fFuUdDnNickvm]")


def cmd_apps(_args: argparse.Namespace) -> None:
    """Scan installed .desktop files for the visual App Picker."""
    dirs = [
        Path.home() / ".local/share/applications",
        Path.home() / ".local/share/flatpak/exports/share/applications",
        Path("/usr/local/share/applications"),
        Path("/usr/share/applications"),
        Path("/var/lib/flatpak/exports/share/applications"),
    ]
    seen: dict[str, dict] = {}
    for d in dirs:
        if not d.is_dir():
            continue
        for f in sorted(d.glob("*.desktop")):
            try:
                text = f.read_text(encoding="utf-8", errors="ignore")
            except Exception:
                continue
            in_main = False
            entry: dict[str, str] = {}
            for line in text.splitlines():
                s = line.strip()
                if not s or s.startswith("#"):
                    continue
                if s.startswith("["):
                    in_main = (s == "[Desktop Entry]")
                    continue
                if not in_main or "=" not in s:
                    continue
                k, v = s.split("=", 1)
                k = k.strip()
                if k in ("Type", "Name", "Exec", "Icon", "NoDisplay", "Hidden", "Terminal", "Categories", "GenericName"):
                    entry.setdefault(k, v.strip())
            if entry.get("Type") != "Application":
                continue
            if entry.get("NoDisplay", "").lower() == "true" or entry.get("Hidden", "").lower() == "true":
                continue
            name = entry.get("Name", "").strip()
            raw_exec = entry.get("Exec", "").strip()
            if not name or not raw_exec:
                continue
            clean_exec = _DESKTOP_FIELD_CODES_RE.sub("", raw_exec).replace("%%", "%").strip()
            if not clean_exec:
                continue
            key = name.lower()
            if key in seen:
                continue
            cats = [c for c in entry.get("Categories", "").split(";") if c]
            seen[key] = {
                "name": name,
                "exec": clean_exec,
                "icon": entry.get("Icon", ""),
                "category": cats[0] if cats else "App",
                "categories": cats,
                "desktopId": f.name,
                "terminal": entry.get("Terminal", "").lower() == "true",
            }
    apps = sorted(seen.values(), key=lambda a: a["name"].lower())
    by_desktop = {a["desktopId"].lower(): a for a in apps}

    def _mime_app(mime: str) -> dict | None:
        try:
            r = subprocess.run(["xdg-mime", "query", "default", mime], capture_output=True, text=True, timeout=2)
            did = r.stdout.strip().lower()
            if did and did in by_desktop:
                return by_desktop[did]
        except Exception:
            pass
        return None

    def _find_first(keywords: list[str], cat_fallback: str = "") -> dict | None:
        for kw in keywords:
            k = kw.lower()
            for a in apps:
                hay = f"{a['desktopId']} {a['name']} {a['exec']}".lower()
                if k in hay:
                    return a
        if cat_fallback:
            for a in apps:
                if cat_fallback in (a.get("categories") or []):
                    return a
        return None

    def _brief(a: dict | None) -> dict | None:
        if not a:
            return None
        return {
            "name": a["name"],
            "exec": a["exec"],
            "desktopId": a["desktopId"],
            "terminal": bool(a.get("terminal")),
        }

    term_env = os.environ.get("TERMINAL", "").strip()
    term_kws = ([term_env] if term_env else []) + ["kitty", "ghostty", "foot", "alacritty", "wezterm", "konsole", "gnome-terminal", "ptyxis"]
    detected_defaults = {
        "browser":  _brief(_mime_app("x-scheme-handler/https") or _find_first(["firefox", "zen", "brave", "chromium", "chrome", "vivaldi", "librewolf", "floorp"], "WebBrowser")),
        "files":    _brief(_mime_app("inode/directory") or _find_first(["nautilus", "dolphin", "thunar", "nemo", "pcmanfm", "cosmic-files"], "FileManager")),
        "notes":    _brief(_find_first(["obsidian", "logseq", "joplin", "standard-notes", "apostrophe", "vscodium", "code", "zed", "kate", "gnome-text-editor", "xed", "mousepad", "geany"])),
        "terminal": _brief(_find_first(term_kws, "TerminalEmulator")),
        "music":    _brief(_find_first(["spotify", "amberol", "elisa", "rhythmbox", "lollypop", "strawberry", "clementine", "gapless"])),
        "gaming":   _brief(_find_first(["steam", "heroic", "lutris", "prismlauncher", "bottles"])),
        "chat":     _brief(_find_first(["vesktop", "discord", "armcord", "webcord", "telegram", "element"])),
    }

    # Detect optional companion iNiR plugins actually installed on this machine
    installed_plugins = []
    for pname in ("inircalendar", "inirprint", "inirconnect"):
        if (Path.home() / ".local/share/inir/plugins" / pname).is_dir() or (Path.home() / ".config/quickshell/inir/modules" / pname).exists():
            installed_plugins.append(pname)

    # Strip internal categories list before emitting compact JSON
    clean_apps = [{k: v for k, v in a.items() if k != "categories"} for a in apps]
    emit({
        "ok": True,
        "apps": clean_apps,
        "detectedDefaults": detected_defaults,
        "installedPlugins": installed_plugins,
    })


