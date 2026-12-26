pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import "WorkoutData.js" as W

AbstractBackgroundWidget {
    id: root
    configEntryName: "custom.home-workout-tracker"
    defaultConfig: ({
        placementStrategy: "free", widgetScale: 100, widgetOpacity: 100, colorMode: "auto",
        dim: 0, x: 80, y: 240, showBackground: true, backgroundOpacity: 0.18,
        borderWidth: 1, borderOpacity: 0.16, cornerRadius: -1, useBlur: false,
        paletteStyle: "theme", selectedExercise: "pushups"
    })
    implicitWidth: px(350)
    implicitHeight: px(settingsOpen ? 420 : visibleExercises.length === 0 ? 190 : Math.max(220, 378 - 39 * (5 - Math.min(5, visibleExercises.length))))
    resizableAxes: ({uniform: "widgetScale"})
    resizeMinWidth: 260
    resizeMinHeight: 142
    needsColText: true
    visibleWhenLocked: false
    draggable: GlobalStates.widgetEditMode && !GlobalStates.screenLocked && !root.locked
    function px(value: real): int { return Math.round(value * root.scaleFactor) }
    // Catalogue and personal targets belong to the widget, not a particular output.
    readonly property string widgetId: "home-workout-tracker"
    function sharedValue(key: string, fallback: var): var { return CustomWidgets.getConfigValue(root.widgetId, key, fallback) }
    function setSharedValue(key: string, value: var): void { CustomWidgets.setConfigValue(root.widgetId, key, value) }
    function tr(s: string): string { return Translation.tr(s) }
    property var customRegistry: ({})
    readonly property var catalogue: W.parseCatalogue(root.sharedValue("customExercisesJson", "[]"))
    readonly property var customExercises: W.mergeCatalogue(root.catalogue.items,root.customRegistry)
    readonly property var exercises: W.exercises.concat(root.customExercises)
    function exerciseById(id: string): var { return root.exercises.find(e=>e.id===id) ?? W.exercises[0] }
    readonly property string preferredExercise: root.exerciseById(String(root._readConfigKey("selectedExercise") ?? "pushups")).id
    readonly property var archived: { const out={}; for(const e of root.exercises) out[e.id]=e.custom?e.archived===true:root.sharedValue("archived_"+e.id, false)===true; return out }
    readonly property var activeExercises: root.exercises.filter(e=>!root.archived[e.id])
    readonly property var archivedExercises: root.exercises.filter(e=>root.archived[e.id])
    readonly property var visibility: { const out = {}; for (const e of root.exercises) out[e.id] = !root.archived[e.id] && (e.custom ? e.shown : root.sharedValue("show_" + e.id, true) !== false); return out }
    readonly property var visibleExercises: root.exercises.filter(e => root.visibility[e.id])
    readonly property string selected: root.visibility[root.preferredExercise] ? root.preferredExercise : (root.visibleExercises[0]?.id ?? (!root.archived[root.preferredExercise] ? root.preferredExercise : root.activeExercises[0]?.id ?? root.preferredExercise))
    property string settingsExercise: preferredExercise
    readonly property int customLimit: 30
    function saveCustom(records: var): bool {
        if (!root.interactable || !root.catalogue.ok || !records.every(W.validRecord)) return false
        root.setSharedValue("customExercisesJson",JSON.stringify(records))
        return true
    }
    function editCustom(id: string, key: string, value: var): bool {
        if (!root.customExercises.some(e=>e.id===id)) return false
        return root.saveCustom(root.customExercises.map(e=>{
            const item=W.recordOf(e); if (e.id===id) item[key]=value; return item
        }))
    }
    function createExercise(rawName: string, units: string, goal: int, step: int, shown: bool): string {
        if (!root.interactable || !root.catalogue.ok) return "Catalogue unavailable"
        if (!W.validName(rawName)) return "Invalid name (1–40 characters)"
        const name=W.cleanName(rawName)
        if (root.exercises.some(e=>[e.name,root.name(e.id)].some(n=>W.cleanName(n).toLowerCase()===name.toLowerCase()))) return "This name already exists"
        if (root.customExercises.length>=root.customLimit) return "Maximum 30 custom exercises"
        if (!W.validUnit(units) || !Number.isInteger(goal) || !Number.isInteger(step) || goal<1 || step<1 || goal>W.maxForUnit(units) || step>W.maxForUnit(units)) return "Check the amount"
        let id
        do { id="custom-"+Date.now()+"-"+Math.floor(Math.random()*1e9) } while (root.exercises.some(e=>e.id===id))
        if (!root.saveCustom(root.customExercises.map(W.recordOf).concat([{id:id,name:name,unit:units,goal:goal,step:step,shown:shown,archived:false}]))) return "Catalogue unavailable"
        root.settingsExercise=id
        return ""
    }
    function setShown(id: string, shown: bool): void {
        if (!root.interactable || root.archived[id] || !root.exercises.some(e=>e.id===id)) return
        if (root.exerciseById(id).custom) root.editCustom(id,"shown",shown)
        else root.setSharedValue("show_"+id,shown)
    }
    function setArchived(id: string, value: bool): bool {
        if (!root.interactable || root.writing || !root.exercises.some(e=>e.id===id)) return false
        if (root.exerciseById(id).custom) return root.editCustom(id,"archived",value)
        root.setSharedValue("archived_"+id,value)
        return true
    }
    function countFor(id: string): int {
        let n=0
        for(const day of Object.keys(root.days)) for(const e of root.days[day]) if(e.exercise===id) n++
        return n
    }
    property string deletionState: "idle"
    function deleteCustom(id: string, expectedCount: int): bool {
        if (!root.interactable || root.writing || !root.loaded || root.loadingError || !root.catalogue.ok
            || !root.customExercises.some(e=>e.id===id) || !Number.isInteger(expectedCount) || expectedCount<0
            || root.countFor(id)!==expectedCount) return false
        // Recorded exercises must first be archived; no direct destructive action from the active list.
        if (expectedCount>0 && !root.archived[id]) return false
        root.deletionState="busy"
        root.pendingWrites=[{action:"delete-exercise",exercise:id,expectedCount:expectedCount}]
        root.dispatchNext()
        return true
    }
    function finishDeletion(id: string): void {
        // This was already explicitly confirmed. Remove only its definition after the backend commits.
        if (root.catalogue.ok) root.setSharedValue("customExercisesJson",JSON.stringify(root.customExercises.filter(e=>e.id!==id).map(W.recordOf)))
        root.deletionState="success"
        root.showNotice("Exercise removed")
    }
    function selectSettings(id: string): void { if (root.interactable && !root.archived[id]) root.settingsExercise = root.exerciseById(id).id }
    readonly property var exercise: root.exerciseById(selected)
    readonly property var goals: { const out = {}; for (const e of root.exercises) out[e.id] = e.custom ? e.goal : root.bounded("goal_" + e.id, e.goal, e.id); return out }
    readonly property var steps: { const out = {}; for (const e of root.exercises) out[e.id] = e.custom ? e.step : root.bounded("step_" + e.id, e.step, e.id); return out }
    function maxFor(id: string): int { return W.maxForUnit(root.exerciseById(id).unit) }
    function isTimed(id: string): bool { return root.exerciseById(id).unit==="seconds" }
    function bounded(key: string, fallback: int, id: string): int {
        const value = Number(root.sharedValue(key, fallback))
        return Number.isFinite(value) ? Math.max(1, Math.min(root.maxFor(id), Math.round(value))) : fallback
    }
    function setValue(key: string, value: string): bool {
        if (!interactable || !/^[0-9]{1,4}$/.test(value)) return false
        const n = Number(value)
        const id = key.replace(/^(goal_|step_)/, "")
        if (!root.exercises.some(e => e.id === id) || n < 1 || n > maxFor(id)) return false
        if (root.exerciseById(id).custom) return root.editCustom(id,key.startsWith("goal_")?"goal":"step",n)
        root.setSharedValue(key, n)
        return true
    }
    function select(id: string): void { if (interactable && root.visibility[id]) root._setOutputValue("selectedExercise", root.exerciseById(id).id) }
    function name(id: string): string { const item = root.exerciseById(id); return item.custom ? item.name : Translation.tr(item.name) }
    function unit(id: string): string { return root.isTimed(id) ? "s" : Translation.tr("reps") }
    readonly property bool vividPalette: String(root._readConfigKey("paletteStyle") ?? "theme")==="vivid"
    function accent(id: string): color {
        // Manual Vivid palette opts into the exercise-specific semantic seeds; default follows the native theme.
        if (root.vividPalette) return root.widgetRoleColor(root.exerciseById(id).accent,4.5)
        const themeRoles=[root.widgetAccentVisible,Appearance.colors.colTertiary,Appearance.colors.colWarning,Appearance.colors.colPrimary,Appearance.colors.colSuccess]
        const index=Math.max(0,root.exercises.findIndex(e=>e.id===id))
        return ColorUtils.ensureReadable(themeRoles[index%themeRoles.length],root.accentBackdrop,4.5)
    }
    readonly property color ink: root.widgetInk
    readonly property color muted: root.widgetInkMuted
    readonly property color good: root.vividPalette ? root.widgetRoleColor("#65d2a3",4.5) : ColorUtils.ensureReadable(Appearance.colors.colSuccess,root.accentBackdrop,4.5) // literal: optional Vivid palette success seed, adapted by widgetRoleColor
    readonly property color warning: root.vividPalette ? root.widgetRoleColor("#f5b879",4.5) : ColorUtils.ensureReadable(Appearance.colors.colWarning,root.accentBackdrop,4.5) // literal: optional Vivid palette warning seed, adapted by widgetRoleColor
    readonly property bool interactable: !GlobalStates.widgetEditMode && !GlobalStates.screenLocked
    property bool settingsOpen: false
    onSettingsOpenChanged: if (settingsOpen) settingsExercise = root.activeExercises.some(e=>e.id===selected) ? selected : (root.activeExercises[0]?.id ?? selected)
    property bool historyOpen: false
    Shortcut {
        sequence: "Escape"
        enabled: root.settingsOpen && root.interactable
        onActivated: root.settingsOpen = false
    }
    readonly property bool activeJournal: root.visible || root.historyOpen
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.activeJournal }
    readonly property date now: clock.date
    readonly property string dayKey: Qt.formatDate(root.now, "yyyy-MM-dd")
    property var days: ({})
    property bool loaded: false
    property bool loadingError: false
    property bool journalPresent: false
    // FileView cannot watch a path which has never existed. Notify the other
    // output instances once when the first successful add creates the file.
    readonly property string journalCreated: String(root.sharedValue("journalCreated", ""))
    onJournalCreatedChanged: if (root.activeJournal && root.loaded && !root.journalPresent && !root.writing) journal.reload()
    property bool savingError: false
    property string notice: ""
    readonly property var entries: Array.isArray(root.days[root.dayKey]) ? root.days[root.dayKey] : []
    readonly property var totals: { const out = {}; for (const e of root.exercises) out[e.id] = W.total(root.days, root.dayKey, e.id); return out }
    readonly property var selectedEntries: root.entries.filter(e => e.exercise === root.selected)
    readonly property int completed: root.visibleExercises.filter(e => root.totals[e.id] >= root.goals[e.id]).length
    readonly property string status: !loaded ? tr("Loading…") : loadingError ? tr("Journal unavailable") : savingError ? tr("Could not save") : notice.length ? Translation.tr(notice) : writing ? tr("Saving…") : ""
    property var pendingWrites: []
    property bool writeInFlight: false
    property var lastAction: ({key:"",ms:0})
    property int requestSequence: 0
    readonly property int pendingCount: root.pendingWrites.length + (root.writeInFlight ? 1 : 0)
    readonly property bool writing: pendingCount > 0
    readonly property bool canLog: loaded && !loadingError && interactable && root.visibleExercises.length > 0 && root.deletionState!=="busy" && pendingCount < 20
    readonly property bool canUndo: canLog && !writing && selectedEntries.length > 0
    Connections {
        target: GlobalStates
        function onWidgetEditModeChanged() { if (GlobalStates.widgetEditMode) root.settingsOpen = false }
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) { root.settingsOpen = false; root.historyOpen = false } }
    }
    readonly property string dataPath: Directories.stateUserPath + "/home-workout-tracker/journal.json"
    readonly property string scriptPath: FileUtils.trimFileProtocol(String(Qt.resolvedUrl("workout_store.py")))
    function acceptDocument(text: string): void {
        try {
            const d = JSON.parse(text)
            if (d.version !== 1 || !d.days || typeof d.days !== "object" || Array.isArray(d.days)) throw new Error("invalid")
            const registry={}
            if (d.customExercises !== undefined) {
                if (!d.customExercises || typeof d.customExercises!=="object" || Array.isArray(d.customExercises)) throw Error()
                for (const id of Object.keys(d.customExercises)) {
                    const m=d.customExercises[id]
                    if (!W.validCustomId(id) || !m || !W.validName(m.name) || !W.validUnit(m.unit)) throw Error()
                    registry[id]={name:W.cleanName(m.name),unit:m.unit}
                }
            }
            for (const [day, entries] of Object.entries(d.days)) {
                if (!/^\d{4}-\d{2}-\d{2}$/.test(day) || !Array.isArray(entries)) throw Error()
                for (const e of entries) {
                    if (!e || !Number.isInteger(e.amount) || e.amount<1 || typeof e.time!=="string" || typeof e.id!=="string") throw Error()
                    const builtin=W.exercises.find(x=>x.id===e.exercise) ?? (e.exercise==="bridge" ? {unit:"reps"} : null) // legacy records remain readable; not a current default
                    if (builtin) {
                        if (e.amount>W.maxForUnit(builtin.unit)) throw Error()
                    } else {
                        if (!W.validCustomId(e.exercise)||!W.validName(e.name)||!W.validUnit(e.unit)||e.amount>W.maxForUnit(e.unit)) throw Error()
                        const m=registry[e.exercise], name=W.cleanName(e.name)
                        if (m && (m.name!==name || m.unit!==e.unit)) throw Error()
                        registry[e.exercise]={name:name,unit:e.unit}
                    }
                }
            }
            // File notifications may repeat after atomic replacement or a local write.
            // Keep the existing models when their contents have not changed.
            if (JSON.stringify(root.customRegistry) !== JSON.stringify(registry)) root.customRegistry = registry
            if (JSON.stringify(root.days) !== JSON.stringify(d.days)) root.days = d.days
            root.loaded = true; root.loadingError = false
        } catch (_) { root.loaded = true; root.loadingError = true }
    }
    FileView {
        id: journal
        path: root.activeJournal ? root.dataPath : ""
        // Nothing to watch until the first set creates the journal and its folder.
        watchChanges: root.activeJournal && root.journalPresent
        printErrors: false
        onLoaded: { root.journalPresent = true; root.acceptDocument(journal.text()) }
        onFileChanged: if (root.activeJournal && !root.writing) journal.reload()
        onLoadFailed: error => {
            if (!root.activeJournal) return
            root.journalPresent = false; root.loaded = true
            root.loadingError = error !== FileViewError.FileNotFound
            if (!root.loadingError) {
                if (Object.keys(root.days).length) root.days = ({})
                if (Object.keys(root.customRegistry).length) root.customRegistry = ({})
            }
        }
    }
    Timer { id: noticeTimer; interval: 3500; onTriggered: root.notice = "" }
    function showNotice(message: string): void { root.notice = message; noticeTimer.restart() }
    function submit(action: string, amount: int): void {
        if (!root.canLog || !root.visible || (action === "undo" && !root.canUndo)) return
        if (action !== "undo" && (action !== "add" || !Number.isInteger(amount) || amount < 1 || amount > root.maxFor(root.selected))) return
        const key = action + ":" + root.selected + ":" + amount
        const stamp = Date.now()
        if (key === root.lastAction.key && stamp >= root.lastAction.ms && stamp - root.lastAction.ms < 300) { root.showNotice("Repeat ignored"); return }
        root.lastAction = {key:key,ms:stamp}
        root.savingError = false
        root.pendingWrites = root.pendingWrites.concat([{action:action,exercise:root.selected,amount:amount,custom:root.exercise.custom===true,name:root.exercise.name??"",unit:root.exercise.unit,id:String(stamp)+"-"+(++root.requestSequence)+"-"+Math.floor(Math.random()*1e9)}])
        root.dispatchNext()
    }
    function dispatchNext(): void {
        if (root.writeInFlight || writer.running || !root.pendingWrites.length) return
        writer.request = root.pendingWrites[0]
        root.writeInFlight = true
        root.pendingWrites = root.pendingWrites.slice(1)
        writer.running = true
    }
    Timer { id: dispatchTimer; interval: 0; repeat: false; onTriggered: root.dispatchNext() }
    Process {
        id: writer
        property var request: ({action:"read"})
        command: ["python3","-B",root.scriptPath,"--file",root.dataPath,request.action,request.exercise ?? ""].concat(
            request.action === "add" ? [String(request.amount),"--request-id="+request.id].concat(request.custom ? ["--unit="+request.unit,"--name="+request.name] : []) : request.action === "delete-exercise" ? ["--expected-count="+request.expectedCount,"--confirm-delete"] : [])
        running: false
        stdout: StdioCollector { onStreamFinished: if (text.trim().length) root.acceptDocument(text) }
        onExited: (exitCode, exitStatus) => {
            root.writeInFlight = false
            if (writer.request.action==="delete-exercise") {
                if (exitCode===0) root.finishDeletion(writer.request.exercise)
                else {
                    root.deletionState=exitCode===4?"changed":"error"
                    root.showNotice(exitCode===4?"Records changed. Cancel and review again.":"Could not delete exercise")
                }
            } else if (exitCode !== 0) {
                root.pendingWrites = []
                if (exitCode === 3) root.showNotice("Logging limit reached")
                else root.savingError = true
            }
            if (exitCode === 0 && writer.request.action === "add" && !root.journalPresent) {
                root.journalPresent = true
                root.setSharedValue("journalCreated", writer.request.id)
            }
            if (root.activeJournal && !root.pendingWrites.length) journal.reload()
            dispatchTimer.restart()
        }
    }
    WidgetSurface { widget: root; anchors.fill: parent; shown: root.backgroundOpacity > 0 || root.borderWidth > 0 || root.effectiveBlur }
    WorkoutCard { anchors.fill: parent; controller: root }
    LazyLoader {
        active: root.historyOpen
        WorkoutHistory {
            exercise: root.selected
            exercises: root.exercises
            journalDays: root.days
            goals: root.goals
            today: root.now
            onDismissed: root.historyOpen = false
        }
    }
}
