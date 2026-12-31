pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.services.deferred
import qs.modules.common

// Central reactive state for iNiRVoice (delegates catalogs to VoiceCatalog and processes to VoiceEngine & VoiceLibraryWorker).
Singleton {
    id: root

    // UI & Window State
    property bool open: false
    property bool windowed: false
    property bool pinned: false
    property bool hudVisible: false
    property string activeTab: "dictate" // dictate | memos | commands | speak | settings
    property string panelPosition: "auto"
    property bool autoHud: true
    property bool autoStopSilence: false
    property bool memoAutoTranscribe: true
    property string memoExportFormat: "ogg"
    property real memoPlaySpeed: 1.0
    property bool barIndicatorEnabled: false
    property string barIndicatorPosition: "top-right"
    readonly property int panelTargetWidth: Math.round(820 * VoiceStyle.density)

    // Live Audio / Execution State
    property string phase: "idle" // idle | recording | transcribing | speaking | executing
    property string captureIntent: "dictate" // dictate | memo | command | phrase
    property real recordSec: 0
    property real liveRms: 0
    property real livePeak: 0
    property bool voiceHeard: false
    readonly property bool voiceActive: root.recording && (root.liveRms >= 0.045 || root.livePeak >= 0.09)
    readonly property bool sttReady: root.probeInfo.localSttReady || root.effGroqKey.length > 0 || root.effGeminiKey.length > 0 || root.effOpenaiKey.length > 0
    property var liveBars: [0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06,0.06]
    property string statusBanner: ""
    property bool statusIsError: false

    // Persisted Settings
    property string sttProvider: "auto"
    property string localModel: ""
    property string sttLanguage: "auto"
    property string micSource: "auto"
    property string outputMode: "type"
    property string ttsEngine: "auto"
    property real ttsSpeed: 1.0
    property string ttsVoice: ""
    property string customGroqKey: ""
    property string customGeminiKey: ""
    property string customOpenaiKey: ""
    property var customCommands: []

    // Data & Results
    property var probeInfo: ({
        recorders: [], players: [], typers: [], hasClipboard: false, hasFfmpeg: false, hasMpv: false,
        whisperBin: "", fasterWhisper: false, localSttReady: false, localModels: [], modelCatalog: [],
        ttsEngines: [], piperVoices: [], micSources: []
    })
    property string lastTranscript: ""
    property var recentDictations: []
    property var memos: []
    property var memosStats: ({ count: 0, totalDuration: 0, totalMb: 0, pinnedCount: 0, transcribedCount: 0 })
    property string memoSearch: ""
    property string memoFilter: "all"
    property string playingMemoId: ""
    property string playingMemoPath: ""
    property real playPosSec: 0
    property real playDurationSec: 0
    property string transcribingMemoId: ""
    property string lastCommandLabel: ""
    property string lastCommandSpoken: ""
    property string downloadingModelId: ""
    property int downloadPct: 0
    property real downloadMb: 0
    property real downloadTotalMb: 0
    property int downloadSpeedKbs: 0
    property string downloadStage: ""
    property string speakDraft: ""
    property bool bgMediaActive: false
    property var installedApps: []
    property var detectedDefaults: ({})
    property var installedPlugins: []
    property bool appsLoaded: false

    signal phraseDictated(string text)

    readonly property bool busy: root.phase !== "idle"
    readonly property bool isDownloading: root.downloadingModelId.length > 0 || libWorker.runtimeBusy
    readonly property bool recording: root.phase === "recording"
    readonly property string backendScript: Plugins.path("inirvoice", "scripts/voice_backend.py")
    readonly property string choicesScript: Plugins.path("inirvoice", "choices.sh")
    readonly property string configPath: `${Directories.configPath}/inir/plugins/inirvoice.json`

    readonly property string effectiveLocalModel: {
        const list = root.probeInfo.localModels || []
        if (root.localModel && list.some(m => m.name === root.localModel)) return root.localModel
        return list.length > 0 ? String(list[0].name || "") : ""
    }

    readonly property var filteredMemos: {
        const list = root.memos || []
        const q = root.memoSearch.trim().toLowerCase()
        const flt = root.memoFilter
        return list.filter(m => {
            if (flt === "pinned" && !m.pinned) return false
            if (flt === "transcribed" && !(m.transcript && m.transcript.trim().length > 0)) return false
            if (q.length > 0 && `${m.title || ""} ${m.transcript || ""} ${m.tag || ""} ${m.createdAt || ""}`.toLowerCase().indexOf(q) < 0) return false
            return true
        })
    }

    // Effective API keys (custom override -> iNiR Keyring fallback)
    readonly property string effGroqKey: root.customGroqKey.trim().length > 0 ? root.customGroqKey.trim() : String(KeyringStorage.keyringData?.apiKeys?.groq ?? "").trim()
    readonly property string effGeminiKey: root.customGeminiKey.trim().length > 0 ? root.customGeminiKey.trim() : String(KeyringStorage.keyringData?.apiKeys?.gemini ?? "").trim()
    readonly property string effOpenaiKey: root.customOpenaiKey.trim().length > 0 ? root.customOpenaiKey.trim() : String(KeyringStorage.keyringData?.apiKeys?.openai ?? "").trim()

    readonly property string resolvedSttLabel: {
        const p = root.sttProvider
        if (p === "local") return root.probeInfo.localSttReady ? "Whisper Local" : "Local (not ready)"
        if (p === "groq") return root.effGroqKey ? "Groq Whisper" : "Groq (no key)"
        if (p === "gemini") return root.effGeminiKey ? "Gemini Flash" : "Gemini (no key)"
        if (p === "openai") return root.effOpenaiKey ? "OpenAI STT" : "OpenAI (no key)"
        if (root.probeInfo.localSttReady) return "Auto · Local"
        if (root.effGroqKey) return "Auto · Groq"
        if (root.effGeminiKey) return "Auto · Gemini"
        if (root.effOpenaiKey) return "Auto · OpenAI"
        return "Not configured"
    }

    // Locale & Translations
    property var _dictEn: ({})
    property var _dictEs: ({})
    readonly property string systemLangCode: {
        const ui = String(Translation.languageCode ?? "").trim()
        const os = String(Qt.locale().name ?? "").trim()
        const raw = (ui.length > 0 && ui.toLowerCase() !== "auto") ? ui : (os.length > 0 ? os : "en_US")
        return raw.split("_")[0].split("-")[0].toLowerCase()
    }
    readonly property string commandLangCode: (root.sttLanguage && root.sttLanguage !== "auto") ? root.sttLanguage.toLowerCase() : root.systemLangCode
    readonly property bool useSpanish: root.systemLangCode === "es"

    readonly property var builtinCommandChips: VoiceCatalog.builtinChipsFor(root.commandLangCode)
    readonly property var detectedDefaultChips: VoiceCatalog.detectedChipsFrom(root.detectedDefaults)
    readonly property var webPresets: VoiceCatalog.webPresets
    readonly property var availableShellActions: {
        const plugs = root.installedPlugins || []
        return VoiceCatalog.shellActionCatalog.filter(a => !a.plugin || plugs.indexOf(a.plugin) >= 0)
    }

    function actionIcon(act: var): string { return VoiceCatalog.actionIcon(act) }
    function actionSummary(act: var): string { return VoiceCatalog.actionSummary(act, root.useSpanish) }
    function normalizeRoutine(item: var, idx: int): var { return VoiceCatalog.normalizeRoutine(item, idx) }
    function buildTemplateRoutine(templateKey: string): var { return VoiceCatalog.buildTemplateRoutine(templateKey, root.useSpanish, root.detectedDefaults) }

    function tr(key: string, vars: var): string {
        let s = (root.useSpanish ? root._dictEs[key] : root._dictEn[key]) ?? root._dictEn[key] ?? key
        if (vars) { for (const k in vars) s = s.replace(`{${k}}`, String(vars[k])) }
        return s
    }

    FileView {
        id: enFile
        path: Plugins.path("inirvoice", "translations/en_US.json")
        watchChanges: false
        onLoaded: { try { root._dictEn = JSON.parse(enFile.text() || "{}") } catch (e) {} }
    }
    FileView {
        id: esFile
        path: Plugins.path("inirvoice", "translations/es_419.json")
        watchChanges: false
        onLoaded: { try { root._dictEs = JSON.parse(esFile.text() || "{}") } catch (e) {} }
    }

    // Config & System Probe Processes
    Process {
        id: cfgLoadProc
        running: true
        command: ["sh", "-c", `[ -f "${root.configPath}" ] && cat "${root.configPath}" || true`]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = String(this.text || "").trim()
                if (!raw) return
                try {
                    const c = JSON.parse(raw)
                    if (c.sttProvider) root.sttProvider = String(c.sttProvider)
                    if (c.localModel !== undefined) root.localModel = String(c.localModel)
                    if (c.sttLanguage) root.sttLanguage = String(c.sttLanguage)
                    if (c.micSource) root.micSource = String(c.micSource)
                    if (c.outputMode) root.outputMode = String(c.outputMode)
                    if (c.ttsEngine) root.ttsEngine = String(c.ttsEngine)
                    if (c.ttsSpeed !== undefined) root.ttsSpeed = Number(c.ttsSpeed) || 1.0
                    if (c.ttsVoice !== undefined) root.ttsVoice = String(c.ttsVoice)
                    if (c.panelPosition) root.panelPosition = String(c.panelPosition)
                    if (c.autoHud !== undefined) root.autoHud = Boolean(c.autoHud)
                    if (c.autoStopSilence !== undefined) root.autoStopSilence = Boolean(c.autoStopSilence)
                    if (c.memoAutoTranscribe !== undefined) root.memoAutoTranscribe = Boolean(c.memoAutoTranscribe)
                    if (c.memoExportFormat) root.memoExportFormat = String(c.memoExportFormat)
                    if (c.memoPlaySpeed !== undefined) root.memoPlaySpeed = Number(c.memoPlaySpeed) || 1.0
                    if (c.barIndicatorEnabled !== undefined) root.barIndicatorEnabled = Boolean(c.barIndicatorEnabled)
                    if (c.barIndicatorPosition) root.barIndicatorPosition = String(c.barIndicatorPosition)
                    if (c.customGroqKey !== undefined) root.customGroqKey = String(c.customGroqKey)
                    if (c.customGeminiKey !== undefined) root.customGeminiKey = String(c.customGeminiKey)
                    if (c.customOpenaiKey !== undefined) root.customOpenaiKey = String(c.customOpenaiKey)
                    if (Array.isArray(c.customCommands)) root.customCommands = c.customCommands
                    if (Array.isArray(c.recentDictations)) root.recentDictations = c.recentDictations.slice(0, 20)
                } catch (e) {}
            }
        }
    }

    property string _cfgPayload: ""
    function saveSettings(): void {
        root._cfgPayload = JSON.stringify({
            sttProvider: root.sttProvider, localModel: root.localModel, sttLanguage: root.sttLanguage,
            micSource: root.micSource, outputMode: root.outputMode, ttsEngine: root.ttsEngine,
            ttsSpeed: root.ttsSpeed, ttsVoice: root.ttsVoice, panelPosition: root.panelPosition,
            autoHud: root.autoHud, autoStopSilence: root.autoStopSilence,
            memoAutoTranscribe: root.memoAutoTranscribe, memoExportFormat: root.memoExportFormat,
            memoPlaySpeed: root.memoPlaySpeed, barIndicatorEnabled: root.barIndicatorEnabled,
            barIndicatorPosition: root.barIndicatorPosition, customGroqKey: root.customGroqKey,
            customGeminiKey: root.customGeminiKey, customOpenaiKey: root.customOpenaiKey,
            customCommands: root.customCommands, recentDictations: (root.recentDictations || []).slice(0, 20)
        }, null, 2)
        cfgSaveProc.command = ["python3", "-c",
            "import os,pathlib,sys; p=pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True,exist_ok=True); p.write_text(os.environ.get('INIRVOICE_CFG',''),encoding='utf-8')",
            root.configPath]
        cfgSaveProc.running = false
        cfgSaveProc.running = true
    }

    Process { id: cfgSaveProc; running: false; environment: ({ INIRVOICE_CFG: root._cfgPayload }) }

    Process {
        id: probeProc
        running: false
        command: ["python3", "-B", root.backendScript, "probe"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const d = JSON.parse(String(this.text || "{}")); if (d && d.ok) root.probeInfo = d } catch (e) {}
            }
        }
    }

    Process {
        id: appsProc
        running: true
        command: ["python3", "-B", root.backendScript, "apps"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(this.text || "{}"))
                    if (res.ok && Array.isArray(res.apps)) {
                        root.installedApps = res.apps
                        root.detectedDefaults = res.detectedDefaults || ({})
                        root.installedPlugins = Array.isArray(res.installedPlugins) ? res.installedPlugins : []
                        root.appsLoaded = true
                    }
                } catch (e) {}
            }
        }
    }

    Timer {
        id: bannerClearTimer
        interval: 4200; repeat: false
        onTriggered: { root.statusBanner = ""; root.statusIsError = false; if (!root.busy) root.hudVisible = false }
    }

    function notify(msg: string, isErr: bool): void { root.statusBanner = msg; root.statusIsError = Boolean(isErr); bannerClearTimer.restart() }
    function fmtDuration(sec: real): string { const s = Math.max(0, Math.floor(sec)); const m = Math.floor(s / 60); const r = s % 60; return `${m}:${r < 10 ? "0" : ""}${r}` }
    function refreshApps(): void { if (!appsProc.running) appsProc.running = true }
    function refreshAll(): void { if (!KeyringStorage.loaded) KeyringStorage.fetchKeyringData(); if (!probeProc.running) probeProc.running = true; libWorker.refreshMemos() }
    Component.onCompleted: Qt.callLater(root.refreshAll)

    // Delegated Workers
    VoiceEngine { id: engine; s: root }
    VoiceLibraryWorker { id: libWorker; s: root }

    // Public Facade (100% stable API for all views & Panel IPC)
    function startCapture(intent: string, showHud: bool): void { engine.startCapture(intent, showHud) }
    function stopCapture(): void { engine.stopCapture() }
    function cancelCapture(): void { engine.cancelCapture() }
    function injectText(text: string, mode: string): void { engine.injectText(text, mode) }
    function runVoiceCommand(phrase: string): void { engine.runVoiceCommand(phrase) }
    function runRoutineById(routineId: string): void { engine.runRoutineById(routineId) }
    function testRoutineDraft(actions: var): void { engine.testRoutineDraft(actions) }
    function stopBgMedia(): void { engine.stopBgMedia() }
    function speakText(text: string): void { engine.speakText(text) }
    function speakFromSource(source: string): void { engine.speakFromSource(source) }
    function stopSpeaking(): void { engine.stopSpeaking() }

    function refreshMemos(): void { libWorker.refreshMemos() }
    function saveRecordedMemo(audioPath: string, dur: real, wf: var): void { libWorker.saveRecordedMemo(audioPath, dur, wf) }
    function transcribeMemo(memoId: string, audioPath: string): void { if (!root.busy) engine.runTranscribe(audioPath, memoId) }
    function updateMemoTranscript(memoId: string, txt: string): void { libWorker.updateMemoTranscript(memoId, txt) }
    function togglePinMemo(memoId: string): void { libWorker.togglePinMemo(memoId) }
    function cycleMemoTag(memoId: string, currentTag: string): void { libWorker.cycleMemoTag(memoId, currentTag) }
    function openMemoExportFolder(): void { libWorker.openMemoExportFolder() }
    function renameMemo(memoId: string, newTitle: string): void { libWorker.renameMemo(memoId, newTitle) }
    function exportMemo(memoId: string): void { libWorker.exportMemo(memoId) }
    function deleteMemo(memoId: string): void { libWorker.deleteMemo(memoId) }
    function playMemoAt(memoId: string, audioPath: string, durationSec: real, startSec: real): void { libWorker.playMemoAt(memoId, audioPath, durationSec, startSec) }
    function togglePlayMemo(memoId: string, audioPath: string, durationSec: real): void { libWorker.togglePlayMemo(memoId, audioPath, durationSec) }
    function stopPlayback(): void { libWorker.stopPlayback() }
    function installNiriHotkeys(): void { libWorker.installNiriHotkeys() }
    function installLocalRuntime(): void { libWorker.installLocalRuntime() }
    function downloadModel(modelId: string): void { libWorker.downloadModel(modelId) }
    function cancelDownload(): void { libWorker.cancelDownload() }
    function deleteModel(modelId: string): void { libWorker.deleteModel(modelId) }

    function clearDictations(): void { root.recentDictations = []; root.saveSettings() }
    function selectLocalModel(modelId: string): void { if (!modelId) return; root.localModel = modelId; root.saveSettings(); root.notify(`Whisper → ${modelId}`, false) }

    function saveRoutine(routineObj: var): void {
        if (!routineObj) return
        const phrase = String(routineObj.phrase || "").trim()
        const actions = Array.isArray(routineObj.actions) ? routineObj.actions : []
        if (!phrase || actions.length === 0) return
        const id = String(routineObj.id || "").trim() || `rtn-${Date.now()}-${Math.floor(Math.random() * 9999)}`
        const clean = { id: id, name: String(routineObj.name || phrase).trim(), phrase: phrase, aliases: String(routineObj.aliases || "").trim(), icon: String(routineObj.icon || "bolt"), enabled: routineObj.enabled !== false, actions: actions }
        const list = (root.customCommands || []).slice()
        const idx = list.findIndex((it, i) => String(it?.id || `rtn-legacy-${i}`) === id)
        if (idx >= 0) list[idx] = clean
        else list.unshift(clean)
        root.customCommands = list
        root.saveSettings()
        root.notify(root.tr("commands.routineSaved"), false)
    }

    function toggleRoutineEnabled(idx: int): void {
        const list = (root.customCommands || []).slice()
        if (idx < 0 || idx >= list.length) return
        const cur = VoiceCatalog.normalizeRoutine(list[idx], idx)
        cur.enabled = !cur.enabled
        list[idx] = cur
        root.customCommands = list
        root.saveSettings()
    }

    function addCustomCommand(phrase: string, shellCmd: string): void {
        const p = phrase.trim(); const c = shellCmd.trim()
        if (!p || !c) return
        root.saveRoutine({ id: "", name: p, phrase: p, aliases: "", icon: "terminal", enabled: true, actions: [{ type: "shell", command: c }] })
    }

    function removeCustomCommand(idx: int): void {
        root.customCommands = root.customCommands.filter((_, i) => i !== idx)
        root.saveSettings()
    }

    function stopAll(): void {
        engine.stopAll()
        libWorker.stopPlayback()
        root.phase = "idle"
        root.liveRms = 0
        root.hudVisible = false
    }
}
