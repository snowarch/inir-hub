pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Audio capture, STT transcription, Wayland text injection, Voice Commands, and TTS worker.
QtObject {
    id: eng

    required property var s

    property string lastAudioPath: ""
    property real lastDuration: 0
    property var lastWaveform: []
    property string injectPayload: ""
    property string cmdPayload: ""
    property string draftActionsPayload: ""
    property string speakPayload: ""

    property Process recordProc: Process {
        running: false
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (!line) return
                try {
                    const msg = JSON.parse(line)
                    if (msg.type === "level") {
                        eng.s.liveRms = Number(msg.rms || 0)
                        eng.s.livePeak = Number(msg.peak || 0)
                        eng.s.recordSec = Number(msg.sec || 0)
                        if (eng.s.liveRms >= 0.045 || eng.s.livePeak >= 0.09) eng.s.voiceHeard = true
                        if (Array.isArray(msg.bars)) eng.s.liveBars = msg.bars
                    } else if (msg.type === "done") {
                        eng.lastAudioPath = String(msg.path || "")
                        eng.lastDuration = Number(msg.duration || 0)
                        eng.lastWaveform = Array.isArray(msg.waveform) ? msg.waveform : []
                        eng.onRecordingFinished()
                    } else if (msg.type === "cancelled") {
                        eng.s.phase = "idle"
                        eng.s.liveRms = 0
                        eng.s.hudVisible = false
                    } else if (msg.type === "error") {
                        eng.s.phase = "idle"
                        eng.s.liveRms = 0
                        eng.s.notify(String(msg.error || "Recording error"), true)
                    }
                } catch (e) {}
            }
        }
        onExited: if (eng.s.phase === "recording") { eng.s.phase = "idle"; eng.s.liveRms = 0 }
    }

    function startCapture(intent: string, showHud: bool): void {
        if (eng.s.recording) { eng.stopCapture(); return }
        if (eng.s.busy) return
        eng.s.captureIntent = intent || "dictate"
        eng.s.phase = "recording"
        eng.s.recordSec = 0
        eng.s.liveRms = 0
        eng.s.livePeak = 0
        eng.s.voiceHeard = false
        eng.s.statusBanner = ""
        eng.s.statusIsError = false
        if (showHud && eng.s.autoHud) eng.s.hudVisible = true
        const vadSec = (eng.s.autoStopSilence && eng.s.captureIntent !== "memo") ? "1.6" : "0"
        eng.recordProc.command = [
            "python3", "-u", "-B", eng.s.backendScript, "record",
            "--max-sec", eng.s.captureIntent === "memo" ? "600" : "120",
            "--source", eng.s.micSource || "auto",
            "--auto-stop-silence", vadSec
        ]
        eng.recordProc.running = true
    }

    function stopCapture(): void {
        if (eng.recordProc.running) eng.recordProc.write("stop\n")
    }

    function cancelCapture(): void {
        if (eng.recordProc.running) eng.recordProc.write("cancel\n")
        eng.s.phase = "idle"
        eng.s.liveRms = 0
        eng.s.hudVisible = false
    }

    function onRecordingFinished(): void {
        eng.s.liveRms = 0
        if (!eng.lastAudioPath) { eng.s.phase = "idle"; eng.s.hudVisible = false; return }
        if (eng.s.captureIntent === "memo") {
            eng.s.phase = "idle"
            eng.s.saveRecordedMemo(eng.lastAudioPath, eng.lastDuration, eng.lastWaveform)
            return
        }
        eng.runTranscribe(eng.lastAudioPath, "")
    }

    property Process transcribeProc: Process {
        running: false
        environment: ({
            INIRVOICE_GROQ_KEY: eng.s.effGroqKey,
            INIRVOICE_GEMINI_KEY: eng.s.effGeminiKey,
            INIRVOICE_OPENAI_KEY: eng.s.effOpenaiKey
        })
        stdout: StdioCollector {
            onStreamFinished: {
                const targetMemo = eng.s.transcribingMemoId
                eng.s.transcribingMemoId = ""
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (!res.ok) {
                        eng.s.phase = "idle"
                        eng.s.notify(String(res.error || "Transcription failed"), true)
                        return
                    }
                    const txt = String(res.text || "").trim()
                    if (!txt) {
                        eng.s.phase = "idle"
                        eng.s.notify("No speech detected", true)
                        return
                    }
                    if (targetMemo.length > 0) {
                        eng.s.phase = "idle"
                        eng.s.updateMemoTranscript(targetMemo, txt)
                        eng.s.notify(eng.s.tr("memos.transcribed"), false)
                        return
                    }
                    eng.s.lastTranscript = txt
                    if (eng.s.captureIntent === "phrase") {
                        eng.s.phase = "idle"
                        const cleanPhrase = txt.replace(/[.!?¡¿,]+$/g, "").trim().toLowerCase()
                        if (cleanPhrase) eng.s.phraseDictated(cleanPhrase)
                    } else if (eng.s.captureIntent === "command") {
                        eng.s.phase = "executing"
                        eng.runVoiceCommand(txt)
                    } else {
                        eng.s.phase = "idle"
                        eng.s.recentDictations = [{ text: txt, time: Qt.formatTime(new Date(), "HH:mm") }]
                            .concat(eng.s.recentDictations.slice(0, 19))
                        eng.s.saveSettings()
                        eng.injectText(txt, eng.s.outputMode)
                    }
                } catch (e) {
                    eng.s.phase = "idle"
                    eng.s.notify("Failed to parse STT response", true)
                }
            }
        }
    }

    function runTranscribe(audioPath: string, memoId: string): void {
        eng.s.phase = "transcribing"
        eng.s.transcribingMemoId = memoId
        const cmd = [
            "python3", "-B", eng.s.backendScript, "transcribe",
            "--audio", audioPath,
            "--provider", eng.s.sttProvider,
            "--language", eng.s.sttLanguage
        ]
        if (eng.s.effectiveLocalModel) cmd.push("--model", eng.s.effectiveLocalModel)
        eng.transcribeProc.command = cmd
        eng.transcribeProc.running = true
    }

    property Process injectProc: Process {
        running: false
        environment: ({ INIRVOICE_TEXT: eng.injectPayload })
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.typed) eng.s.notify(eng.s.tr("dictate.typed") + ` (${res.method})`, false)
                    else if (res.copied) eng.s.notify(eng.s.tr("dictate.copied"), false)
                } catch (e) {}
            }
        }
    }

    function injectText(text: string, mode: string): void {
        if (!text || !text.trim()) return
        if (mode === "type" || mode === "both") eng.s.hudVisible = false
        eng.injectPayload = text
        eng.injectProc.command = ["python3", "-B", eng.s.backendScript, "inject", "--mode", mode || "type"]
        eng.injectProc.running = false
        eng.injectProc.running = true
    }

    property Process cmdProc: Process {
        running: false
        environment: ({
            INIRVOICE_TEXT: eng.cmdPayload,
            INIRVOICE_DRAFT_ACTIONS: eng.draftActionsPayload
        })
        stdout: StdioCollector {
            onStreamFinished: {
                eng.s.phase = "idle"
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.matched) {
                        eng.s.lastCommandLabel = String(res.label || "")
                        eng.s.lastCommandSpoken = String(res.spoken || "")
                        eng.s.notify(`✓ ${res.label}`, false)
                    } else {
                        eng.s.notify(eng.s.tr("commands.noMatch", { text: String(res.spoken || "") }), true)
                    }
                } catch (e) {}
            }
        }
    }

    property Process stopBgProc: Process {
        running: false
        command: ["python3", "-B", eng.s.backendScript, "stop-bg-media"]
        onExited: {
            eng.s.bgMediaActive = false
            eng.s.notify(eng.s.tr("routines.bgStopped"), false)
        }
    }

    function stopBgMedia(): void {
        eng.stopBgProc.running = false
        eng.stopBgProc.running = true
    }

    function runVoiceCommand(phrase: string): void {
        if (!phrase || !phrase.trim()) return
        eng.cmdPayload = phrase
        eng.draftActionsPayload = ""
        eng.cmdProc.command = ["python3", "-B", eng.s.backendScript, "command"]
        eng.cmdProc.running = false
        eng.cmdProc.running = true
    }

    function runRoutineById(routineId: string): void {
        if (!routineId) return
        const found = (eng.s.customCommands || []).find((it, i) => String(it?.id || `rtn-legacy-${i}`) === routineId)
        if (found) {
            const norm = VoiceCatalog.normalizeRoutine(found, 0)
            if (norm.actions.some(a => a.type === "media_audio" || a.type === "media_video")) eng.s.bgMediaActive = true
        }
        eng.cmdPayload = ""
        eng.draftActionsPayload = ""
        eng.cmdProc.command = ["python3", "-B", eng.s.backendScript, "command", "--routine-id", routineId]
        eng.cmdProc.running = false
        eng.cmdProc.running = true
    }

    function testRoutineDraft(actions: var): void {
        if (!Array.isArray(actions) || actions.length === 0) return
        if (actions.some(a => a.type === "media_audio" || a.type === "media_video")) eng.s.bgMediaActive = true
        eng.cmdPayload = ""
        eng.draftActionsPayload = JSON.stringify(actions)
        eng.cmdProc.command = ["python3", "-B", eng.s.backendScript, "command", "--test-draft"]
        eng.cmdProc.running = false
        eng.cmdProc.running = true
    }

    property Process speakProc: Process {
        running: false
        environment: ({ INIRVOICE_TEXT: eng.speakPayload })
        stdout: SplitParser {
            onRead: line => {
                if (!line) return
                try {
                    const msg = JSON.parse(line)
                    if (msg.type === "speaking") {
                        eng.s.phase = "speaking"
                        if (msg.text && !eng.s.speakDraft.trim()) eng.s.speakDraft = String(msg.text)
                    } else if (msg.type === "done") {
                        eng.s.phase = "idle"
                    } else if (msg.type === "error") {
                        eng.s.phase = "idle"
                        eng.s.notify(String(msg.error || "TTS error"), true)
                    }
                } catch (e) {}
            }
        }
        onExited: if (eng.s.phase === "speaking") eng.s.phase = "idle"
    }

    function speakText(text: string): void {
        if (!text || !text.trim()) { eng.s.notify(eng.s.tr("speak.emptyWarn"), true); return }
        eng.stopSpeaking()
        eng.s.phase = "speaking"
        eng.speakPayload = text
        eng.speakProc.command = [
            "python3", "-u", "-B", eng.s.backendScript, "speak",
            "--source", "stdin", "--engine", eng.s.ttsEngine,
            "--speed", String(eng.s.ttsSpeed), "--voice", eng.s.ttsVoice,
            "--language", eng.s.commandLangCode
        ]
        eng.speakProc.running = true
    }

    function speakFromSource(source: string): void {
        eng.stopSpeaking()
        eng.s.phase = "speaking"
        if (!eng.s.open && eng.s.autoHud) eng.s.hudVisible = true
        eng.speakProc.command = [
            "python3", "-u", "-B", eng.s.backendScript, "speak",
            "--source", source, "--engine", eng.s.ttsEngine,
            "--speed", String(eng.s.ttsSpeed), "--voice", eng.s.ttsVoice,
            "--language", eng.s.commandLangCode
        ]
        eng.speakProc.running = true
    }

    function stopSpeaking(): void {
        if (eng.speakProc.running) eng.speakProc.running = false
        if (eng.s.phase === "speaking") eng.s.phase = "idle"
    }

    function stopAll(): void {
        if (eng.recordProc.running) eng.recordProc.write("cancel\n")
        if (eng.transcribeProc.running) eng.transcribeProc.running = false
        eng.stopSpeaking()
        if (eng.s.bgMediaActive) eng.stopBgMedia()
    }
}
