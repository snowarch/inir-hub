# Changelog

## [1.1.0] - 2026-12-06

- **Six styles**, chosen with the new **Style** row of iNiR's edit sheet (page Look), each in the active family's colours, accent, type and material:
  - **Bubbles**: a messenger, questions on the right in the accent colour, answers on the left; the command mode and the quick prompts as chips; a pill to write in.
  - **Console**: a terminal in the monospace family, the session as a log, reasoning as `#` comments.
  - **Orb**: the network as a turning sphere; the answer said large under it.
  - **Spotlight**: a floating search bar on the wallpaper, the answer and the quick prompts as results.
  - **Journal**: an editorial page, the question as the headline, the answer as the article.
  - **Instrument**: gauges for speed, context (estimated) and first token, then the answer.
- **Styles wear the design**: in the iRiS and Prism designs, the inside of every style changes too, not just the frame. iRiS: the accent leads (title, model, keys), round badges beside the answers and the quick prompts, soft tonal fills, the design's type. Prism: no bubbles or cards on the smoked slab, questions as bold headings on the left, the live answer under a line of light, spaced capitals for the labels, round quiet keys; Instrument shows large figures over curves. Nihil, Material and the other families keep the styles as they were.
- **Free size in family designs**: in the Nihil, iRiS and Prism designs the widget keeps its free width and height: the size grips of the edit mode and the Width and Height rows work there too (iNiR holds family faces to S/M/L otherwise). The Width and Height rows now write where the grips do (the screen's own layout, per family), so a size set by hand no longer hides what the rows set.
- **Export folder**: exported conversations go to a folder you pick with the system's folder chooser (Settings > Conversation, or the Export folder row of the edit sheet); a notification says where the file went.
- **Size in the settings page**: a Size section with Width and Height sliders that resize the widget live while they move (snapped against the neighbours, Alt to move freely), and keep the size on release where the grips keep it. iNiR's own sheet applies its rows only on release.
- **Shared pieces**: the settings, models, backends and quick prompts pages open over the whole widget in every style; the command confirmation (`CommandNotices`) and the prompt field (`PromptField`, with its own keyboard) are the same everywhere.
- Every style shows the whole conversation, not just the last answer.
- While the agent has not written yet, every style shows **"Connecting to the agent…"** (or **"Thinking…"**) with a light sweeping across the words, instead of "…".
- The settings page reads like iNiR's own settings (plain rows, native switches); the models, backends and quick prompts pages sit on the widget's plate in the theme colours instead of a light card.

- **Typing works on its own**: the prompt field has its own input surface (`KeyboardBridge.qml`) in the desktop's layer, so it gets the keyboard on a click even when Notes and To-do are off and iNiR does not support `keyboardFocus`.

- **Lighter animation**: the synaptic network moved to `NeuralField.qml`. It draws 30 frames per second instead of 50 to 60, finds the synapses through a spatial grid every third frame and caches each node's neighbours. Pulses follow the smoothed tokens per second instead of each text event. CPU measured in isolation at 40 tokens per second: 17 % to 12 % of a core with 36 nodes, 30 % to 20 % with 128.
- **Orb shape** for the network: the nodes on a turning sphere, which spins faster as the tokens flow.

### Changes
- **Family look**: the widget's colours and fonts now come from the active iNiR family's widget look (ink, accents, warning and error roles, title and body fonts), so it matches the other desktop widgets in iRiS, Material and Waffle. Its colours are changed with iNiR's own widget palette in edit mode.
- **Removed colour presets**: Follow iNiR, Slate, Mocha, Nord and Light are gone, along with their tint. `iris-ai-theme.json` keeps only `fontScale` and `fontFamily`; older preset keys are ignored.

- **Turbo lets everything through**: in turbo mode the runner no longer turns any command down. What it used to refuse (commands outside the system folders such as `inir`, pipes and redirections, `~` and `$`, files outside the read list, commands after a web search) now runs at once in a `bash` shell, without asking; only a command suggested after a web search is still shown in the widget first. A leading `sudo` goes through `pkexec` and the desktop's password window. The agent is told what its mode allows, so in turbo it runs the command instead of telling you to.
- **Notifications**: "Answer ready" when the agent has finished, "Administrator rights needed" or "Command awaiting confirmation" when a command waits for you. A Notifications switch in the edit sheet turns them off.
- **Slash commands**: `/clear` (or `/new`) starts the conversation from zero, `/stop` stops the answer, `/export` exports it, `/help` lists them. They work in every style, even while the agent writes, and never reach the model.
- **New conversation and export animations**: a new conversation (`/clear`, the clear buttons, Settings) lifts the old one away and the network is born again as the empty page comes up; an export sends the conversation out to the side and brings it back. Without motion (game mode, reduced motion) both act at once.
- **Old refusals no longer stick**: in full and turbo, each question tells the model that earlier "refused" or "run it manually" answers are outdated, so it calls the command again instead of copying them.
- **iNiR knowledge**: the agent is told what iNiR is (families, Settings, the `inir` command, where Niri's settings live), so it answers "change this on my system" the iNiR way.

### Fixed
- **Empty exports**: "Export conversation to Markdown" wrote an empty file, because the conversation was sent to a process whose input was closed. Exports now hold the whole conversation.

## [1.0.1] - 2026-12-05

### Changes
- **Stream-based reasoning capture**: reasoning (`reasoning_content` and `<think>`/`<thought>` blocks) is now captured from the stream independently of model-name heuristics, with `_reasoningSeenInStream` updating reasoning support dynamically per model.
- **Display toggles**: added persistent **Show reasoning text** (`showReasoningText`) and **Show neural animation** (`showNeuralViz`) settings in *Model & Reasoning*; removed the redundant `showThinking` alias.
- **Neural animation gating**: `neuralLayer` visibility and `neuralTimer.running` now depend on `showNeuralViz`, stopping the animation timer when disabled.
- **Dedicated status channel**: moved runner status messages (`web_search`, `execute_bash`, runner errors) out of `reasoning_content` into a dedicated `status_text` SSE field displayed as a subtle status line in the answer bubble.
- **Markdown link colour**: set `linkColor: root.accentColor` in `MarkdownBlock.qml` so links follow the widget's iNiR accent colour instead of Qt's default blue.
- **Translations**: added `translations/fr_FR.json` and `translations/es_419.json` UI catalogues for iNiR, translated the remaining 5 French `Translation.tr()` source keys and `Custom` label to English, and added Spanish (`es`) messages to `SECURITY_MESSAGES` in `scripts/ai/iris-ai-runner.py`.
- **Code & log cleanup**: translated QML `//` comments and remaining `console.error` / `console.warn` messages to English.
- **Translation coverage tests**: added `TestTranslationCoverage` to `scripts/dev/test_turbo_guard.py` (4 new tests) checking QML catalogues, placeholders, and runner locales.
- **Widget-owned theme**: new *Appearance & Theme* settings with presets **Follow iNiR** (default), **Slate**, **Mocha**, **Nord** and **Light**, and a text size selector (85 %–125 %). Presets only change colours (accent, reasoning, status, plus a 25 % tint of the preset's background). The material (glass, blur, background strength, outline) always comes from iNiR's widget settings, and text and accent colours are kept readable on it. Stored in `~/.config/inir/iris-ai-theme.json` (overridable via `INIR_THEME_FILE`). An optional `fontFamily` key in that file is honoured only if the font is installed; otherwise the widget falls back to the iNiR body font.
- **Context selector**: removed the estimated memory usage badge and gauge (e.g. "32K tokens (~8.4 GB)"), which was a rough guess and often misleading.
- **Keyboard focus flag**: `widget.json` declares `"keyboardFocus": true`. This flag is read only by an iNiR build that includes the matching proposal; current iNiR releases ignore it (see *Known limitations*).
- **Security tests**: restricted mode is now tested against every privilege-escalation binary (`doas`, `pkexec`, `su`, …), not only `sudo` (23 tests total).

### Known limitations
- On current iNiR releases, the desktop layer only receives keyboard input while widget edit mode is on, or while the **Notes** or **To-do** widget is enabled. Without one of them, you cannot type in the prompt field.

## [1.0.0] - 2026-11-30

### Changes
- **Autonomous widget**: `CopilotService.qml` instantiated locally by the widget (non-singleton) with relative resolution of the Python runner (`iris-ai-runner.py`) and scripts via `Qt.resolvedUrl()`, removing all dependencies on global installation paths.
- **Command modes and Turbo guardrails**:
  - Three command modes: `restricted` (strict whitelisted read-only inspection), `full` (mandatory interactive confirmation for each command), and `turbo`.
  - Adaptive guardrails in `turbo` mode: only whitelisted read-only commands without privilege escalation execute without confirmation.
  - Strict privilege-escalation detection (`sudo`, `doas`, `pkexec`, `su`, `sudoedit`, `machinectl`, `systemd-run`, `runuser`, `chroot`) systematically preventing confirmation bypass, including for pre-approved commands.
- **Interactive confirmation dialog**: modal card with countdown timer (45 s), command display, and explicit reason indicator (privilege escalation or non-whitelisted command).
- **Pixel resizing & magnetic snapping**: direct pixel resizing decoupled from scale factor (`freeFit` and `freeScale` locked to `1.0`), glowing stop lines, and magnetic snapping aligned with neighbouring widgets and screen margins (14 px threshold, `Alt` override).
- **Context length selector**: visible only for LM Studio and Ollama; hidden for other backends.
- The iRiS visual face is not included in this release.
- Removed the LM Studio launch script (`scripts/ai/launch-lm-studio.sh`), whose functionality had already been dropped in 0.1.0.

### Known limitations
- Context length selector and model-loading requests were verified via static analysis of QML contracts; not tested at runtime on OpenWebUI / OpenAI-compatible backends.

## [0.1.0] - 2026-11-12

### Changes
- **English translation**: full internationalisation of the UI and user-facing messages into English via `Translation.tr()`.
- **Explicit `127.0.0.1` addresses**: replaced `localhost` with explicit IPv4 `127.0.0.1` for all default local backends (ports 1234, 11434, 8000).
- **Removed LM Studio auto-launch**: completely removed automatic startup of applications or servers (`lms server start`), leaving explicit control to the user.
- **Read-only runner**: strict restriction of the Python environment to whitelisted read-only system inspection, dynamic `INIR_READ_DIRS` reading, and secure configuration passing via `stdin`.

### Known limitations
- The orchestration service and execution runner were initially loaded from the shell's central services.
- The component was not yet an autonomous standalone widget able to bundle its own service without depending on the global directory tree.

## [0.2.0] - 2026-11-12

### Changes
- **Autonomous service (`CopilotService.qml`)**: renamed and converted the service into a non-singleton component instantiated directly by the widget.
- **Local script resolution**: relative resolution of the runner (`iris-ai-runner.py`) and scripts via `Qt.resolvedUrl()` from the widget folder, removing all dependencies on global installation paths.
