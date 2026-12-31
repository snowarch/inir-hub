from __future__ import annotations
from vb_common import *

_HALLUCINATION_RE = re.compile(
    r"(\[(?:m[uú]sica|music|blank_audio|silencio|silence|applause|aplausos|risas|laughter|sound|sonido|inaudible|noise|ruido)[^\]]*\]"
    r"|\((?:m[uú]sica|music|silencio|silence|aplausos|applause|risas|laughter)[^)]*\)|[♪♫]+)",
    re.IGNORECASE,
)


def _clean_transcript(text: str) -> str:
    cleaned = _HALLUCINATION_RE.sub("", text or "")
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned


def _transcribe_local(audio_path: str, language: str, model_hint: str) -> dict:
    whisper_bin = find_whisper_bin()
    models = find_local_models()
    chosen = ""
    if models:
        chosen = models[0]["path"]
        if model_hint:
            for m in models:
                if model_hint in (m["name"], m["file"], m["path"]):
                    chosen = m["path"]
                    break

    if whisper_bin and chosen:
        cmd = [whisper_bin, "-m", chosen, "-f", audio_path, "-nt", "--no-prints"]
        if language and language != "auto":
            cmd += ["-l", language.split("_")[0].split("-")[0]]
        else:
            cmd += ["-l", "auto"]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
        if res.returncode != 0:
            err = (res.stderr or res.stdout or "whisper-cli failed").strip()
            return {"ok": False, "error": err[:240]}
        text = " ".join(line.strip() for line in res.stdout.splitlines() if line.strip() and not line.strip().startswith("["))
        return {"ok": True, "provider": "local", "text": text.strip()}

    if has_venv_pywhispercpp() and chosen:
        lang = "" if (not language or language == "auto") else language.split("_")[0].split("-")[0]
        runner = (
            "import json,sys; "
            "from pywhispercpp.model import Model; "
            "m = Model(sys.argv[1], print_realtime=False, print_progress=False, print_timestamps=False, redirect_whispercpp_logs_to=None); "
            "kw = {'language': sys.argv[3]} if sys.argv[3] else {}; "
            "segs = m.transcribe(sys.argv[2], **kw); "
            "txt = ' '.join(s.text.strip() for s in segs if s.text.strip()); "
            "print(json.dumps({'ok': True, 'provider': 'local', 'text': txt}, ensure_ascii=False))"
        )
        res = subprocess.run([str(VENV_PY), "-c", runner, chosen, audio_path, lang], capture_output=True, text=True, timeout=180)
        if res.returncode == 0:
            for line in reversed(res.stdout.splitlines()):
                line = line.strip()
                if line.startswith("{"):
                    try:
                        return json.loads(line)
                    except Exception:
                        pass
        err = (res.stderr or res.stdout or "pywhispercpp failed").strip()
        return {"ok": False, "error": err[:240]}

    if has_faster_whisper():
        try:
            from faster_whisper import WhisperModel
            size = model_hint or "base"
            model = WhisperModel(size, device="cpu", compute_type="int8")
            lang = None if (not language or language == "auto") else language.split("_")[0].split("-")[0]
            segments, _info = model.transcribe(audio_path, language=lang)
            text = " ".join(seg.text.strip() for seg in segments if seg.text.strip())
            return {"ok": True, "provider": "local", "text": text.strip()}
        except Exception as e:
            return {"ok": False, "error": f"faster-whisper error: {e}"}

    return {
        "ok": False,
        "error": "No local Whisper binary/model found. Download a model in Settings or configure Groq/Gemini/OpenAI.",
    }


def _multipart_post(url: str, headers: dict[str, str], fields: dict[str, str], file_field: str, file_path: str) -> dict:
    boundary = f"----iNiRVoice{uuid.uuid4().hex}"
    body = bytearray()
    for k, v in fields.items():
        if not v:
            continue
        body.extend(f"--{boundary}\r\n".encode())
        body.extend(f'Content-Disposition: form-data; name="{k}"\r\n\r\n'.encode())
        body.extend(f"{v}\r\n".encode("utf-8"))

    p = Path(file_path)
    body.extend(f"--{boundary}\r\n".encode())
    body.extend(f'Content-Disposition: form-data; name="{file_field}"; filename="{p.name}"\r\n'.encode())
    body.extend(b"Content-Type: audio/wav\r\n\r\n")
    body.extend(p.read_bytes())
    body.extend(f"\r\n--{boundary}--\r\n".encode())

    req_headers = dict(headers)
    req_headers["Content-Type"] = f"multipart/form-data; boundary={boundary}"
    req = urllib.request.Request(url, data=bytes(body), headers=req_headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", errors="replace")[:260]
        return {"error": f"HTTP {e.code}: {detail}"}
    except Exception as e:
        return {"error": str(e)}


def _transcribe_openai_compat(provider: str, url: str, api_key: str, model: str, audio_path: str, language: str) -> dict:
    if not api_key:
        return {"ok": False, "error": f"Missing {provider} API key"}
    fields = {"model": model, "response_format": "json"}
    if language and language != "auto":
        fields["language"] = language.split("_")[0].split("-")[0]
    res = _multipart_post(url, {"Authorization": f"Bearer {api_key}"}, fields, "file", audio_path)
    if "error" in res:
        err = res["error"]
        if isinstance(err, dict):
            err = err.get("message", str(err))
        return {"ok": False, "error": str(err)[:260]}
    return {"ok": True, "provider": provider, "text": str(res.get("text", "")).strip()}


def _transcribe_gemini(api_key: str, model: str, audio_path: str, language: str) -> dict:
    if not api_key:
        return {"ok": False, "error": "Missing Gemini API key"}
    b64 = base64.b64encode(Path(audio_path).read_bytes()).decode("ascii")
    lang_hint = "" if (not language or language == "auto") else f" The spoken language is {language}."
    payload = {
        "contents": [{
            "parts": [
                {
                    "text": (
                        "Transcribe the following audio verbatim. Output ONLY the spoken text with natural "
                        f"punctuation, no quotes, no commentary, no markdown.{lang_hint}"
                    )
                },
                {"inlineData": {"mimeType": "audio/wav", "data": b64}},
            ]
        }],
        "generationConfig": {"temperature": 0.0},
    }
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        parts = data.get("candidates", [{}])[0].get("content", {}).get("parts", [])
        text = " ".join(str(p.get("text", "")).strip() for p in parts if p.get("text")).strip()
        return {"ok": True, "provider": "gemini", "text": text}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", errors="replace")[:260]
        return {"ok": False, "error": f"Gemini HTTP {e.code}: {detail}"}
    except Exception as e:
        return {"ok": False, "error": str(e)}


def cmd_transcribe(args: argparse.Namespace) -> None:
    audio_path = args.audio
    if not audio_path or not Path(audio_path).is_file():
        emit({"ok": False, "error": "Audio file not found"})
        return

    provider = (args.provider or "auto").lower()
    language = args.language or "auto"
    model_hint = args.model or ""
    groq_key = os.environ.get("INIRVOICE_GROQ_KEY", "").strip()
    gemini_key = os.environ.get("INIRVOICE_GEMINI_KEY", "").strip()
    openai_key = os.environ.get("INIRVOICE_OPENAI_KEY", "").strip()

    if provider == "auto":
        if ((find_whisper_bin() or has_venv_pywhispercpp()) and find_local_models()) or has_faster_whisper():
            provider = "local"
        elif groq_key:
            provider = "groq"
        elif gemini_key:
            provider = "gemini"
        elif openai_key:
            provider = "openai"
        else:
            emit({
                "ok": False,
                "error": "No STT backend ready. Install whisper-cli + download a model in Settings, or add a Groq / Gemini / OpenAI key.",
            })
            return

    if provider == "local":
        res = _transcribe_local(audio_path, language, model_hint)
    elif provider == "groq":
        res = _transcribe_openai_compat(
            "groq",
            "https://api.groq.com/openai/v1/audio/transcriptions",
            groq_key,
            model_hint or "whisper-large-v3-turbo",
            audio_path,
            language,
        )
    elif provider == "openai":
        res = _transcribe_openai_compat(
            "openai",
            "https://api.openai.com/openai/v1/audio/transcriptions",
            openai_key,
            model_hint or "gpt-4o-mini-transcribe",
            audio_path,
            language,
        )
    elif provider == "gemini":
        res = _transcribe_gemini(gemini_key, model_hint or "gemini-2.5-flash", audio_path, language)
    else:
        res = {"ok": False, "error": f"Unknown provider: {provider}"}

    if res.get("ok"):
        res["text"] = _clean_transcript(str(res.get("text", "")))
    # Clean up temporary /tmp/inirvoice-*.wav recordings after transcription (never touch saved memos!)
    try:
        p = Path(audio_path)
        if p.parent == Path(tempfile.gettempdir()) and p.name.startswith("inirvoice-") and p.suffix == ".wav":
            p.unlink(missing_ok=True)
    except Exception:
        pass
    emit(res)


def cmd_inject(args: argparse.Namespace) -> None:
    text = os.environ.get("INIRVOICE_TEXT", "") or sys.stdin.read()
    if not text.strip():
        emit({"ok": False, "error": "Empty text"})
        return
    mode = (args.mode or "type").lower()
    copied = False
    typed = False
    method = "none"

    if mode in ("copy", "both") and shutil.which("wl-copy"):
        subprocess.run(["wl-copy", "--"], input=text.encode("utf-8"), check=False)
        copied = True
        method = "wl-copy"

    if mode in ("type", "both"):
        # Brief pause so any floating HUD focus settles back to the user's window
        time.sleep(0.12)
        if shutil.which("wtype"):
            r = subprocess.run(["wtype", "--", text], capture_output=True)
            if r.returncode == 0:
                typed = True
                method = "wtype"
        if not typed and shutil.which("ydotool"):
            r = subprocess.run(["ydotool", "type", "--", text], capture_output=True)
            if r.returncode == 0:
                typed = True
                method = "ydotool"
        if not typed and not copied and shutil.which("wl-copy"):
            subprocess.run(["wl-copy", "--"], input=text.encode("utf-8"), check=False)
            copied = True
            method = "wl-copy"

    emit({"ok": typed or copied, "typed": typed, "copied": copied, "method": method})


