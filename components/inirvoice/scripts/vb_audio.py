from __future__ import annotations
from vb_common import *

def list_mic_sources() -> list[dict]:
    """List real microphone sources (excluding speaker .monitor loopbacks) via pactl."""
    if not shutil.which("pactl"):
        return []
    try:
        r = subprocess.run(["pactl", "list", "sources"], capture_output=True, text=True, timeout=4)
        if r.returncode != 0:
            return []
        sources: list[dict] = []
        cur: dict = {}
        for line in r.stdout.splitlines():
            if line.startswith("Source #"):
                if cur.get("name") and ".monitor" not in cur["name"]:
                    sources.append(cur)
                cur = {}
            elif "\tName: " in line:
                cur["name"] = line.split("Name: ", 1)[1].strip()
            elif "\tDescription: " in line:
                cur["label"] = line.split("Description: ", 1)[1].strip()
            elif "\tState: " in line:
                cur["state"] = line.split("State: ", 1)[1].strip()
            elif "Mute: " in line:
                cur["muted"] = "yes" in line.lower()
        if cur.get("name") and ".monitor" not in cur["name"]:
            sources.append(cur)
        return sources
    except Exception:
        return []


def _bluetooth_is_a2dp_only(bluez_source_name: str) -> bool:
    """Return True if the Bluetooth card backing `bluez_source_name` is in A2DP (output-only) mode."""
    if not shutil.which("pactl") or "bluez_input." not in bluez_source_name:
        return False
    mac = bluez_source_name.split("bluez_input.", 1)[1].replace(":", "_")
    try:
        r = subprocess.run(["pactl", "list", "cards"], capture_output=True, text=True, timeout=4)
        if r.returncode != 0:
            return False
        in_card = False
        for line in r.stdout.splitlines():
            if line.startswith("Card #"):
                in_card = False
            elif f"bluez_card.{mac}" in line:
                in_card = True
            elif in_card and "Active Profile:" in line:
                prof = line.split("Active Profile:", 1)[1].strip().lower()
                return prof.startswith("a2dp")
    except Exception:
        pass
    return False


def resolve_mic_target(requested: str) -> tuple[str, bool]:
    """Resolve (pw_target_name, is_bluetooth). Smartly bypasses silent A2DP-only bluez_input!"""
    req = (requested or "auto").strip()
    if req and req != "auto":
        return req, ("bluez_" in req)

    if not shutil.which("pactl"):
        return "", False

    try:
        r = subprocess.run(["pactl", "get-default-source"], capture_output=True, text=True, timeout=3)
        default_src = r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        default_src = ""

    # If default mic is a Bluetooth headset currently in A2DP (high-quality audio, no active HFP mic),
    # automatically fall back to the laptop/USB hardware mic so dictation works instantly without breaking LDAC!
    if default_src.startswith("bluez_input.") and _bluetooth_is_a2dp_only(default_src):
        sources = list_mic_sources()
        non_bt = [s for s in sources if not s.get("name", "").startswith("bluez_") and not s.get("muted", False)]
        # Prefer Digital/Internal/USB mics (e.g., Mic1 / Digital Microphone) over unplugged 3.5mm Stereo Jack (Mic2)
        non_bt.sort(key=lambda s: (
            0 if any(k in (s.get("label", "") + " " + s.get("name", "")).lower() for k in ("usb", "digital", "mic1", "internal", "dmic")) else 1,
            s.get("name", ""),
        ))
        if non_bt:
            return non_bt[0]["name"], False

    return default_src, ("bluez_" in default_src)


def cmd_probe(_args: argparse.Namespace) -> None:
    recorders = [c for c in ("pw-record", "parecord", "arecord") if shutil.which(c)]
    players = [c for c in ("ffplay", "pw-play", "paplay", "aplay") if shutil.which(c)]
    typers = [c for c in ("wtype", "ydotool") if shutil.which(c)]
    tts_engines = []
    piper_bin = shutil.which("piper") or shutil.which("piper-tts") or ""
    piper_voices = find_piper_voices()
    if piper_bin and piper_voices:
        tts_engines.append("piper")
    edge_bin = find_edge_tts_bin()
    if edge_bin:
        tts_engines.append("edge")
    espeak_bin = shutil.which("espeak-ng") or shutil.which("espeak") or ""
    if espeak_bin:
        tts_engines.append("espeak")

    whisper_bin = find_whisper_bin()
    pywhisper = has_venv_pywhispercpp()
    local_models = find_local_models()
    fw = has_faster_whisper()
    local_engine = bool(whisper_bin or pywhisper or fw)

    catalog = []
    installed_files = {m["file"] for m in local_models}
    for key, info in WHISPER_MODELS.items():
        catalog.append({
            "id": key,
            "file": info["file"],
            "sizeMb": info["sizeMb"],
            "label": info["label"],
            "badge": info.get("badge", ""),
            "recommended": bool(info.get("recommended", False)),
            "installed": info["file"] in installed_files,
        })

    emit({
        "ok": True,
        "recorders": recorders,
        "players": players,
        "typers": typers,
        "hasClipboard": bool(shutil.which("wl-copy") and shutil.which("wl-paste")),
        "hasFfmpeg": bool(shutil.which("ffmpeg")),
        "hasMpv": bool(shutil.which("mpv")),
        "whisperBin": whisper_bin,
        "pywhispercpp": pywhisper,
        "fasterWhisper": fw,
        "localEngineInstalled": local_engine,
        "localSttReady": bool(((whisper_bin or pywhisper) and local_models) or fw),
        "localModels": local_models,
        "modelCatalog": catalog,
        "ttsEngines": tts_engines,
        "piperBin": piper_bin,
        "piperVoices": piper_voices,
        "edgeBin": edge_bin,
        "espeakBin": espeak_bin,
        "micSources": list_mic_sources(),
    })


def _open_recorder_cmd(target: str = "", is_bt: bool = False) -> list[str]:
    if shutil.which("pw-record"):
        cmd = ["pw-record", "--container=raw", "--format", "s16", "--rate", "16000", "--channels", "1"]
        if is_bt:
            cmd += ["--media-category=Capture", "--media-role=Communication"]
        if target:
            cmd += ["--target", target]
        cmd.append("-")
        return cmd
    if shutil.which("parecord"):
        cmd = ["parecord", "--raw", "--format=s16le", "--rate=16000", "--channels=1"]
        if target:
            cmd += ["-d", target]
        return cmd
    if shutil.which("arecord"):
        return ["arecord", "-q", "-t", "raw", "-f", "S16_LE", "-r", "16000", "-c", "1", "-"]
    return []


def _downsample_waveform(samples: list[float], bars: int = 48) -> list[float]:
    if not samples:
        return [0.05] * bars
    n = len(samples)
    out = []
    for i in range(bars):
        a = int(i * n / bars)
        b = max(a + 1, int((i + 1) * n / bars))
        chunk = samples[a:b]
        val = max(chunk) if chunk else 0.0
        out.append(round(min(1.0, max(0.05, val)), 3))
    return out


def cmd_record(args: argparse.Namespace) -> None:
    target, is_bt = resolve_mic_target(getattr(args, "source", "auto"))
    rec_cmd = _open_recorder_cmd(target, is_bt)
    if not rec_cmd:
        emit({"type": "error", "error": "No audio recorder found (install pipewire/pw-record, parecord or arecord)"})
        return

    out_path = Path(args.out) if args.out else Path(tempfile.gettempdir()) / f"inirvoice-{uuid.uuid4().hex[:8]}.wav"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    max_sec = max(2.0, float(args.max_sec or 120.0))
    auto_silence = float(getattr(args, "auto_stop_silence", 0.0) or 0.0)

    stop_flag = threading.Event()
    cancel_flag = threading.Event()

    def _handle_sig(_s, _f):
        stop_flag.set()

    signal.signal(signal.SIGTERM, _handle_sig)
    signal.signal(signal.SIGINT, _handle_sig)

    def _stdin_reader():
        try:
            for line in sys.stdin:
                cmd = line.strip().lower()
                if cmd in ("stop", "done", "quit"):
                    stop_flag.set()
                    break
                if cmd == "cancel":
                    cancel_flag.set()
                    stop_flag.set()
                    break
        except Exception:
            pass

    t_in = threading.Thread(target=_stdin_reader, daemon=True)
    t_in.start()

    proc = subprocess.Popen(rec_cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    pcm_chunks: list[bytes] = []
    rms_history: list[float] = []
    bar_window: list[float] = [0.05] * 24
    start_t = time.monotonic()
    chunk_bytes = 1600  # 50 ms of 16kHz 16-bit mono PCM (20 Hz level updates)
    heard_speech = False
    last_voice_t = start_t

    try:
        while not stop_flag.is_set():
            if time.monotonic() - start_t >= max_sec:
                break
            data = proc.stdout.read(chunk_bytes) if proc.stdout else b""
            if not data:
                if proc.poll() is not None:
                    break
                continue
            pcm_chunks.append(data)
            n_samples = len(data) // 2
            if n_samples > 0:
                vals = struct.unpack(f"<{n_samples}h", data[: n_samples * 2])
                sq = sum(v * v for v in vals) / n_samples
                # Responsive curve so normal speech (rms ~1200..4500) animates the waveform cleanly
                rms = min(1.0, math.pow(min(1.0, math.sqrt(sq) / 6200.0), 0.78))
                peak = min(1.0, max(abs(v) for v in vals) / 22000.0)
            else:
                rms = 0.0
                peak = 0.0
            rms_history.append(rms)
            bar_window = bar_window[1:] + [round(max(0.05, rms), 3)]
            now_t = time.monotonic()
            if rms >= 0.08 or peak >= 0.12:
                heard_speech = True
                last_voice_t = now_t
            emit({
                "type": "level",
                "rms": round(rms, 3),
                "peak": round(peak, 3),
                "sec": round(now_t - start_t, 2),
                "bars": bar_window,
            })
            if auto_silence >= 0.8 and heard_speech and (now_t - last_voice_t) >= auto_silence and (now_t - start_t) >= 1.2:
                break
    finally:
        try:
            proc.terminate()
            proc.wait(timeout=1.0)
        except Exception:
            try:
                proc.kill()
            except Exception:
                pass

    if cancel_flag.is_set():
        emit({"type": "cancelled"})
        return

    raw = b"".join(pcm_chunks)
    if len(raw) < 1600:
        emit({"type": "error", "error": "Recording too short or microphone silent"})
        return

    # Trim any container header if a fallback recorder emitted one (WAV RIFF or AU .snd)
    if raw[:4] == b"RIFF" and len(raw) > 44:
        raw = raw[44:]
    elif raw[:4] == b".snd" and len(raw) > 24:
        raw = raw[24:]
    if len(raw) % 2 == 1:
        raw = raw[:-1]

    # Gentle gain normalization if microphone recording was quiet (improves Whisper accuracy!)
    n_tot = len(raw) // 2
    if n_tot > 0:
        samples = struct.unpack(f"<{n_tot}h", raw)
        max_amp = max((abs(v) for v in samples), default=0)
        if 400 < max_amp < 14000:
            gain = min(4.5, 22000.0 / max_amp)
            boosted = [max(-32768, min(32767, int(v * gain))) for v in samples]
            raw = struct.pack(f"<{n_tot}h", *boosted)

    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(16000)
        wf.writeframes(raw)

    duration = round(len(raw) / (16000.0 * 2.0), 2)
    emit({
        "type": "done",
        "path": str(out_path),
        "duration": duration,
        "waveform": _downsample_waveform(rms_history, 48),
    })


