# iNiRVoice

![iNiRVoice Preview](preview.webp)

> **Native 5-family voice studio, visual multi-step voice routines builder, Voice Memos recorder, and neural TTS for [iNiR Shell](https://github.com/snowarch/inir) on Niri & Wayland.**

**Version:** `1.0.0` · **License:** MIT · **Backend:** Pure Python 3 stdlib (plus optional 1-click zero-`sudo` local Whisper & Edge-TTS venv) · **Families:** ANSi, NiHiL, iRiS, Material (`ii`), Waffle · **Languages:** English (`en_US`), Spanish (`es_419`) + 10-language voice commands

---

## Table of Contents

- [Highlights](#highlights)
- [Quick Start & IPC Commands](#quick-start--ipc-commands)
- [System Dependencies & Distro Install](#system-dependencies--distro-install)
- [Studio Pages & Features](#studio-pages--features)
- [Visual Voice Routines Builder](#visual-voice-routines-builder)
- [Hybrid Offline + Cloud Speech-to-Text](#hybrid-offline--cloud-speech-to-text)
- [Supported iNiR Families & Windowed Mode](#supported-inir-families--windowed-mode)
- [Storage, Privacy & Architecture](#storage-privacy--architecture)
- [Troubleshooting](#troubleshooting)
- [License](#license)

---

## Highlights

- **Global Wayland Dictation (`Mod+Shift+D`)**: Animated bottom audio-only pill with a live 5-family reactive waveform, optional **hands-free Auto-Stop on silence (VAD)**, direct typing into any Wayland window (`wtype` / `ydotool`) or clipboard (`wl-copy`), and persistent dictation history with word counts.
- **Smart Bluetooth A2DP-Safe Microphone Routing**: Detects Bluetooth headphones running in high-quality A2DP stereo mode (LDAC/AAC/SBC) and automatically routes dictation to your active hardware/USB microphone without dropping audio quality or forcing HFP/HSP static — plus a manual microphone picker in Settings.
- **Flagship Voice Memos Studio**: Interactive seekable 48-peak waveform scrubber (`ffplay -ss`), variable playback speed (`1.0x`–`2.0x`), live search & filters (`All`, `Pinned`, `Transcribed`), favorites/pins (`★`), category tags (`Note`, `Idea`, `Meeting`, `Todo`), auto-transcribe + auto-title, inline rename, 2-click safe delete, and `OGG` / `MP3` / `WAV` + `.txt` export to `~/Music/iNiRVoice`.
- **Visual Multi-Step Voice Routines Builder (`Mod+Alt+D`)**: Build multi-action voice commands through a clean menu with zero shell scripting — auto-detects installed desktop apps and your real system defaults (browser, file manager, notes/editor, terminal, music, chat, gaming), supports **Browser / Background Audio (`mpv --no-video`) / Video** links & YouTube search, native iNiR actions (Do Not Disturb, Pomodoro, timers, Dark/Light mode, Game Mode, families, volume/brightness, panels), TTS voice replies, notifications, delays, live draft testing, and 1-click starter templates.
- **10-Language Built-in Voice Commands**: Automatically adapts to your PC/iNiR language (**EN, ES, FR, DE, PT, IT, RU, JA, KO, ZH**) with natural-language fuzzy matching.
- **Neural Text-to-Speech (TTS)**: Read typed text, Wayland clipboard, or highlighted selection aloud with selectable neural voices (`edge-tts`), offline `piper-tts`, or `espeak-ng`, speed control (`0.85x`–`1.50x`), and live word/duration telemetry.
- **Hybrid Offline + Cloud STT**: Offline `whisper.cpp` (`pywhispercpp` / `whisper-cli`) with a **6-connection parallel GGML model downloader** supporting compact quantized `Q5` models (`31 MB`–`514 MB`), non-blocking background downloads, active model switching, and a 1-click zero-`sudo` runtime installer — plus **Groq**, **Gemini**, and **OpenAI** reusing iNiR Keyring keys automatically.
- **Faithful 5-Family Native Surfaces**: Dedicated hosts and unified controls (`VoicePlate`, `VoiceButton`, `VoiceSwitch`, `VoiceSettingRow`, `VoiceSquircle`) matching Material (`ii`), iRiS (`IrisMorphSurface` / `IrisPlate` / `IrisSquircle`), Waffle, NiHiL (`NGlass` / `NFold`), and ANSi (`AnsiVoiceFrame` broken-line TUI, `[ brackets ]`, `[x]/[ ]` switches, draw-pen reveal, CRT scanlines).

---

## Quick Start & IPC Commands

### Install
```bash
# Via iNiR Hub
inir hub install inirvoice

# Manual install
git clone https://github.com/LATAR-web/inirvoice.git ~/.local/share/inir/plugins/inirvoice
inir restart
```

`iNiRVoice` appears automatically in the app launcher of every supported iNiR family.

### IPC Commands
```bash
inir inirvoice toggle            # Toggle the studio panel (Mod+Alt+V)
inir inirvoice open              # Open the studio panel
inir inirvoice close             # Close the studio panel
inir inirvoice dictate           # Start/stop global dictation pill (Mod+Shift+D)
inir inirvoice command           # Listen for a voice command or routine (Mod+Alt+D)
inir inirvoice run "<phrase>"    # Execute a voice command or routine directly
inir inirvoice memo              # Start/stop recording a Voice Memo
inir inirvoice speakClipboard    # Read Wayland clipboard text aloud
inir inirvoice speakSelection    # Read primary Wayland selection aloud
inir inirvoice stopBg            # Stop background audio/video started by a routine
inir inirvoice window            # Toggle standalone floating window mode (Ctrl+W)
inir inirvoice position <pos>    # Set panel position (auto, center, top, bottom, top-left, ...)
inir inirvoice stop              # Stop any active recording, transcription, playback, TTS, or BG media
inir inirvoice status            # Print current JSON status
```

### Optional Niri Keybinds (`~/.config/niri/config.d/90-user-extra.kdl`)
Click **Install Niri hotkeys** inside **Settings → General** (or run `./choices.sh install`) to add:
```kdl
Mod+Alt+V   { spawn "inir" "inirvoice" "toggle"; }
Mod+Shift+D { spawn "inir" "inirvoice" "dictate"; }
Mod+Alt+D   { spawn "inir" "inirvoice" "command"; }
```

### In-Panel Keyboard Shortcuts
| Shortcut | Action |
| :--- | :--- |
| `Alt+1` | Dictate (Global dictation & history) |
| `Alt+2` | Voice Memos Studio |
| `Alt+3` | Voice Commands & Visual Routines |
| `Alt+4` | Speak (Text-to-Speech) |
| `Alt+5` | Settings (General, Audio & STT, Models, System) |
| `Ctrl+W` | Toggle standalone floating window mode |
| `Ctrl+R` | Refresh audio devices, backends & memos |
| `Esc` | Close the panel |

---

## System Dependencies & Distro Install

Only **Python 3** and a **PipeWire/PulseAudio recorder** (`pw-record` / `parec` / `arecord`) are required to start. Optional tools unlock Wayland direct typing, clipboard actions, audio export, background media streams, and offline TTS.

### Dependency Matrix
| Package / Tool | Role in `iNiRVoice` | Level |
| :--- | :--- | :--- |
| `python3` | Pure-stdlib backend (audio capture, STT, memos, routines, parallel downloader) | **Required** |
| `pipewire` (`pw-record`, `pw-play`, `wpctl`) | Low-latency raw PCM recording, playback & volume controls | **Required** |
| `wtype` (or `ydotool`) | Direct Wayland text typing into the focused window | **Recommended** |
| `wl-clipboard` (`wl-copy`, `wl-paste`) | Clipboard dictation, copy/paste & Read Clipboard / Selection TTS | **Recommended** |
| `ffmpeg` (`ffmpeg`, `ffplay`) | Seekable memo waveform scrubbing, playback speed (`atempo`) & OGG/MP3 export | **Recommended** |
| `mpv` + `yt-dlp` | Background audio (`mpv --no-video`) & video playback inside Voice Routines | Optional |
| `libnotify` (`notify-send`) | Desktop notification steps & routine warnings | Optional |
| `espeak-ng` or `piper-tts` | Offline Text-to-Speech (neural `edge-tts` + `pywhispercpp` install in 1 click inside Settings) | Optional |

### Install by Distro

#### Arch Linux / CachyOS / EndeavourOS
```bash
pacman -S pipewire pipewire-pulse wtype wl-clipboard ffmpeg mpv yt-dlp libnotify espeak-ng
```

#### Fedora / Nobara
```bash
dnf install pipewire-utils wtype wl-clipboard ffmpeg mpv yt-dlp libnotify espeak-ng
```

#### Ubuntu / Debian / Pop!_OS
```bash
apt install pipewire-bin wtype wl-clipboard ffmpeg mpv yt-dlp libnotify-bin espeak-ng
```

#### openSUSE (Tumbleweed / Leap)
```bash
zypper install pipewire-tools wtype wl-clipboard ffmpeg mpv yt-dlp libnotify-tools espeak-ng
```

#### NixOS (`configuration.nix`)
```nix
environment.systemPackages = with pkgs; [
  pipewire wtype wl-clipboard ffmpeg mpv yt-dlp libnotify espeak-ng
];
```

---

## Studio Pages & Features

1. **Dictate (`Alt+1`)**: Hero live waveform + VU meter, instant `Mod+Shift+D` global pill, VAD auto-stop toggle, quick language cycle, output mode (`Type directly`, `Clipboard only`, `Type + Copy`), and recent dictation cards with word counts and 1-click **Type**, **Copy**, and **Speak**.
2. **Memos (`Alt+2`)**: Full Voice Memos library with seekable 48-peak waveform scrubber, auto-transcribe & auto-title on save, `1.0x`–`2.0x` playback speed, `OGG`/`MP3`/`WAV` + `.txt` export (`~/Music/iNiRVoice`), live search, `All`/`Pinned`/`Transcribed` filters, category tags, inline rename, and 2-click safe delete.
3. **Commands & Routines (`Alt+3`)**: Listen button + 10-language built-in shell commands + **My Routines** studio with 1-click adaptive templates and the **Visual Routine Builder**.
4. **Speak (`Alt+4`)**: Read typed text, Wayland clipboard, or highlighted selection aloud with engine switcher (`AUTO`, `PIPER`, `EDGE`, `ESPEAK`), neural voice presets, speed control, and live word/duration telemetry.
5. **Settings (`Alt+5`)**: Clean 4-tab settings layout — **General** (hotkeys, native switches, panel/bar placement), **Audio & STT** (smart Bluetooth-safe mic picker, provider, language, API keys with iNiR Keyring reuse), **Models** (6-connection parallel GGML downloader with live MB/speed bars, active model switch & delete), and **System** (TTS defaults & live backend diagnostics).

---

## Visual Voice Routines Builder

Create rich multi-step automations triggered by your voice without writing scripts:

- **Trigger & Identity**: Set a routine name, main phrase (type or click **🎙** to dictate it), optional comma-separated aliases, and an icon.
- **Ordered Multi-Step Pipeline**: Combine as many actions as you want, reorder with `↑ / ↓`, and click **▶ Test** before saving.
- **5 Visual Action Categories**:
  - **iNiR Shell**: Do Not Disturb, Clear Notifications, native Pomodoro / Countdown / Stopwatch, Dark/Light Mode, Game Mode, Panel Family switching, Volume/Brightness, Media/YtMusic controls, Overview, Sidebars, Clipboard, Screenshot, Screen Record, Color Picker, Wallpaper Selector, Lock Screen, and detected companion plugins.
  - **Apps**: Automatically discovers every `.desktop` application installed on your PC plus a 1-click bar of your detected system defaults (default browser, notes/editor, terminal, file manager, music, chat, gaming).
  - **Web & Video**: Open links in your real default browser, stream YouTube/Lofi audio cleanly in the background (`mpv --no-video`), or open a video window — accepts URLs or plain YouTube search queries.
  - **Voice / Timer**: Spoken TTS confirmation messages, desktop notification toasts, custom minute timers, and step delays (`1s`–`5s`).
  - **Shell**: Optional raw command step for power users.
- **Machine-Adaptive Templates**: **Productivity Mode**, **Study Mode**, **Chill Mode**, and **Gaming Mode** automatically include only apps that are actually installed on your PC.

---

## Hybrid Offline + Cloud Speech-to-Text

- **1-Click Local Engine (Zero `sudo`)**: Inside **Settings → Models**, click **Install** to create an isolated Python virtual environment at `~/.local/share/inirvoice/venv` with `pywhispercpp` (`whisper.cpp` C++ bindings) and `edge-tts` — no root privileges or system Python changes.
- **Fast Quantized `Q5` & Full GGML Models**:
  - `Tiny Q5` (`31 MB`) · `Base Q5` (`57 MB` · Recommended) · `Small Q5` (`181 MB`) · `Medium Q5` (`514 MB`)
  - `Tiny` (`75 MB`) · `Base` (`142 MB`) · `Small` (`466 MB`) · `Tiny EN` (`75 MB`)
  - Downloads run in the background over 6 parallel HTTP Range connections without blocking dictation or routines.
- **Cloud Providers (Optional)**: Supports **Groq Whisper**, **Gemini Flash**, and **OpenAI STT**, automatically reusing keys already stored in **iNiR Keyring** unless overridden in Settings.

---

## Supported iNiR Families & Windowed Mode

| Family | Native Surface & Styling |
| :--- | :--- |
| **Material (`ii`)** | Material 3 layers, `RippleButton` ripples, expressive motion, `CardSurfaceView` |
| **iRiS** | `IrisMorphSurface` compositor blur & glass, `IrisPlate` cards, `IrisSquircle` badge, safe frame insets |
| **Waffle** | Crisp compact geometry, unified borders, taskbar-safe bottom pill clearance |
| **NiHiL** | `NGlass` smoked glass, `NFold` transitions, full-pill buttons, bar-edge auto-placement |
| **ANSi** | Broken-line `AnsiVoiceFrame`, draw-pen reveal, `[ button ]` brackets, `[x]/[ ]` switches, CRT scanlines |

Press **`Ctrl+W`** (or click the pop-out icon) at any time to switch between the overlay panel and a standalone floating Wayland window.

---

## Storage, Privacy & Architecture

- **100% Local by Default**: Offline Whisper models run completely on-device. Network calls happen only when you explicitly download a model, install the optional local venv, use `edge-tts`, or select a cloud STT provider (`groq` / `gemini` / `openai`).
- **Transparent Data Locations**:
  - Settings & routines: `~/.config/inir/plugins/inirvoice.json`
  - Offline models, memos & isolated venv: `~/.local/share/inirvoice/`
  - Exported memos: `~/Music/iNiRVoice/`
- **File Layout**:
  - `Panel.qml` — 5-family router, overlay/window hosts, IPC handler, `VoiceHudPill` & `BarIndicatorPill`
  - `state/` — `VoiceState.qml` (state & process orchestration), `VoiceStyle.qml` (5-family design tokens)
  - `components/` — `VoiceBody`, `VoiceSidebarRail`, `VoicePlate`, `VoiceButton`, `VoiceSwitch`, `VoiceSettingRow`, `VoiceSquircle`, `VoiceIconButton`, `VoiceWaveform`, `MemoWaveScrubber`, `RoutineEditor`, `VoiceHudPill`, `BarIndicatorPill`, `AnsiVoiceFrame`
  - `views/` — `DictateView`, `MemosView`, `CommandsView`, `SpeakView`, `SettingsView`, plus 5 family hosts (`MaterialView`, `IrisView`, `WaffleView`, `NihilView`, `AnsiView`)
  - `scripts/voice_backend.py` — Pure Python 3 stdlib backend (audio capture, VAD, hybrid STT, parallel downloader, memos, app discovery, routine runner, TTS)
  - `translations/` — `en_US.json` & `es_419.json`

---

## Troubleshooting

- **Bluetooth headphones connected, waveform stays flat**: Keep **Microphone** set to **Auto (Bluetooth-safe)** in **Settings → Audio & STT** — iNiRVoice automatically routes recording to your active hardware/USB mic while keeping Bluetooth A2DP stereo output untouched.
- **Dictation copies instead of typing**: Install `wtype` (recommended on Niri/Wayland) and verify **Output → Type directly** in Dictate.
- **Model download feels slow**: Choose a quantized **Q5** model (`Base Q5` is only `57 MB` with nearly identical accuracy) — downloads run in parallel in the background so you can keep using the studio while it finishes.
- **Routine web link or background audio**: Ensure `mpv` and `yt-dlp` are installed for **BG Audio** and **Video** actions; Browser mode uses your system default browser directly via `xdg-mime`.

---

## License

MIT — see [hub.json](hub.json) and [plugin.json](plugin.json).
