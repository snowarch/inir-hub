#!/usr/bin/env python3
"""iNiRVoice backend CLI entrypoint — delegates to modular vb_* helpers."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from vb_audio import cmd_probe, cmd_record
from vb_commands_data import cmd_apps
from vb_memos import cmd_memos
from vb_models import cmd_delete_model, cmd_download_model, cmd_setup_runtime
from vb_routines import cmd_command, cmd_run_routine, cmd_stop_bg_media
from vb_stt import cmd_inject, cmd_transcribe
from vb_tts import cmd_speak

def main() -> None:
    parser = argparse.ArgumentParser(prog="voice_backend.py")
    sub = parser.add_subparsers(dest="cmd", required=True)

    sub.add_parser("probe")

    p_rec = sub.add_parser("record")
    p_rec.add_argument("--out", default="")
    p_rec.add_argument("--max-sec", default="120")
    p_rec.add_argument("--source", default="auto")
    p_rec.add_argument("--auto-stop-silence", default="0")

    p_tr = sub.add_parser("transcribe")
    p_tr.add_argument("--audio", required=True)
    p_tr.add_argument("--provider", default="auto")
    p_tr.add_argument("--language", default="auto")
    p_tr.add_argument("--model", default="")

    p_inj = sub.add_parser("inject")
    p_inj.add_argument("--mode", default="type")

    p_dl = sub.add_parser("download-model")
    p_dl.add_argument("--name", required=True)

    p_dm = sub.add_parser("delete-model")
    p_dm.add_argument("--name", required=True)

    sub.add_parser("setup-runtime")
    sub.add_parser("apps")
    sub.add_parser("run-routine")
    sub.add_parser("stop-bg-media")

    p_mem = sub.add_parser("memos")
    p_mem.add_argument("action", choices=["list", "save", "delete", "rename", "toggle-pin", "set-tag", "update-transcript", "export", "open-exports"])
    p_mem.add_argument("--id", default="")
    p_mem.add_argument("--audio", default="")
    p_mem.add_argument("--title", default="")
    p_mem.add_argument("--tag", default="")
    p_mem.add_argument("--format", default="ogg")
    p_mem.add_argument("--duration", default="0")
    p_mem.add_argument("--transcript", default="")
    p_mem.add_argument("--waveform", default="[]")
    p_mem.add_argument("--stdin", action="store_true")

    p_cmd = sub.add_parser("command")
    p_cmd.add_argument("--text", default="")
    p_cmd.add_argument("--routine-id", default="")
    p_cmd.add_argument("--test-draft", action="store_true")
    p_cmd.add_argument("--stdin", action="store_true")

    p_spk = sub.add_parser("speak")
    p_spk.add_argument("--source", default="stdin")
    p_spk.add_argument("--engine", default="auto")
    p_spk.add_argument("--speed", default="1.0")
    p_spk.add_argument("--voice", default="")
    p_spk.add_argument("--language", default="auto")

    args = parser.parse_args()
    dispatch = {
        "probe": cmd_probe,
        "record": cmd_record,
        "transcribe": cmd_transcribe,
        "inject": cmd_inject,
        "download-model": cmd_download_model,
        "delete-model": cmd_delete_model,
        "setup-runtime": cmd_setup_runtime,
        "apps": cmd_apps,
        "run-routine": cmd_run_routine,
        "stop-bg-media": cmd_stop_bg_media,
        "memos": cmd_memos,
        "command": cmd_command,
        "speak": cmd_speak,
    }
    dispatch[args.cmd](args)


if __name__ == "__main__":
    main()
