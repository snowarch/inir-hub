pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import "HistoryMath.js" as H

AbstractBackgroundWidget {
    id: root
    configEntryName: "custom.hydration-tracker"
    defaultConfig: ({
        placementStrategy: "free", widgetScale: 100, widgetOpacity: 100, colorMode: "auto",
        dim: 0, x: 80, y: 240, showBackground: true, backgroundOpacity: 0.18,
        borderWidth: 1, borderOpacity: 0.16, cornerRadius: -1, useBlur: false,
        style: "shape", paletteStyle: "theme", goalMl: 2000, startHour: 8,
        endHour: 22, customMl: 100
    })
    implicitWidth: root.px(330)
    implicitHeight: root.px(286)
    resizableAxes: ({ uniform: "widgetScale" })
    resizeMinWidth: 230
    resizeMinHeight: 200
    needsColText: true
    visibleWhenLocked: false
    draggable: GlobalStates.widgetEditMode && !GlobalStates.screenLocked && !root.locked
    readonly property bool instrument: root.widgetSharedDesign === "instrument" || root.widgetSharedDesign === "readout"
        || String(root._readConfigKey("style") ?? "shape") === "instrument"
    widgetSurfaceEnabled: !root.instrument
    function px(value: real): int { return Math.round(value * root.scaleFactor) }
    readonly property int goalMl: Math.max(250, Math.min(5000, Number(root._readConfigKey("goalMl") ?? 2000)))
    readonly property int startHour: Math.max(0, Math.min(12, Number(root._readConfigKey("startHour") ?? 8)))
    readonly property int endHour: Math.max(root.startHour + 1, Math.min(24, Number(root._readConfigKey("endHour") ?? 22)))
    readonly property int customMl: Math.max(1, Math.min(1000, Number(root._readConfigKey("customMl") ?? 100)))
    readonly property bool interactable: !GlobalStates.widgetEditMode && !GlobalStates.screenLocked
    property bool settingsOpen: false
    property bool historyOpen: false
    readonly property bool desktopActive: root.visible && root.motionActive
    readonly property bool historyActive: root.historyOpen && (historyLoader.item?.historyVisible ?? true)
    readonly property bool activeJournal: root.desktopActive || root.historyActive
    // Keep an initial read even when the desktop is covered, then sleep until needed.
    readonly property bool journalDemand: !root.loaded || root.activeJournal
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        enabled: root.activeJournal
    }
    readonly property date now: clock.date
    readonly property string dayKey: Qt.formatDate(root.now, "yyyy-MM-dd")
    readonly property real minute: root.now.getHours() * 60 + root.now.getMinutes()
    readonly property real expectedFraction: Math.max(0, Math.min(1, (root.minute - root.startHour * 60) / ((root.endHour - root.startHour) * 60)))
    readonly property int expectedMl: Math.round(root.goalMl * root.expectedFraction / 50) * 50
    property var days: ({})
    property string acceptedText: ""
    property string acceptedDaysText: "{}"
    property bool loaded: false
    property bool loadingError: false
    property bool journalPresent: false
    property bool savingError: false
    readonly property var entries: Array.isArray(root.days[root.dayKey]) ? root.days[root.dayKey] : []
    readonly property int totalMl: root.entries.reduce((sum, e) => sum + Math.max(0, Number(e.ml) || 0), 0)
    readonly property real progress: Math.max(0, Math.min(1, root.totalMl / root.goalMl))
    readonly property bool complete: root.totalMl >= root.goalMl
    readonly property bool upcoming: root.minute < root.startHour * 60
    readonly property bool finished: root.minute >= root.endHour * 60
    readonly property bool behind: !root.complete && !root.upcoming && root.totalMl + Math.min(150, root.goalMl * 0.08) < root.expectedMl
    readonly property color ink: root.widgetInk
    readonly property color muted: root.widgetInkMuted
    // Theme is the default. "water" is an explicit user-selected manual palette;
    // widgetRoleColor adapts its semantic seeds to the sampled backdrop.
    readonly property bool waterPalette: String(root._readConfigKey("paletteStyle") ?? "theme") === "water"
    readonly property color waterInk: root.waterPalette ? root.widgetRoleColor("#65cce7", 4.5) : ColorUtils.ensureReadable(root.widgetAccentVisible, root.accentBackdrop, 4.5) // literal: opt-in Water manual palette seed, adapted by widgetRoleColor; default uses native theme
    readonly property color goodInk: root.waterPalette ? root.widgetRoleColor("#65d2a3", 4.5) : ColorUtils.ensureReadable(Appearance.colors.colSuccess, root.accentBackdrop, 4.5) // literal: opt-in Water palette success seed, adapted to the backdrop
    readonly property color lowInk: root.waterPalette ? root.widgetRoleColor("#f5b879", 4.5) : ColorUtils.ensureReadable(Appearance.colors.colWarning, root.accentBackdrop, 4.5) // literal: opt-in Water palette warning seed, adapted to the backdrop
    readonly property color paceInk: root.loadingError || root.savingError || root.notice.length || root.behind ? root.lowInk
        : root.loaded && !root.upcoming ? root.goodInk : root.muted
    readonly property int remainingMl: Math.max(0, root.goalMl - root.totalMl)
    readonly property int percent: Math.round(root.totalMl / root.goalMl * 100)
    readonly property var lastEntry: root.entries.length ? root.entries[root.entries.length - 1] : null
    property var pendingWrites: []
    property bool writeInFlight: false
    property var projectedAmounts: []
    property string notice: ""
    property var lastAction: ({ key: "", ms: 0 })
    property int requestSequence: 0
    property bool historyEditInFlight: false
    property string historyNotice: ""
    readonly property int maxDayMl: 10000
    readonly property int maxDayEntries: 100
    readonly property int projectedTotal: root.projectedAmounts.reduce((sum, amount) => sum + amount, 0)
    property int unsavedCount: 0
    readonly property int pendingCount: root.pendingWrites.length + (root.writeInFlight ? 1 : 0)
    readonly property bool writing: root.pendingCount > 0
    readonly property bool canLog: root.loaded && !root.loadingError && root.interactable && root.pendingCount < 20 && !root.historyEditInFlight
    readonly property bool canUndo: root.canLog && (root.writing ? root.projectedAmounts.length : root.entries.length) > 0
    readonly property string status: {
        if (!root.loaded) return Translation.tr("Loading journal…")
        if (root.savingError) return Translation.tr("Not saved: %1").arg(root.unsavedCount)
        if (root.notice.length) return Translation.tr(root.notice)
        if (root.writing) return Translation.tr("Saving %1…").arg(root.pendingCount)
        if (root.loadingError) return Translation.tr("Could not read the journal")
        if (root.complete) return Translation.tr("Goal reached")
        if (root.upcoming) return Translation.tr("Before tracking")
        if (root.finished) return Translation.tr("Goal pending")
        return root.behind ? Translation.tr("Behind schedule") : Translation.tr("On track")
    }
    readonly property var trend: {
        const base = new Date(root.dayKey + "T12:00:00")
        const result = []
        for (let offset = -6; offset <= 0; offset++) {
            const day = new Date(base)
            day.setDate(day.getDate() + offset)
            const key = Qt.formatDate(day, "yyyy-MM-dd")
            const logs = root.days[key] ?? []
            result.push({
                key: key, label: Translation.tr("S|M|T|W|T|F|S").split("|")[day.getDay()], today: offset === 0,
                ml: Array.isArray(logs) ? logs.reduce((sum, e) => sum + Math.max(0, Number(e.ml) || 0), 0) : 0
            })
        }
        return result
    }
    function mlText(amount: int): string { return H.amount(amount, Qt.locale()) }
    function hourText(hour: int): string { return String(hour).padStart(2, "0") + ":00" }
    function lastTime(value: string): string {
        const date = new Date(value)
        return Number.isNaN(date.getTime()) ? "—" : Qt.formatTime(date, "HH:mm")
    }
    function adjust(key: string, value: int, step: int, minimum: int, maximum: int): void {
        if (root.interactable) root._setOutputValue(key, Math.max(minimum, Math.min(maximum, value + step)))
    }
    function setCustomAmount(value: string): bool {
        if (!root.interactable || !/^[0-9]{1,4}$/.test(value)) return false
        const amount = Number(value)
        if (amount < 1 || amount > 1000) return false
        root._setOutputValue("customMl", amount)
        return true
    }
    function openHistory(): void {
        if (!root.interactable) return
        if (root.historyOpen) historyLoader.item?.bringToCurrentWorkspace()
        else root.historyOpen = true
    }
    Connections {
        target: GlobalStates
        function onWidgetEditModeChanged() { if (GlobalStates.widgetEditMode) root.settingsOpen = false }
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) { root.settingsOpen = false; root.historyOpen = false } }
    }

    // Private item-owned state, deliberately separate from any other widget.
    readonly property string dataPath: Directories.stateUserPath + "/hydration-tracker/journal.json"
    readonly property string scriptPath: FileUtils.trimFileProtocol(String(Qt.resolvedUrl("hydration_store.py")))
    function acceptDocument(text: string): void {
        const normalized = text.trim()
        if (root.loaded && !root.loadingError && normalized === root.acceptedText) return
        try {
            const document = JSON.parse(normalized)
            if (document.version !== 1 || typeof document.days !== "object" || document.days === null || Array.isArray(document.days))
                throw new Error("invalid journal")
            for (const [day, entries] of Object.entries(document.days)) {
                if (!/^\d{4}-\d{2}-\d{2}$/.test(day) || !Array.isArray(entries)
                    || entries.some(entry => !entry || !Number.isInteger(entry.ml) || entry.ml < 1 || entry.ml > 1000 || typeof entry.time !== "string"))
                    throw new Error("invalid journal entry")
            }
            // The helper prints JSON with different whitespace from the atomic file.
            // Avoid replacing the projection on either identical reads or formatting-only edits.
            const nextDaysText = JSON.stringify(document.days)
            if (nextDaysText !== root.acceptedDaysText) {
                root.days = document.days
                root.acceptedDaysText = nextDaysText
            }
            root.acceptedText = normalized
            root.loaded = true
            root.loadingError = false
        } catch (_) {
            root.loaded = true
            root.loadingError = true
        }
    }
    FileView {
        id: journal
        path: root.journalDemand ? root.dataPath : ""
        // Do not request a filesystem watcher on a missing parent directory at
        // first launch. A successful read or write enables it; fallback read
        // still discovers an externally created journal.
        watchChanges: root.activeJournal && root.journalPresent
        printErrors: false
        onLoaded: {
            root.journalPresent = true
            root.acceptDocument(journal.text())
        }
        onFileChanged: if (root.activeJournal) journal.reload()
        onLoadFailed: error => {
            if (!root.journalDemand) return
            root.journalPresent = false
            root.loaded = true
            root.loadingError = error !== FileViewError.FileNotFound
            if (!root.loadingError) {
                root.acceptedText = ""
                if (root.acceptedDaysText !== "{}") {
                    root.days = ({})
                    root.acceptedDaysText = "{}"
                }
            }
        }
    }
    // A watcher already covers existing files. Retry only while the widget can
    // be seen and the first journal has not appeared (e.g. another output creates it).
    Timer {
        id: retryMissingJournal
        interval: 60000
        running: (root.desktopActive || root.historyActive) && !root.journalPresent
        repeat: true
        onTriggered: if (!writeProc.running) journal.reload()
    }
    Timer { id: noticeTimer; interval: 3500; onTriggered: root.notice = "" }
    onDesktopActiveChanged: {
        if (!root.desktopActive) { noticeTimer.stop(); root.notice = "" }
        else if (root.notice.length) noticeTimer.restart()
    }
    function showNotice(message: string): void {
        root.notice = message
        if (root.desktopActive) noticeTimer.restart()
    }
    function requestId(): string { return Date.now() + "-" + (++root.requestSequence) + "-" + Math.floor(Math.random() * 1e9) }
    function change(action: string, amount: int): void {
        if (!root.canLog || !root.visible || (action === "undo" && !root.canUndo)) return
        if (action !== "undo" && (action !== "add" || !Number.isInteger(amount) || amount < 1 || amount > 1000)) return
        const key = action + ":" + amount
        const now = Date.now()
        const elapsed = now - root.lastAction.ms
        if (root.lastAction.key === key && elapsed >= 0 && elapsed < 300) {
            root.showNotice("Repeated click ignored")
            return
        }
        if (!root.writing) root.projectedAmounts = root.entries.map(e => Number(e.ml))
        if (action === "add" && (root.projectedAmounts.length >= root.maxDayEntries || root.projectedTotal + amount > root.maxDayMl)) {
            root.showNotice("Logging limit: 10 L / 100 intakes")
            return
        }
        root.lastAction = { key: key, ms: now }
        root.projectedAmounts = action === "add" ? root.projectedAmounts.concat([amount]) : root.projectedAmounts.slice(0, -1)
        root.savingError = false
        root.unsavedCount = 0
        root.pendingWrites = root.pendingWrites.concat([{action: action, amount: amount, id: action === "add" ? root.requestId() : ""}])
        root.dispatchNext()
    }
    function removeIntake(day: string, index: int, timestamp: string, ml: int, entryId: string): void {
        if (!root.interactable || root.loadingError || root.writing || !root.loaded) return
        root.historyEditInFlight = true
        root.historyNotice = ""
        root.savingError = false
        root.unsavedCount = 0
        root.pendingWrites = [{action: "remove", amount: ml, day: day, index: index, timestamp: timestamp, entryId: entryId}]
        root.dispatchNext()
    }
    function dispatchNext(): void {
        if (root.writeInFlight || writeProc.running || !root.pendingWrites.length) return
        writeProc.request = root.pendingWrites[0]
        root.writeInFlight = true
        root.pendingWrites = root.pendingWrites.slice(1)
        writeProc.running = true
    }
    // Complete user-requested writes even if the desktop becomes covered. This
    // one-shot timer is not polling; its lifetime prevents dispatch after unload.
    Timer {
        id: dispatchTimer
        interval: 0
        repeat: false
        onTriggered: root.dispatchNext()
    }
    Process {
        id: writeProc
        property var request: ({action: "read"})
        command: ["python3", "-B", root.scriptPath, "--file", root.dataPath, request.action].concat(
            request.action === "add" ? [String(request.amount), "--request-id=" + request.id] :
            request.action === "remove" ? [String(request.amount), "--day=" + request.day, "--index=" + request.index,
                "--timestamp=" + request.timestamp, "--entry-id=" + request.entryId] : [])
        running: false
        stdout: StdioCollector {
            onStreamFinished: if (text.trim().length > 0) root.acceptDocument(text)
        }
        onExited: (exitCode, exitStatus) => {
            root.writeInFlight = false
            if (writeProc.request.action === "remove") root.historyNotice = exitCode === 0 ? "Intake removed" : "Could not remove intake"
            root.historyEditInFlight = false
            if (exitCode !== 0) {
                root.unsavedCount = root.pendingWrites.length + 1
                root.pendingWrites = []
                if (exitCode === 3) root.showNotice("Logging limit: 10 L / 100 intakes")
                else if (exitCode === 4) root.showNotice("Intake changed; select it again")
                else root.savingError = true
            }
            if (root.journalDemand && !root.pendingWrites.length) journal.reload()
            if (root.pendingWrites.length) dispatchTimer.restart()
        }
    }
    WidgetSurface {
        widget: root
        anchors.fill: parent
        shown: !root.instrument && (root.backgroundOpacity > 0 || root.borderWidth > 0 || root.effectiveBlur)
    }
    HydrationCard {
        anchors.fill: parent
        controller: root
    }
    LazyLoader {
        id: historyLoader
        active: root.historyOpen
        HistoryWindow {
            visible: true
            journalDays: root.days
            goalMl: root.goalMl
            sourceOutput: root.outputName
            today: root.now
            waterPalette: root.waterPalette
            historyBusy: root.writing
            historyNotice: root.historyNotice
            onRemoveRequested: (day, index, timestamp, ml, entryId) => root.removeIntake(day, index, timestamp, ml, entryId)
            onDismissed: root.historyOpen = false
        }
    }
}
