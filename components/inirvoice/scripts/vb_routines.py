from __future__ import annotations
from vb_common import *
from vb_commands_data import _norm, BUILTIN_COMMANDS, SHELL_ACTIONS, _DESKTOP_FIELD_CODES_RE

BG_MEDIA_PID = DATA_DIR / "bg_media.pid"
ROUTINE_LOG = DATA_DIR / "last_routine.log"
_DEAD_YT_REDIRECTS = {
    "jfKfPfyJRdk": "https://www.youtube.com/@LofiGirl/live",
}


def _normalize_url(raw: str, for_mpv: bool = False) -> str:
    u = (raw or "").strip()
    if not u:
        return ""
    for dead_id, replacement in _DEAD_YT_REDIRECTS.items():
        if dead_id in u:
            u = replacement
            break
    # Plain search query without dot or scheme -> YouTube search (or ytsearch1: for mpv)
    if "://" not in u and "." not in u.split("/")[0]:
        if for_mpv:
            return f"ytsearch1:{u}"
        return f"https://www.youtube.com/results?search_query={urllib.parse.quote_plus(u)}"
    if not re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*://", u):
        u = "https://" + u
    # Upgrade http://youtube.com or http://youtu.be -> https://
    u = re.sub(r"^http://(www\.)?(youtube\.com|youtu\.be)/", r"https://www.\2/", u, flags=re.I)
    u = u.replace("https://www.youtu.be/", "https://youtu.be/")
    return u


def _resolve_default_browser_argv() -> list[str]:
    """Resolve the user's real default browser command directly from xdg-mime (avoids Niri X11 xdg-open stalls)."""
    try:
        r = subprocess.run(["xdg-mime", "query", "default", "x-scheme-handler/https"], capture_output=True, text=True, timeout=2)
        desktop_id = r.stdout.strip()
        if desktop_id:
            search_dirs = [
                Path.home() / ".local/share/applications",
                Path.home() / ".local/share/flatpak/exports/share/applications",
                Path("/usr/local/share/applications"),
                Path("/usr/share/applications"),
                Path("/var/lib/flatpak/exports/share/applications"),
            ]
            for d in search_dirs:
                f = d / desktop_id
                if not f.is_file():
                    continue
                in_main = False
                for line in f.read_text(encoding="utf-8", errors="ignore").splitlines():
                    s = line.strip()
                    if s.startswith("["):
                        in_main = (s == "[Desktop Entry]")
                        continue
                    if in_main and s.startswith("Exec="):
                        raw_exec = _DESKTOP_FIELD_CODES_RE.sub("", s.split("=", 1)[1]).strip()
                        if raw_exec:
                            parts = shlex.split(raw_exec)
                            if parts and shutil.which(parts[0]):
                                return parts
    except Exception:
        pass
    for cand in ("brave-origin", "brave", "firefox", "zen-browser", "chromium", "google-chrome-stable", "vivaldi-stable"):
        if shutil.which(cand):
            return [cand]
    return []


def _open_url_reliable(raw_url: str) -> tuple[bool, str]:
    url = _normalize_url(raw_url, for_mpv=False)
    if not url:
        return False, "Empty URL"
    browser = _resolve_default_browser_argv()
    if browser:
        subprocess.Popen(browser + [url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True, f"{browser[0]} {url}"
    if shutil.which("gio"):
        subprocess.Popen(["gio", "open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True, f"gio open {url}"
    if shutil.which("xdg-open"):
        subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True, f"xdg-open {url}"
    return False, "No browser or URL opener found"


def _stop_bg_media() -> bool:
    stopped = False
    if BG_MEDIA_PID.is_file():
        try:
            pid = int(BG_MEDIA_PID.read_text(encoding="utf-8").strip())
            os.killpg(pid, signal.SIGTERM)
            stopped = True
        except Exception:
            try:
                pid = int(BG_MEDIA_PID.read_text(encoding="utf-8").strip())
                os.kill(pid, signal.SIGTERM)
                stopped = True
            except Exception:
                pass
        BG_MEDIA_PID.unlink(missing_ok=True)
    return stopped


def _bg_media_running() -> bool:
    if not BG_MEDIA_PID.is_file():
        return False
    try:
        pid = int(BG_MEDIA_PID.read_text(encoding="utf-8").strip())
        os.kill(pid, 0)
        return True
    except Exception:
        BG_MEDIA_PID.unlink(missing_ok=True)
        return False


def _play_media_url(raw_url: str, audio_only: bool = True) -> tuple[bool, str]:
    mpv = shutil.which("mpv")
    if not mpv:
        return _open_url_reliable(raw_url)
    target = _normalize_url(raw_url, for_mpv=True)
    if not target:
        return False, "Empty media URL"
    _stop_bg_media()
    argv = [mpv, "--really-quiet"]
    if audio_only:
        argv += ["--no-video", "--force-window=no", "--ytdl-format=bestaudio/best"]
    else:
        argv += ["--ytdl-format=bestvideo[height<=1080]+bestaudio/best"]
    argv.append(target)
    proc = subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    BG_MEDIA_PID.write_text(str(proc.pid), encoding="utf-8")
    return True, f"mpv ({'audio' if audio_only else 'video'}) {target}"


def cmd_stop_bg_media(_args: argparse.Namespace) -> None:
    stopped = _stop_bg_media()
    emit({"ok": True, "stopped": stopped})


def _routine_actions(item: dict) -> list[dict]:
    acts = item.get("actions")
    if isinstance(acts, list) and len(acts) > 0:
        return [a for a in acts if isinstance(a, dict)]
    legacy = str(item.get("command", "")).strip()
    if legacy:
        return [{"type": "shell", "command": legacy}]
    return []


def _spawn_routine_runner(actions: list[dict], cfg: dict) -> None:
    """Spawn a detached subprocess running all routine steps in sequence (supports delays, media & TTS)."""
    payload = json.dumps({"actions": actions, "cfg": {
        "ttsEngine": cfg.get("ttsEngine", "auto"),
        "ttsSpeed": cfg.get("ttsSpeed", 1.0),
        "ttsVoice": cfg.get("ttsVoice", ""),
        "sttLanguage": cfg.get("sttLanguage", "auto"),
    }}, ensure_ascii=False)
    env = os.environ.copy()
    env["INIRVOICE_ROUTINE_JSON"] = payload
    subprocess.Popen(
        [sys.executable, "-B", str(BACKEND_SCRIPT), "run-routine"],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def cmd_run_routine(_args: argparse.Namespace) -> None:
    """Internal detached runner for multi-step voice routines with step logging."""
    raw = os.environ.get("INIRVOICE_ROUTINE_JSON", "").strip()
    if not raw:
        return
    try:
        data = json.loads(raw)
    except Exception:
        return
    actions = data.get("actions") or []
    cfg = data.get("cfg") or {}
    logs: list[str] = []
    warnings: list[str] = []

    for idx, act in enumerate(actions, 1):
        if not isinstance(act, dict):
            continue
        t = str(act.get("type", "")).strip().lower()
        try:
            if t == "wait":
                secs = max(0.1, min(30.0, float(act.get("seconds", 1.0))))
                time.sleep(secs)
                logs.append(f"{idx}. wait {secs}s -> ok")
            elif t == "app":
                cmd = str(act.get("exec", "")).strip()
                if cmd:
                    parts = shlex.split(cmd)
                    bin_ok = bool(parts and (Path(parts[0]).is_file() or shutil.which(parts[0])))
                    if not bin_ok:
                        msg = f"App not found: {act.get('name') or parts[0]}"
                        warnings.append(msg)
                        logs.append(f"{idx}. app {cmd} -> {msg}")
                    elif act.get("terminal"):
                        term = shutil.which("kitty") or shutil.which("foot") or shutil.which("alacritty") or "kitty"
                        subprocess.Popen([term, "-e", "sh", "-c", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                        logs.append(f"{idx}. app(term) {cmd} -> ok")
                    else:
                        subprocess.Popen(["sh", "-c", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                        logs.append(f"{idx}. app {cmd} -> ok")
            elif t == "url":
                ok, info = _open_url_reliable(str(act.get("url", "")))
                logs.append(f"{idx}. url -> {info}")
                if not ok:
                    warnings.append(info)
            elif t == "media_audio":
                ok, info = _play_media_url(str(act.get("url", "")), audio_only=True)
                logs.append(f"{idx}. media_audio -> {info}")
                if not ok:
                    warnings.append(info)
            elif t == "media_video":
                ok, info = _play_media_url(str(act.get("url", "")), audio_only=False)
                logs.append(f"{idx}. media_video -> {info}")
                if not ok:
                    warnings.append(info)
            elif t == "shell_action":
                aid = str(act.get("actionId", "")).strip()
                spec = SHELL_ACTIONS.get(aid)
                if spec:
                    subprocess.run(spec[1], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False, timeout=8)
                    logs.append(f"{idx}. shell_action {aid} -> ok")
            elif t == "timer":
                mins = max(1, min(240, int(float(act.get("minutes", 25)))))
                subprocess.run(["inir", "timer", "countdown", str(mins * 60)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False, timeout=8)
                logs.append(f"{idx}. timer {mins}m -> ok")
            elif t == "volume":
                pct = max(0, min(150, int(float(act.get("percent", 50)))))
                subprocess.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{pct}%"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False, timeout=5)
                logs.append(f"{idx}. volume {pct}% -> ok")
            elif t == "notify":
                title = str(act.get("title") or "iNiRVoice").strip()
                body = str(act.get("text") or "").strip()
                if shutil.which("notify-send"):
                    subprocess.Popen(["notify-send", "-a", "iNiRVoice", title, body], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                logs.append(f"{idx}. notify -> ok")
            elif t == "speak":
                txt = str(act.get("text") or "").strip()
                if txt:
                    env = os.environ.copy()
                    env["INIRVOICE_TEXT"] = txt
                    subprocess.Popen(
                        [
                            sys.executable, "-B", str(BACKEND_SCRIPT), "speak",
                            "--source", "stdin",
                            "--engine", str(cfg.get("ttsEngine", "auto")),
                            "--speed", str(cfg.get("ttsSpeed", 1.0)),
                            "--voice", str(cfg.get("ttsVoice", "")),
                            "--language", str(cfg.get("sttLanguage", "auto")),
                        ],
                        env=env,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                        start_new_session=True,
                    )
                    logs.append(f"{idx}. speak -> ok")
            elif t == "shell":
                cmd = str(act.get("command", "")).strip()
                if cmd:
                    subprocess.Popen(["sh", "-c", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                    logs.append(f"{idx}. shell -> ok")
        except Exception as exc:
            logs.append(f"{idx}. {t} -> error: {exc}")
            warnings.append(f"{t}: {exc}")
        time.sleep(0.14)

    try:
        DATA_DIR.mkdir(parents=True, exist_ok=True)
        ROUTINE_LOG.write_text("\n".join(logs) + "\n", encoding="utf-8")
    except Exception:
        pass
    if warnings and shutil.which("notify-send"):
        subprocess.Popen(["notify-send", "-a", "iNiRVoice", "Routine warning", " · ".join(warnings[:2])], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def _phrase_matches(trigger: str, norm_spoken: str, spoken_words: set[str]) -> bool:
    t = _norm(trigger)
    if not t:
        return False
    if t in norm_spoken:
        return True
    t_words = [w for w in t.split() if len(w) > 1]
    if len(t_words) >= 2 and all(w in spoken_words for w in t_words):
        return True
    return False


def cmd_command(args: argparse.Namespace) -> None:
    cfg: dict = {}
    custom_list: list = []
    if CONFIG_PATH.is_file():
        try:
            cfg = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
            custom_list = cfg.get("customCommands", []) or []
        except Exception:
            pass

    # Direct execution of an unsaved draft (from Routine Editor ▶ Test Draft button)
    if getattr(args, "test_draft", False):
        draft_raw = os.environ.get("INIRVOICE_DRAFT_ACTIONS", "").strip()
        try:
            acts = json.loads(draft_raw)
        except Exception:
            acts = []
        if isinstance(acts, list) and acts:
            _spawn_routine_runner(acts, cfg)
            emit({"ok": True, "matched": True, "label": "Routine Test", "steps": len(acts), "spoken": "Test"})
            return
        emit({"ok": False, "matched": False, "error": "No actions to test"})
        return

    # Direct execution by routine ID (from UI ▶ Run button)
    rid = str(getattr(args, "routine_id", "") or "").strip()
    if rid:
        for item in custom_list:
            if isinstance(item, dict) and str(item.get("id", "")) == rid:
                acts = _routine_actions(item)
                if acts:
                    _spawn_routine_runner(acts, cfg)
                    lbl = str(item.get("name") or item.get("phrase") or rid)
                    emit({"ok": True, "matched": True, "label": lbl, "steps": len(acts), "spoken": str(item.get("phrase") or lbl)})
                    return
        emit({"ok": False, "matched": False, "error": "Routine not found"})
        return

    raw_text = (os.environ.get("INIRVOICE_TEXT", "") or (sys.stdin.read() if args.stdin else (args.text or ""))).strip()
    norm_text = _norm(raw_text)
    if not norm_text:
        emit({"ok": False, "matched": False, "error": "Empty command"})
        return
    spoken_words = set(norm_text.split())

    # 1. Check user custom commands & multi-step routines from config
    for item in custom_list:
        if not isinstance(item, dict):
            continue
        if item.get("enabled") is False:
            continue
        acts = _routine_actions(item)
        if not acts:
            continue
        triggers = [str(item.get("phrase", ""))]
        aliases_raw = item.get("aliases", "")
        if isinstance(aliases_raw, str) and aliases_raw.strip():
            triggers.extend(p.strip() for p in aliases_raw.split(",") if p.strip())
        elif isinstance(aliases_raw, list):
            triggers.extend(str(p).strip() for p in aliases_raw if str(p).strip())
        if any(_phrase_matches(tr, norm_text, spoken_words) for tr in triggers):
            _spawn_routine_runner(acts, cfg)
            lbl = str(item.get("name") or item.get("phrase") or "Routine")
            emit({"ok": True, "matched": True, "label": lbl, "steps": len(acts), "spoken": raw_text})
            return

    # 2. Check built-in ES/EN & multilingual exact/substring triggers
    for triggers, label, argv in BUILTIN_COMMANDS:
        for trig in triggers:
            if trig in norm_text:
                subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                emit({"ok": True, "matched": True, "label": label, "action": " ".join(argv), "spoken": raw_text})
                return

    # 3. Smart natural-language keyword matching (handles articles/filler like "sube EL volumen", "cambia A LA familia ansi")
    words = set(norm_text.split())
    def has_any(*opts: str) -> bool:
        return any(o in words or o in norm_text for o in opts)

    fuzzy_rules: list[tuple[bool, str, list[str]]] = [
        (has_any("ansi") and has_any("cambia", "pon", "modo", "switch", "familia", "family", "tema"), "Family → ANSi", ["inir", "panelFamily", "set", "ansi"]),
        (has_any("iris") and has_any("cambia", "pon", "modo", "switch", "familia", "family", "tema"), "Family → iRiS", ["inir", "panelFamily", "set", "iris"]),
        (has_any("waffle", "wafl") and has_any("cambia", "pon", "modo", "switch", "familia", "family", "tema"), "Family → Waffle", ["inir", "panelFamily", "set", "waffle"]),
        (has_any("nihil", "nil") and has_any("cambia", "pon", "modo", "switch", "familia", "family", "tema"), "Family → NiHiL", ["inir", "panelFamily", "set", "nihil"]),
        (has_any("material") and has_any("cambia", "pon", "modo", "switch", "familia", "family", "tema"), "Family → Material", ["inir", "panelFamily", "set", "ii"]),
        (has_any("familia", "family", "tema") and has_any("siguiente", "next", "otra", "otro", "cambia", "cycle"), "Cycle family", ["inir", "panelFamily", "cycle"]),
        (has_any("volumen", "volume", "sonido", "audio") and has_any("sube", "subir", "mas", "arriba", "up", "raise", "increase", "louder", "aumenta", "alza", "monte"), "Volume +10%", ["wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", "10%+"]),
        (has_any("volumen", "volume", "sonido", "audio") and has_any("baja", "bajar", "menos", "abajo", "down", "lower", "decrease", "quieter", "abaixa", "baisse"), "Volume -10%", ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "10%-"]),
        (has_any("silencia", "silenciar", "mute", "mutear", "calla", "stumm", "muet"), "Toggle mute", ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]),
        (has_any("pausa", "pausar", "pause", "reproduce", "reproducir", "play") and not has_any("siguiente", "anterior", "next", "previous"), "Media Play/Pause", ["inir", "mpris", "playPause"]),
        (has_any("siguiente", "next", "skip", "salta") and has_any("cancion", "musica", "track", "song", "pista", "video"), "Next track", ["inir", "mpris", "next"]),
        (has_any("anterior", "previous", "prev", "regresa") and has_any("cancion", "musica", "track", "song", "pista"), "Previous track", ["inir", "mpris", "previous"]),
        (has_any("izquierdo", "izquierda", "left") and has_any("panel", "barra", "sidebar", "abre", "cierra", "open"), "Toggle Left Sidebar", ["inir", "sidebarLeft", "toggle"]),
        (has_any("derecho", "derecha", "right") and has_any("panel", "barra", "sidebar", "abre", "cierra", "open"), "Toggle Right Sidebar", ["inir", "sidebarRight", "toggle"]),
        (has_any("overview", "vista", "ventanas", "escritorio", "apercu", "ubersicht"), "Toggle Overview", ["inir", "overview", "toggle"]),
        (has_any("captura", "screenshot", "pantallazo", "foto", "snip"), "Screenshot", ["inir", "region", "screenshot"]),
        (has_any("bloquea", "bloquear", "lock") and has_any("pantalla", "screen", "pc", "sesion", "session"), "Lock screen", ["inir", "lock", "activate"]),
        (has_any("terminal", "kitty", "consola") and has_any("abre", "abrir", "open", "lanza", "launch"), "Launch terminal", ["inir", "terminal"]),
        (has_any("archivos", "files", "nautilus", "carpetas") and has_any("abre", "abrir", "open"), "Launch Files", ["gio", "open", str(Path.home())]),
        (has_any("navegador", "browser", "firefox", "brave", "chrome") and has_any("abre", "abrir", "open"), "Launch browser", ["inir", "browser"]),
        (has_any("calendario", "calendar") and has_any("abre", "abrir", "open", "cierra", "toggle"), "Toggle iNiRCalendar", ["inir", "inircalendar", "toggle"]),
        (has_any("impresora", "printer", "print") and has_any("abre", "abrir", "open", "cierra", "toggle"), "Toggle iNiRPrint", ["inir", "inirprint", "toggle"]),
        (has_any("telefono", "celular", "phone", "connect") and has_any("abre", "abrir", "open", "cierra", "toggle"), "Toggle iNiRConnect", ["inir", "inirconnect", "toggle"]),
        (has_any("notificaciones", "notifications", "molestar", "disturb", "dnd") and has_any("silencia", "silenciar", "no", "silence", "mute", "oculta", "apaga"), "Toggle Do Not Disturb", ["inir", "notifications", "toggleSilent"]),
        (has_any("notificaciones", "notifications") and has_any("limpia", "limpiar", "borra", "borrar", "clear"), "Clear notifications", ["inir", "notifications", "clearAll"]),
        (has_any("pomodoro"), "Toggle Pomodoro", ["inir", "timer", "pomodoro"]),
        (has_any("oscuro", "dark") and has_any("modo", "tema", "mode", "theme", "pon", "cambia"), "Dark mode", ["inir", "color-mode", "set", "dark"]),
        (has_any("claro", "light") and has_any("modo", "tema", "mode", "theme", "pon", "cambia"), "Light mode", ["inir", "color-mode", "set", "light"]),
        (has_any("juego", "gaming", "gamemode") and has_any("modo", "mode", "activa", "pon", "toggle"), "Toggle Game Mode", ["inir", "gamemode", "toggle"]),
    ]
    for matched, label, argv in fuzzy_rules:
        if matched:
            subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
            emit({"ok": True, "matched": True, "label": label, "action": " ".join(argv), "spoken": raw_text})
            return

    emit({"ok": True, "matched": False, "spoken": raw_text})


