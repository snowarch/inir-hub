# IA Copilote

Multi-backend desktop AI assistant and copilot widget (LM Studio, Ollama, OpenWebUI, and OpenAI-compatible servers) for the iNiR / Quickshell desktop shell.

## Widget Identifier

- **Widget folder ID**: `ia-copilote`

In the iNiR widget architecture, a custom widget's identifier matches the name of its installation directory (`ia-copilote`).

## Requirements

- **iNiR / Quickshell** (Qt Quick / Wayland desktop shell)
- **Python 3** (standard library only; no external Python packages required for `scripts/ai/iris-ai-runner.py`)
- **`curl`** (used by `CopilotService.qml` for backend health checks, model listing, and model load/unload calls)
- At least one reachable LLM backend: **LM Studio** (0.4.0+ for context loading), **Ollama**, **OpenWebUI**, or any **OpenAI-compatible** API endpoint

## Styles

Pick one with the **Style** row of the widget's edit sheet (page Look). Every style shows the whole conversation and uses the active family's colours, accent and fonts.

- **Bubbles**: a messenger. Your questions on the right, answers on the left, the command mode and quick prompts as chips above a pill to write in.
- **Console**: a terminal in the monospace font. The session reads as a log, reasoning as `#` comments.
- **Orb**: the synaptic network as a turning sphere that spins faster while tokens flow, with the latest answer under it.
- **Spotlight**: a floating search bar. The answer and the quick prompts show as results.
- **Journal**: an editorial page. The question is the headline, the answer the article, earlier questions sit under *Previously*.
- **Instrument**: gauges for speed, context (estimated) and time to first token, then the answer.

## Designs

The design comes from the iNiR family you use, and the widget follows it:

- **Material** (and other families without a face): the plain widget, in iNiR's global style.
- **Nihil**: the Nihil family face, dark glass and quiet chips.
- **iRiS**: tonal and rounded. The accent leads, with pills, spark badges, a round send key and ring gauges.
- **Prism**: editorial. Small caps labels, thin rules, bold headings and a light beam on the answer.

In the iRiS family the face is iRiS or Prism; in the Nihil family it is Nihil, iRiS or Prism, from the family's **Design** row. The six styles change inside each design, not only their frame.

## Size

The widget keeps a free width and height in every design, including family faces (which iNiR otherwise holds to S, M and L):

- **Size grips** in iNiR's edit mode, snapped against neighbouring widgets and screen edges (hold Alt to move freely).
- **Width** and **Height** rows in the widget's edit sheet. They apply on release, like every row of that sheet.
- **Size** section of the widget's settings page: the widget follows the sliders live.

All three store the size in the same place (the screen's layout for the active family), so they always agree.

## Command Execution Modes

The Python runner exposes two tools to the model (`web_search` and `execute_bash`). Shell command execution is governed by three modes:

- **`restricted`** *(default)*: only strictly whitelisted read-only commands are executed. Any privilege escalation (`sudo`, `doas`, `pkexec`, `su`, `sudoedit`, `machinectl`, `systemd-run`, `runuser`, `chroot`) is immediately refused without prompting for confirmation.
- **`full`**: every command requires explicit user confirmation before execution, except commands previously saved via "Always allow" (which is never available for privileged commands).
- **`turbo`**: a pass for everything: nothing is turned down and nothing is asked. Every command (privilege escalation, pipes and redirections, files outside the read list) runs at once in a `bash` shell. The one exception is a command the agent suggests after a web search, since a web page can slip one to the model: that one is shown in the widget first. A leading `sudo` goes through `pkexec`, so the password is asked in the desktop's polkit window. Use turbo only with a model you trust: it can change or delete anything your account can. Commands cannot be interactive and stop after 5 minutes.
- "Always allow" is never offered or permitted for privilege-escalation commands.
- Privilege-escalation commands are refused in `restricted` and always need your confirmation in `full`. In `turbo` they start without a confirmation in the widget.

## Settings

The in-widget settings panel provides:

- **Enable model reasoning (`<think>`)** (`reasoningActive`): instructs reasoning-capable models to enable or disable step-by-step reasoning in requests (`enableReasoning` / `reasoning_effort`).
- **Show reasoning text** (`showReasoningText`): controls whether captured reasoning (`reasoning_content` or `<think>` blocks) is displayed above the answer bubble. Available even before the first response.
- **Show neural animation** (`showNeuralViz`): enables or disables the live synaptic network canvas; when turned off, the animation timer stops so it uses no CPU.
- **Backend Management**: add, edit, test, enable/disable, and switch between local or remote LLM backends.
- **Quick Prompts**: manage reusable prompt presets shown as chips above the input bar.
- **Appearance**: text size (85 % to 125 %).
  - The widget follows the active iNiR family (Material, Nihil, iRiS, Waffle…): colours, fonts and material come from the family and from the widget's own settings in iNiR's edit mode (palette, background, material, outline). Text and accents stay readable on the background chosen there.
- **Size**: width and height, applied live (see [Size](#size)).
- **Commands**: command execution mode (`restricted` / `full` / `turbo`, see above) and quick prompts.
- **Conversation**: export the session to Markdown, choose the export folder, clear the conversation history.

The style is chosen in the widget's edit sheet (see [Styles](#styles)).

## Exporting Conversations

**Export conversation to Markdown** (in the settings page, or the save button in Bubbles) writes the session to a new file named `inir_ai_YYYYMMDD_HHMMSS.md`, readable by you only (`0600`). The active backend's API key is replaced with `[REDACTED_API_KEY]`.

Files go to `~/Documents/INIR-AI` unless you pick another folder with **Export folder**: in the settings page or in the widget's edit sheet, both open iNiR's folder chooser, so nobody types a path. A notification says where the file went, and the settings page shows the last export.

## Slash Commands

Typed in the prompt field, they act at once and are never sent to the model (they work while an answer is being written):

- `/clear` (or `/new`, `/reset`): start a new conversation, from zero.
- `/stop`: stop the answer being written.
- `/export`: export the conversation to Markdown.
- `/help`: list these commands.

## Keyboard Input

The prompt works on its own, whatever other widgets are enabled. iNiR's desktop layer only takes the keyboard for edit mode, **Notes** or **To-do**, so the prompt field has its own small input surface (`KeyboardBridge.qml`). It sits in the desktop's layer, under every window, exactly over the field. A click on the field gives it the keyboard; a click elsewhere gives the keyboard back.

`widget.json` also declares `"keyboardFocus": true` for a proposed iNiR change ([snowarch/iNiR#347](https://github.com/snowarch/iNiR/pull/347)) that lets the desktop layer take the keyboard for such widgets. Releases without it ignore the flag.

## Persisted Configuration Files

The widget's options live in iNiR's own `config.json`, under `background.widgets.custom.ia-copilote`: `style`, `freeWidth` and `freeHeight` (also kept per screen and family in iNiR's layouts) and `exportFolder`.

Other user state is stored under `~/.config/inir/`:

- `~/.config/inir/iris-ai-backends.json` *(overridable via `INIR_BACKENDS_FILE`)* — configured backends list
- `~/.config/inir/iris-ai-active-backend.txt` — active backend ID *(legacy migration source: `~/.config/inir/iris-ai-backend.txt`)*
- `~/.config/inir/iris-ai-allowed-actions.json` — commands saved via "Always allow"
- `~/.config/inir/iris-ai-command-mode.json` — active command mode *(legacy migration source: `~/.config/inir/iris-ai-free-shell-mode.json`)*
- `~/.config/inir/iris-ai-quickprompts.json` — custom quick prompts
- `~/.config/inir/iris-ai-reasoning.txt` — model reasoning toggle (`1` / `0`)
- `~/.config/inir/iris-ai-show-reasoning-text.txt` — show reasoning text toggle (`1` / `0`)
- `~/.config/inir/iris-ai-show-neural-viz.txt` — show neural animation toggle (`1` / `0`)
- `~/.config/inir/iris-ai-node-count.txt` — synaptic canvas node count
- `~/.config/inir/iris-ai-model.txt` — last selected model ID
- `~/.config/inir/iris-ai-context.txt` — selected context length (LM Studio and Ollama only)
- `~/.config/inir/iris-ai-history.json` — conversation history
- `~/.config/inir/iris-ai-theme.json` *(overridable via `INIR_THEME_FILE`)* — text size, optional `fontFamily`

## Translations

UI strings use iNiR's `Translation.tr()` service with English source keys. Widget-specific catalogues live in `translations/`:

- `translations/fr_FR.json` — French
- `translations/es_419.json` — Spanish *(machine-assisted, not yet reviewed by a native speaker)*

Runner status and security messages (`scripts/ai/iris-ai-runner.py`) support `en`, `fr`, and `es` (falling back to English for other locales).

## File Structure

- `widget.json`: widget manifest (metadata, `options`, family faces, default dimensions).
- `hub.json`: iNiR store catalogue metadata (version, permissions, authors, licence).
- `AiAgentWidget.qml`: main widget: loads the style, holds size, pages and the design it wears.
- `styles/`: the six styles (`BubblesStyle.qml`, `ConsoleStyle.qml`, `OrbStyle.qml`, `SpotlightStyle.qml`, `JournalStyle.qml`, `InstrumentStyle.qml`).
- `faces/`: the family faces (`NihilFace.qml`, `IrisFace.qml`, `PrismFace.qml`).
- Shared pieces: `PromptField.qml`, `SendKey.qml`, `IconButton.qml`, `AnswerText.qml`, `MarkdownBlock.qml` (Markdown renderer), `WaitingLabel.qml`, `CommandNotices.qml` and `ConfirmCard.qml` (command confirmation), `Badge.qml`, `Beam.qml`, `Caps.qml`.
- `NeuralField.qml`: the synaptic network animation.
- `KeyboardBridge.qml`: the prompt field's own input surface (see [Keyboard Input](#keyboard-input)).
- `SettingsPanel.qml`, `ModelSelector.qml`, `BackendEditor.qml`, `QuickPromptEditor.qml`: the settings, model, backend and quick prompt pages.
- `CopilotService.qml`: autonomous non-singleton service orchestrating backends, history, export and SSE streaming.
- `scripts/ai/iris-ai-runner.py`: Python runner handling HTTP/SSE communication, web search, and command execution guardrails.
- `translations/`: JSON translation catalogues loaded automatically by iNiR.

## License

GPL-3.0
