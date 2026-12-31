#!/usr/bin/env python3
"""iNiRVoice backend — pure Python 3 stdlib audio, hybrid STT, voice memos, commands & TTS."""

from __future__ import annotations

import argparse
import base64
import concurrent.futures
import datetime
import json
import math
import os
import re
import shlex
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import threading
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import uuid
import wave
from pathlib import Path

DATA_DIR = Path.home() / ".local" / "share" / "inirvoice"
VENV_DIR = DATA_DIR / "venv"
VENV_PY = VENV_DIR / "bin" / "python"
VENV_EDGE_TTS = VENV_DIR / "bin" / "edge-tts"
MODELS_DIR = DATA_DIR / "models"
MEMOS_DIR = DATA_DIR / "memos"
MEMOS_INDEX = MEMOS_DIR / "index.json"
EXPORT_DIR = Path.home() / "Music" / "iNiRVoice"
CONFIG_PATH = Path.home() / ".config" / "inir" / "plugins" / "inirvoice.json"

WHISPER_MODELS = {
    "tiny-q5_1": {
        "file": "ggml-tiny-q5_1.bin",
        "sizeMb": 31,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny-q5_1.bin",
        "label": "Tiny Q5 · Multilingual · Ultra-fast",
        "badge": "Q5 · FAST",
        "recommended": False,
    },
    "tiny": {
        "file": "ggml-tiny.bin",
        "sizeMb": 75,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.bin",
        "label": "Tiny · Multilingual · Fast",
        "badge": "FULL",
        "recommended": False,
    },
    "base-q5_1": {
        "file": "ggml-base-q5_1.bin",
        "sizeMb": 57,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base-q5_1.bin",
        "label": "Base Q5 · Multilingual · Balanced",
        "badge": "Q5 · BEST",
        "recommended": True,
    },
    "base": {
        "file": "ggml-base.bin",
        "sizeMb": 142,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.bin",
        "label": "Base · Multilingual · Balanced",
        "badge": "FULL",
        "recommended": False,
    },
    "small-q5_1": {
        "file": "ggml-small-q5_1.bin",
        "sizeMb": 181,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small-q5_1.bin",
        "label": "Small Q5 · Multilingual · High accuracy",
        "badge": "Q5 · PRO",
        "recommended": False,
    },
    "small": {
        "file": "ggml-small.bin",
        "sizeMb": 466,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.bin",
        "label": "Small · Multilingual · Full precision",
        "badge": "FULL",
        "recommended": False,
    },
    "medium-q5_0": {
        "file": "ggml-medium-q5_0.bin",
        "sizeMb": 514,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-medium-q5_0.bin",
        "label": "Medium Q5 · Multilingual · Studio",
        "badge": "Q5 · MAX",
        "recommended": False,
    },
    "tiny.en": {
        "file": "ggml-tiny.en.bin",
        "sizeMb": 75,
        "url": "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.en.bin",
        "label": "Tiny EN · English only · Fast",
        "badge": "EN",
        "recommended": False,
    },
}


def emit(obj: dict) -> None:
    try:
        sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
        sys.stdout.flush()
    except BrokenPipeError:
        pass


def find_whisper_bin() -> str:
    for name in ("whisper-cli", "whisper-cpp", "whisper-main", "whisper"):
        found = shutil.which(name)
        if found:
            return found
    return ""


def find_local_models() -> list[dict]:
    search_dirs = [
        MODELS_DIR,
        Path.home() / ".local" / "share" / "whisper.cpp",
        Path.home() / ".cache" / "whisper",
        Path("/usr/share/whisper.cpp"),
    ]
    found: list[dict] = []
    seen: set[str] = set()
    for d in search_dirs:
        if not d.is_dir():
            continue
        for p in sorted(d.glob("*.bin")):
            key = p.name
            if key in seen or p.stat().st_size < 1_000_000:
                continue
            seen.add(key)
            found.append({
                "name": p.stem.replace("ggml-", ""),
                "file": p.name,
                "path": str(p),
                "sizeMb": round(p.stat().st_size / (1024 * 1024), 1),
            })
    return found


def has_faster_whisper() -> bool:
    try:
        import importlib.util
        return importlib.util.find_spec("faster_whisper") is not None
    except Exception:
        return False


def has_venv_pywhispercpp() -> bool:
    if not VENV_PY.is_file():
        return False
    try:
        r = subprocess.run(
            [str(VENV_PY), "-c", "import pywhispercpp"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
        return r.returncode == 0
    except Exception:
        return False


def find_edge_tts_bin() -> str:
    if VENV_EDGE_TTS.is_file():
        return str(VENV_EDGE_TTS)
    return shutil.which("edge-tts") or ""


def find_piper_voices() -> list[dict]:
    dirs = [
        DATA_DIR / "voices",
        Path.home() / ".local" / "share" / "piper",
        Path.home() / ".local" / "share" / "piper-voices",
        Path("/usr/share/piper-voices"),
    ]
    out: list[dict] = []
    seen: set[str] = set()
    for d in dirs:
        if not d.is_dir():
            continue
        for p in sorted(d.rglob("*.onnx")):
            if p.name in seen:
                continue
            seen.add(p.name)
            out.append({"name": p.stem, "path": str(p)})
    return out



BACKEND_SCRIPT = Path(__file__).resolve().parent / 'voice_backend.py'
