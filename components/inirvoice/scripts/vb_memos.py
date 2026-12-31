from __future__ import annotations
from vb_common import *

def _load_memos() -> list[dict]:
    MEMOS_DIR.mkdir(parents=True, exist_ok=True)
    if not MEMOS_INDEX.is_file():
        return []
    try:
        data = json.loads(MEMOS_INDEX.read_text(encoding="utf-8"))
        out = []
        for m in data:
            p = Path(m.get("path", ""))
            if not p.is_file():
                continue
            m.setdefault("pinned", False)
            m.setdefault("tag", "note")
            m["sizeKb"] = round(p.stat().st_size / 1024.0, 1)
            out.append(m)
        out.sort(key=lambda x: (0 if x.get("pinned") else 1, -float(x.get("createdTs", 0))))
        return out
    except Exception:
        return []


def _memos_stats(items: list[dict]) -> dict:
    tot_dur = round(sum(float(m.get("duration", 0)) for m in items), 1)
    tot_kb = sum(float(m.get("sizeKb", 0)) for m in items)
    return {
        "count": len(items),
        "totalDuration": tot_dur,
        "totalMb": round(tot_kb / 1024.0, 2),
        "pinnedCount": sum(1 for m in items if m.get("pinned")),
        "transcribedCount": sum(1 for m in items if (m.get("transcript") or "").strip()),
    }


def _save_memos(items: list[dict]) -> None:
    MEMOS_DIR.mkdir(parents=True, exist_ok=True)
    MEMOS_INDEX.write_text(json.dumps(items, ensure_ascii=False, indent=2), encoding="utf-8")


def cmd_memos(args: argparse.Namespace) -> None:
    action = args.action
    items = _load_memos()

    if action == "list":
        emit({"ok": True, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "save":
        src = Path(args.audio or "")
        if not src.is_file():
            emit({"ok": False, "error": "Source wav missing"})
            return
        memo_id = f"memo-{datetime.datetime.now().strftime('%Y%m%d-%H%M%S')}-{uuid.uuid4().hex[:4]}"
        dst = MEMOS_DIR / f"{memo_id}.wav"
        shutil.copy2(src, dst)
        # Clean up temporary /tmp wav copy now that memo is safely saved
        try:
            if src.parent == Path(tempfile.gettempdir()) and src.name.startswith("inirvoice-"):
                src.unlink(missing_ok=True)
        except Exception:
            pass
        try:
            waveform = json.loads(args.waveform or "[]")
        except Exception:
            waveform = [0.2] * 48
        title = (args.title or "").strip() or datetime.datetime.now().strftime("Memo %d/%m %H:%M")
        entry = {
            "id": memo_id,
            "title": title,
            "path": str(dst),
            "createdAt": datetime.datetime.now().strftime("%Y-%m-%d %H:%M"),
            "createdTs": time.time(),
            "duration": round(float(args.duration or 0), 2),
            "transcript": (args.transcript or "").strip(),
            "waveform": waveform[:48],
            "pinned": False,
            "tag": (getattr(args, "tag", "") or "note").strip() or "note",
            "sizeKb": round(dst.stat().st_size / 1024.0, 1),
        }
        items.insert(0, entry)
        items.sort(key=lambda x: (0 if x.get("pinned") else 1, -float(x.get("createdTs", 0))))
        _save_memos(items)
        emit({"ok": True, "memo": entry, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "delete":
        target = args.id or ""
        kept = []
        for m in items:
            if m.get("id") == target:
                try:
                    Path(m.get("path", "")).unlink(missing_ok=True)
                except Exception:
                    pass
            else:
                kept.append(m)
        _save_memos(kept)
        emit({"ok": True, "memos": kept, "stats": _memos_stats(kept)})
        return

    if action == "rename":
        target = args.id or ""
        new_title = (os.environ.get("INIRVOICE_TEXT", "") or (args.title or "")).strip()
        if new_title:
            for m in items:
                if m.get("id") == target:
                    m["title"] = new_title
                    break
            _save_memos(items)
        emit({"ok": True, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "toggle-pin":
        target = args.id or ""
        for m in items:
            if m.get("id") == target:
                m["pinned"] = not bool(m.get("pinned", False))
                break
        items.sort(key=lambda x: (0 if x.get("pinned") else 1, -float(x.get("createdTs", 0))))
        _save_memos(items)
        emit({"ok": True, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "set-tag":
        target = args.id or ""
        tag = (getattr(args, "tag", "") or "note").strip() or "note"
        for m in items:
            if m.get("id") == target:
                m["tag"] = tag
                break
        _save_memos(items)
        emit({"ok": True, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "update-transcript":
        target = args.id or ""
        text = (os.environ.get("INIRVOICE_TEXT", "") or (sys.stdin.read() if args.stdin else (args.transcript or ""))).strip()
        for m in items:
            if m.get("id") == target:
                m["transcript"] = text
                # Auto-suggest clean title from first 5 words if still default "Memo DD/MM HH:MM"
                if text and re.match(r"^Memo \d{2}/\d{2} \d{2}:\d{2}$", str(m.get("title", ""))):
                    words = text.split()[:6]
                    short = " ".join(words).rstrip(".,;:!?")
                    if len(short) >= 4:
                        m["title"] = short[:42]
                break
        _save_memos(items)
        emit({"ok": True, "memos": items, "stats": _memos_stats(items)})
        return

    if action == "export":
        target = args.id or ""
        memo = next((m for m in items if m.get("id") == target), None)
        if not memo:
            emit({"ok": False, "error": "Memo not found"})
            return
        EXPORT_DIR.mkdir(parents=True, exist_ok=True)
        safe = re.sub(r"[^a-zA-Z0-9_-]+", "_", memo["title"]).strip("_") or memo["id"]
        src = Path(memo["path"])
        fmt = (getattr(args, "format", "") or "ogg").lower()
        if fmt == "mp3" and shutil.which("ffmpeg"):
            out_audio = EXPORT_DIR / f"{safe}.mp3"
            subprocess.run(
                ["ffmpeg", "-y", "-i", str(src), "-c:a", "libmp3lame", "-b:a", "128k", str(out_audio)],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
            )
        elif fmt == "ogg" and shutil.which("ffmpeg"):
            out_audio = EXPORT_DIR / f"{safe}.ogg"
            subprocess.run(
                ["ffmpeg", "-y", "-i", str(src), "-c:a", "libopus", "-b:a", "96k", str(out_audio)],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
            )
        else:
            out_audio = EXPORT_DIR / f"{safe}.wav"
            shutil.copy2(src, out_audio)
        if memo.get("transcript"):
            (EXPORT_DIR / f"{safe}.txt").write_text(memo["transcript"] + "\n", encoding="utf-8")
        emit({"ok": True, "exported": str(out_audio), "stats": _memos_stats(items)})
        return

    if action == "open-exports":
        EXPORT_DIR.mkdir(parents=True, exist_ok=True)
        if shutil.which("xdg-open"):
            subprocess.Popen(["xdg-open", str(EXPORT_DIR)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        emit({"ok": True, "dir": str(EXPORT_DIR)})
        return

    emit({"ok": False, "error": f"Unknown memos action: {action}"})


