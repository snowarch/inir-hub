from __future__ import annotations
from vb_common import *

def cmd_setup_runtime(_args: argparse.Namespace) -> None:
    try:
        emit({"type": "status", "message": "Creating Python environment..."})
        if not VENV_PY.is_file():
            r = subprocess.run([sys.executable, "-m", "venv", str(VENV_DIR)], capture_output=True, text=True, timeout=120)
            if r.returncode != 0:
                emit({"type": "error", "error": (r.stderr or r.stdout or "venv creation failed")[:220]})
                return
        emit({"type": "status", "message": "Installing Whisper + Edge-TTS..."})
        pip_bin = str(VENV_DIR / "bin" / "pip")
        r = subprocess.run(
            [pip_bin, "install", "--no-cache-dir", "--only-binary=:all:", "pywhispercpp", "edge-tts"],
            capture_output=True,
            text=True,
            timeout=300,
        )
        if r.returncode != 0:
            emit({"type": "error", "error": (r.stderr or r.stdout or "pip install failed")[:240]})
            return
        emit({"type": "done"})
    except Exception as e:
        emit({"type": "error", "error": str(e)})


def cmd_download_model(args: argparse.Namespace) -> None:
    key = args.name
    if key not in WHISPER_MODELS:
        emit({"type": "error", "error": f"Unknown model: {key}"})
        return
    info = WHISPER_MODELS[key]
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    dest = MODELS_DIR / info["file"]
    tmp = dest.with_suffix(".bin.part")
    stop_flag = threading.Event()

    def _on_cancel(_sig, _frame) -> None:
        stop_flag.set()

    signal.signal(signal.SIGTERM, _on_cancel)
    signal.signal(signal.SIGINT, _on_cancel)

    emit({
        "type": "progress",
        "pct": 0,
        "mb": 0.0,
        "totalMb": float(info["sizeMb"]),
        "speedKbs": 0,
        "stage": "connecting",
    })

    try:
        # Resolve final CDN redirect URL & check Range support
        final_url = info["url"]
        total = int(info["sizeMb"] * 1024 * 1024)
        supports_range = False
        try:
            hreq = urllib.request.Request(final_url, method="HEAD", headers={"User-Agent": "iNiRVoice/1.0"})
            with urllib.request.urlopen(hreq, timeout=20) as hresp:
                final_url = hresp.url
                cl = hresp.headers.get("Content-Length")
                if cl and cl.isdigit():
                    total = int(cl)
                supports_range = "bytes" in (hresp.headers.get("Accept-Ranges") or "").lower()
        except Exception:
            pass

        t_start = time.monotonic()
        lock = threading.Lock()
        state = {"done": 0, "last_emit": 0.0}

        def _report(force: bool = False) -> None:
            now = time.monotonic()
            if not force and (now - state["last_emit"]) < 0.22:
                return
            state["last_emit"] = now
            dt = max(0.2, now - t_start)
            done = state["done"]
            emit({
                "type": "progress",
                "pct": min(99, int(done * 100 / max(1, total))),
                "mb": round(done / (1024 * 1024), 1),
                "totalMb": round(total / (1024 * 1024), 1),
                "speedKbs": int((done / 1024.0) / dt),
                "stage": "downloading",
            })

        if supports_range and total > 2 * 1024 * 1024:
            # 6-connection parallel Range download in 2 MB slices (4-6x faster on HuggingFace Xet CDN!)
            with open(tmp, "wb") as f:
                f.truncate(total)
            slice_sz = 2 * 1024 * 1024
            ranges = [(s, min(total - 1, s + slice_sz - 1)) for s in range(0, total, slice_sz)]

            def _fetch_slice(seg: tuple[int, int]) -> None:
                s, e = seg
                for attempt in range(3):
                    if stop_flag.is_set():
                        return
                    try:
                        req = urllib.request.Request(
                            final_url,
                            headers={"User-Agent": "iNiRVoice/1.0", "Range": f"bytes={s}-{e}"},
                        )
                        offset = s
                        with urllib.request.urlopen(req, timeout=25) as resp:
                            with open(tmp, "r+b") as out:
                                out.seek(offset)
                                while not stop_flag.is_set():
                                    chunk = resp.read(64 * 1024)
                                    if not chunk:
                                        break
                                    out.write(chunk)
                                    offset += len(chunk)
                                    with lock:
                                        state["done"] += len(chunk)
                                        _report()
                        return
                    except Exception:
                        if attempt == 2:
                            raise
                        time.sleep(0.5 * (attempt + 1))

            with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
                futs = [pool.submit(_fetch_slice, rg) for rg in ranges]
                for f in futs:
                    f.result()
        else:
            req = urllib.request.Request(final_url, headers={"User-Agent": "iNiRVoice/1.0"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                cl = resp.headers.get("Content-Length")
                if cl and cl.isdigit():
                    total = int(cl)
                with open(tmp, "wb") as out:
                    while not stop_flag.is_set():
                        chunk = resp.read(64 * 1024)
                        if not chunk:
                            break
                        out.write(chunk)
                        state["done"] += len(chunk)
                        _report()

        if stop_flag.is_set():
            tmp.unlink(missing_ok=True)
            emit({"type": "cancelled"})
            return

        tmp.replace(dest)
        emit({"type": "done", "id": key, "path": str(dest)})
    except Exception as e:
        try:
            tmp.unlink(missing_ok=True)
        except Exception:
            pass
        emit({"type": "error", "error": str(e)[:220]})


def cmd_delete_model(args: argparse.Namespace) -> None:
    key = (args.name or "").strip()
    info = WHISPER_MODELS.get(key)
    if not info:
        emit({"ok": False, "error": f"Unknown model: {key}"})
        return
    target = MODELS_DIR / info["file"]
    deleted = False
    if target.is_file():
        target.unlink(missing_ok=True)
        deleted = True
    emit({"ok": True, "id": key, "deleted": deleted})


