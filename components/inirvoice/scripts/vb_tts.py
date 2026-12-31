from __future__ import annotations
from vb_common import *

def cmd_speak(args: argparse.Namespace) -> None:
    source = (args.source or "stdin").lower()
    if source == "clipboard":
        r = subprocess.run(["wl-paste", "--no-newline"], capture_output=True, text=True) if shutil.which("wl-paste") else None
        text = r.stdout.strip() if r and r.returncode == 0 else ""
    elif source == "selection":
        r = subprocess.run(["wl-paste", "--primary", "--no-newline"], capture_output=True, text=True) if shutil.which("wl-paste") else None
        text = r.stdout.strip() if r and r.returncode == 0 else ""
    else:
        text = (os.environ.get("INIRVOICE_TEXT", "") or sys.stdin.read()).strip()

    if not text:
        emit({"type": "error", "error": "Nothing to read aloud"})
        return

    engine = (args.engine or "auto").lower()
    speed = max(0.6, min(2.0, float(args.speed or 1.0)))
    voice = (args.voice or "").strip()
    raw_lang = (args.language or "auto").strip()
    if not raw_lang or raw_lang == "auto":
        raw_lang = os.environ.get("LC_ALL") or os.environ.get("LANG") or "en"
    lang = raw_lang.split("_")[0].split("-")[0].lower()

    piper_bin = shutil.which("piper") or shutil.which("piper-tts") or ""
    piper_voices = find_piper_voices()
    edge_bin = find_edge_tts_bin()
    espeak_bin = shutil.which("espeak-ng") or shutil.which("espeak") or ""

    if engine == "auto":
        if piper_bin and piper_voices:
            engine = "piper"
        elif edge_bin:
            engine = "edge"
        elif espeak_bin:
            engine = "espeak"
        else:
            emit({"type": "error", "error": "No TTS engine installed (install piper-tts, edge-tts or espeak-ng)"})
            return

    emit({"type": "speaking", "engine": engine, "text": text[:160]})

    tmp_audio = Path(tempfile.gettempdir()) / f"inirvoice-tts-{uuid.uuid4().hex[:8]}"
    player_cmd = None
    if shutil.which("ffplay"):
        player_cmd = lambda p: ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", str(p)]
    elif shutil.which("pw-play"):
        player_cmd = lambda p: ["pw-play", str(p)]
    elif shutil.which("paplay"):
        player_cmd = lambda p: ["paplay", str(p)]

    try:
        if engine == "piper":
            if not (piper_bin and piper_voices):
                emit({"type": "error", "error": "Piper binary or .onnx voice model not found"})
                return
            model_path = piper_voices[0]["path"]
            for v in piper_voices:
                if voice and voice in (v["name"], v["path"]):
                    model_path = v["path"]
                    break
            wav_file = tmp_audio.with_suffix(".wav")
            length_scale = str(round(1.0 / speed, 2))
            p1 = subprocess.run(
                [piper_bin, "--model", model_path, "--length_scale", length_scale, "--output_file", str(wav_file)],
                input=text.encode("utf-8"),
                capture_output=True,
            )
            if p1.returncode != 0 or not wav_file.is_file():
                emit({"type": "error", "error": (p1.stderr.decode("utf-8", "replace") or "piper failed")[:220]})
                return
            if player_cmd:
                subprocess.run(player_cmd(wav_file), check=False)
            wav_file.unlink(missing_ok=True)
        elif engine == "edge":
            if not edge_bin:
                emit({"type": "error", "error": "edge-tts not installed"})
                return
            mp3_file = tmp_audio.with_suffix(".mp3")
            default_voice = "es-MX-DaliaNeural" if lang == "es" else "en-US-AriaNeural"
            rate_pct = int(round((speed - 1.0) * 100))
            rate_arg = f"{rate_pct:+d}%"
            p1 = subprocess.run(
                [edge_bin, "--voice", voice or default_voice, f"--rate={rate_arg}", "--text", text, "--write-media", str(mp3_file)],
                capture_output=True,
                text=True,
            )
            if p1.returncode != 0 or not mp3_file.is_file():
                emit({"type": "error", "error": (p1.stderr or "edge-tts failed")[:220]})
                return
            if player_cmd:
                subprocess.run(player_cmd(mp3_file), check=False)
            mp3_file.unlink(missing_ok=True)
        elif engine == "espeak":
            if not espeak_bin:
                emit({"type": "error", "error": "espeak-ng not installed"})
                return
            wpm = str(int(round(165 * speed)))
            es_voice = voice or ("es-419" if lang == "es" else "en")
            subprocess.run([espeak_bin, "-v", es_voice, "-s", wpm, text], check=False)
        else:
            emit({"type": "error", "error": f"Unknown TTS engine: {engine}"})
            return
        emit({"type": "done"})
    except Exception as e:
        emit({"type": "error", "error": str(e)})


