pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io

// Memos library operations, seekable audio playback, offline Whisper downloads, and hotkey installer.
QtObject {
    id: lib

    required property var s
    property string memoTextPayload: ""
    property bool autoTranscribeAfterSave: false
    readonly property bool runtimeBusy: runtimeSetupProc.running

    property Process memoListProc: Process {
        running: false
        command: ["python3", "-B", lib.s.backendScript, "memos", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.ok && Array.isArray(res.memos)) lib.s.memos = res.memos
                    if (res.ok && res.stats) lib.s.memosStats = res.stats
                } catch (e) {}
            }
        }
    }

    property Process memoOpProc: Process {
        running: false
        environment: ({ INIRVOICE_TEXT: lib.memoTextPayload })
        stdout: StdioCollector {
            onStreamFinished: {
                const wantAuto = lib.autoTranscribeAfterSave
                lib.autoTranscribeAfterSave = false
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.ok && Array.isArray(res.memos)) lib.s.memos = res.memos
                    if (res.ok && res.stats) lib.s.memosStats = res.stats
                    if (res.exported) lib.s.notify(lib.s.tr("memos.exported"), false)
                    if (wantAuto && res.ok && res.memo && lib.s.sttReady) {
                        lib.s.transcribeMemo(String(res.memo.id), String(res.memo.path))
                    }
                } catch (e) {}
            }
        }
    }

    function refreshMemos(): void { if (!lib.memoListProc.running) lib.memoListProc.running = true }

    function saveRecordedMemo(audioPath: string, dur: real, wf: var): void {
        lib.autoTranscribeAfterSave = lib.s.memoAutoTranscribe && lib.s.sttReady
        lib.memoOpProc.command = [
            "python3", "-B", lib.s.backendScript, "memos", "save",
            "--audio", audioPath, "--duration", String(dur),
            "--waveform", JSON.stringify(wf || [])
        ]
        lib.memoOpProc.running = false
        lib.memoOpProc.running = true
        lib.s.notify(lib.s.tr("memos.saved"), false)
    }

    function togglePinMemo(memoId: string): void {
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "toggle-pin", "--id", memoId]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function cycleMemoTag(memoId: string, currentTag: string): void {
        const tags = ["note", "idea", "meeting", "todo"]
        const next = tags[(tags.indexOf(currentTag || "note") + 1) % tags.length]
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "set-tag", "--id", memoId, "--tag", next]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function openMemoExportFolder(): void {
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "open-exports"]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function updateMemoTranscript(memoId: string, txt: string): void {
        lib.memoTextPayload = txt
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "update-transcript", "--id", memoId]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function renameMemo(memoId: string, newTitle: string): void {
        const t = (newTitle || "").trim()
        if (!memoId || !t) return
        lib.memoTextPayload = t
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "rename", "--id", memoId]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function exportMemo(memoId: string): void {
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "export", "--id", memoId, "--format", lib.s.memoExportFormat]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    function deleteMemo(memoId: string): void {
        if (lib.s.playingMemoId === memoId) lib.stopPlayback()
        lib.memoOpProc.command = ["python3", "-B", lib.s.backendScript, "memos", "delete", "--id", memoId]
        lib.memoOpProc.running = false; lib.memoOpProc.running = true
    }

    property Timer playTickTimer: Timer {
        interval: 80
        repeat: true
        running: lib.playProc.running && lib.s.playingMemoId.length > 0
        onTriggered: {
            lib.s.playPosSec = Math.min(lib.s.playDurationSec, lib.s.playPosSec + (0.08 * lib.s.memoPlaySpeed))
        }
    }

    property Process playProc: Process {
        running: false
        onExited: { lib.s.playingMemoId = ""; lib.s.playingMemoPath = ""; lib.s.playPosSec = 0 }
    }

    function playMemoAt(memoId: string, audioPath: string, durationSec: real, startSec: real): void {
        if (lib.playProc.running) lib.playProc.running = false
        const players = lib.s.probeInfo.players || []
        const p = players.length > 0 ? players[0] : "pw-play"
        const seek = Math.max(0, Math.min(durationSec || 0, startSec || 0))
        const spd = Math.max(0.5, Math.min(2.0, lib.s.memoPlaySpeed || 1.0))
        if (p === "ffplay" || players.includes("ffplay")) {
            const cmd = ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet"]
            if (seek > 0.05) cmd.push("-ss", seek.toFixed(2))
            if (Math.abs(spd - 1.0) > 0.02) cmd.push("-af", `atempo=${spd.toFixed(2)}`)
            cmd.push(audioPath)
            lib.playProc.command = cmd
        } else {
            lib.playProc.command = [p, audioPath]
        }
        lib.s.playingMemoId = memoId
        lib.s.playingMemoPath = audioPath
        lib.s.playDurationSec = Math.max(0.1, durationSec || 0.1)
        lib.s.playPosSec = seek
        lib.playProc.running = true
    }

    function togglePlayMemo(memoId: string, audioPath: string, durationSec: real): void {
        if (lib.s.playingMemoId === memoId && lib.playProc.running) { lib.stopPlayback(); return }
        lib.playMemoAt(memoId, audioPath, durationSec, 0)
    }

    function stopPlayback(): void {
        if (lib.playProc.running) lib.playProc.running = false
        lib.s.playingMemoId = ""
        lib.s.playingMemoPath = ""
        lib.s.playPosSec = 0
    }

    property Process hotkeysProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = String(this.text || "").trim()
                if (msg) lib.s.notify(msg, false)
            }
        }
    }

    function installNiriHotkeys(): void {
        lib.hotkeysProc.command = ["bash", lib.s.choicesScript, "install"]
        lib.hotkeysProc.running = false; lib.hotkeysProc.running = true
    }

    property Process runtimeSetupProc: Process {
        running: false
        stdout: SplitParser {
            onRead: line => {
                if (!line) return
                try {
                    const msg = JSON.parse(line)
                    if (msg.type === "status") lib.s.statusBanner = String(msg.message || "")
                    else if (msg.type === "done") { lib.s.refreshAll(); lib.s.notify("Whisper + TTS runtime installed", false) }
                    else if (msg.type === "error") lib.s.notify(String(msg.error || "Runtime setup failed"), true)
                } catch (e) {}
            }
        }
    }

    function installLocalRuntime(): void {
        if (lib.s.isDownloading) return
        lib.s.statusBanner = "Installing Whisper + TTS..."
        lib.runtimeSetupProc.command = ["python3", "-u", "-B", lib.s.backendScript, "setup-runtime"]
        lib.runtimeSetupProc.running = false; lib.runtimeSetupProc.running = true
    }

    property Process downloadProc: Process {
        running: false
        stdout: SplitParser {
            onRead: line => {
                if (!line) return
                try {
                    const msg = JSON.parse(line)
                    if (msg.type === "progress") {
                        lib.s.downloadPct = Number(msg.pct || 0)
                        lib.s.downloadMb = Number(msg.mb || 0)
                        lib.s.downloadTotalMb = Number(msg.totalMb || 0)
                        lib.s.downloadSpeedKbs = Number(msg.speedKbs || 0)
                        lib.s.downloadStage = String(msg.stage || "downloading")
                    } else if (msg.type === "done") {
                        const doneId = String(msg.id || lib.s.downloadingModelId)
                        lib.resetDownloadState()
                        if (doneId) { lib.s.localModel = doneId; lib.s.saveSettings() }
                        lib.s.refreshAll()
                        lib.s.notify(`Whisper ${doneId} ready`, false)
                    } else if (msg.type === "cancelled") {
                        lib.resetDownloadState()
                    } else if (msg.type === "error") {
                        lib.resetDownloadState()
                        lib.s.notify(String(msg.error || "Download failed"), true)
                    }
                } catch (e) {}
            }
        }
        onExited: if (lib.s.downloadingModelId.length > 0) lib.resetDownloadState()
    }

    function resetDownloadState(): void {
        lib.s.downloadingModelId = ""
        lib.s.downloadPct = 0
        lib.s.downloadMb = 0
        lib.s.downloadTotalMb = 0
        lib.s.downloadSpeedKbs = 0
        lib.s.downloadStage = ""
    }

    property Process deleteModelProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.ok) {
                        if (lib.s.localModel === String(res.id || "")) { lib.s.localModel = ""; lib.s.saveSettings() }
                        lib.s.refreshAll()
                        lib.s.notify(lib.s.tr("settings.modelDeleted"), false)
                    }
                } catch (e) {}
            }
        }
    }

    function downloadModel(modelId: string): void {
        if (lib.s.isDownloading) return
        lib.s.downloadingModelId = modelId
        lib.s.downloadPct = 0; lib.s.downloadMb = 0; lib.s.downloadTotalMb = 0; lib.s.downloadSpeedKbs = 0
        lib.s.downloadStage = "connecting"
        lib.downloadProc.command = ["python3", "-u", "-B", lib.s.backendScript, "download-model", "--name", modelId]
        lib.downloadProc.running = false; lib.downloadProc.running = true
    }

    function cancelDownload(): void {
        if (lib.downloadProc.running) lib.downloadProc.running = false
        lib.resetDownloadState()
        lib.s.notify(lib.s.tr("settings.downloadCancelled"), false)
    }

    function deleteModel(modelId: string): void {
        if (!modelId || lib.s.isDownloading) return
        lib.deleteModelProc.command = ["python3", "-B", lib.s.backendScript, "delete-model", "--name", modelId]
        lib.deleteModelProc.running = false; lib.deleteModelProc.running = true
    }
}
