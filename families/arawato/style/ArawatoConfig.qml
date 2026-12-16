pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

// Isolated persistent configuration for aRaWaTo (~/.config/inir/plugins/arawato.json).
// Never writes to Config.options.arawato (which iNiR 3.2.1's ConfigOptions does not declare for external families).
// Migrates any legacy `arawato` subtree from config.json on first run when arawato.json does not yet exist.
Singleton {
    id: root

    readonly property string filePath: Directories.pluginFile("arawato")
    property alias options: store
    property bool ready: false
    property int revision: 0

    property bool _loading: false
    property bool _writeInFlight: false
    property bool _pendingReload: false
    property bool _migratedLegacy: false

    signal configChanged()

    function _isQtObject(v: var): bool {
        return v !== null && typeof v === "object" && v.objectName !== undefined
    }

    function plain(value: var): var {
        if (value === null || typeof value !== "object" || root._isQtObject(value))
            return value
        if (Array.isArray(value))
            return value.map(item => root.plain(item))
        if (typeof value.length === "number" && Object.getPrototypeOf(value) !== Object.prototype)
            return Array.from(value, item => root.plain(item))
        const out = {}
        for (const k of Object.keys(value))
            out[k] = root.plain(value[k])
        return out
    }

    function _stripPrefix(dotPath: string): string {
        return String(dotPath ?? "").replace(/^arawato\./, "").trim()
    }

    function _assignInto(target: var, value: var): bool {
        if (!target || typeof target !== "object" || !value || typeof value !== "object")
            return false
        let changed = false
        for (const k of Object.keys(value)) {
            if (!(k in target)) continue
            const v = value[k]
            if (v !== null && typeof v === "object" && !Array.isArray(v) && root._isQtObject(target[k])) {
                if (root._assignInto(target[k], v)) changed = true
            } else {
                const next = root.plain(v)
                if (JSON.stringify(root.plain(target[k])) !== JSON.stringify(next)) {
                    target[k] = next
                    changed = true
                }
            }
        }
        return changed
    }

    function getValue(dotPath: string, fallback: var): var {
        void root.revision
        const clean = root._stripPrefix(dotPath)
        if (clean.length === 0) return fallback
        const keys = clean.split(".")
        let node = store
        for (let i = 0; i < keys.length; i++) {
            if (node === null || node === undefined || typeof node !== "object")
                return fallback
            node = node[keys[i]]
        }
        return (node === undefined || node === null) ? fallback : root.plain(node)
    }

    function _applyOne(dotPath: string, value: var): bool {
        const clean = root._stripPrefix(dotPath)
        if (clean.length === 0) return false
        const keys = clean.split(".")
        let node = store
        for (let i = 0; i < keys.length - 1; i++) {
            if (!node || typeof node !== "object" || !(keys[i] in node))
                return false
            node = node[keys[i]]
        }
        const lastKey = keys[keys.length - 1]
        if (!node || typeof node !== "object" || !(lastKey in node))
            return false
        const val = root.plain(value)
        const isPlainObj = val !== null && typeof val === "object" && !Array.isArray(val)
        if (isPlainObj && root._isQtObject(node[lastKey]))
            return root._assignInto(node[lastKey], val)
        if (JSON.stringify(root.plain(node[lastKey])) === JSON.stringify(val))
            return false
        node[lastKey] = val
        return true
    }

    function setValue(dotPath: string, value: var): bool {
        if (!root._applyOne(dotPath, value))
            return false
        root.revision = (root.revision + 1) % 2147483647
        root.configChanged()
        writeTimer.restart()
        return true
    }

    function setValues(updates: var): bool {
        if (!updates || typeof updates !== "object")
            return false
        let changed = false
        for (const key of Object.keys(updates)) {
            if (root._applyOne(key, updates[key]))
                changed = true
        }
        if (changed) {
            root.revision = (root.revision + 1) % 2147483647
            root.configChanged()
            writeTimer.restart()
        }
        return changed
    }

    function flushWrites(): void {
        writeTimer.stop()
        reloadTimer.stop()
        root._writeInFlight = true
        configFile.writeAdapter()
    }

    // Per-screen native widget layout store (serialized inside widgets.screenLayoutsJson for VME safety)
    function _parseScreenLayouts(): var {
        void root.revision
        try {
            const parsed = JSON.parse(String(store.widgets.screenLayoutsJson || "{}"))
            return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({})
        } catch (e) {
            return ({})
        }
    }

    function getWidgetLayout(screenName: string, widgetId: string): var {
        void root.revision
        const all = root._parseScreenLayouts()
        const key = String(screenName || "_default")
        const rec = all[key]?.[widgetId] ?? all["_default"]?.[widgetId] ?? null
        return (rec && typeof rec === "object") ? rec : null
    }

    function setWidgetLayout(screenName: string, widgetId: string, patch: var): void {
        if (!widgetId || !patch || typeof patch !== "object") return
        const all = root._parseScreenLayouts()
        const key = String(screenName || "_default")
        if (!all[key] || typeof all[key] !== "object") all[key] = {}
        all[key][widgetId] = Object.assign({}, all[key][widgetId] ?? {}, patch)

        const batch = { "widgets.screenLayoutsJson": JSON.stringify(all) }
        if (widgetId === "grouped") {
            if (patch.x !== undefined) batch["widgets.x"] = Math.round(Number(patch.x))
            if (patch.y !== undefined) batch["widgets.y"] = Math.round(Number(patch.y))
            if (patch.w !== undefined) batch["widgets.width"] = Math.round(Number(patch.w))
            if (patch.h !== undefined) batch["widgets.height"] = Math.round(Number(patch.h))
        } else if (["clock", "weather", "media"].includes(widgetId)) {
            if (patch.x !== undefined) batch["widgets." + widgetId + "X"] = Math.round(Number(patch.x))
            if (patch.y !== undefined) batch["widgets." + widgetId + "Y"] = Math.round(Number(patch.y))
            if (patch.w !== undefined) batch["widgets." + widgetId + "W"] = Math.round(Number(patch.w))
            if (patch.h !== undefined) batch["widgets." + widgetId + "H"] = Math.round(Number(patch.h))
        }
        root.setValues(batch)
    }

    function resetWidgetLayouts(): void {
        root.setValues({
            "widgets.screenLayoutsJson": "{}",
            "widgets.x": -1, "widgets.y": -1, "widgets.width": 460, "widgets.height": 0,
            "widgets.clockX": -1, "widgets.clockY": -1, "widgets.clockW": 230, "widgets.clockH": 0,
            "widgets.weatherX": -1, "widgets.weatherY": -1, "widgets.weatherW": 230, "widgets.weatherH": 0,
            "widgets.mediaX": -1, "widgets.mediaY": -1, "widgets.mediaW": 468, "widgets.mediaH": 0
        })
    }

    function _migrateFromLegacyConfig(): void {
        if (root._migratedLegacy) return
        root._migratedLegacy = true
        try {
            legacyProbe.reload()
            const raw = String(legacyProbe.text() ?? "")
            if (raw.length === 0) return
            const parsed = JSON.parse(raw)
            if (parsed?.arawato && typeof parsed.arawato === "object") {
                root._loading = true
                root._assignInto(store, parsed.arawato)
                root._loading = false
                root.revision = (root.revision + 1) % 2147483647
            }
        } catch (e) {}
    }

    function _completeWrite(): void {
        root._writeInFlight = false
        if (root._pendingReload) {
            root._pendingReload = false
            reloadTimer.restart()
        }
    }

    Timer {
        id: writeTimer
        interval: 60
        repeat: false
        onTriggered: {
            root._writeInFlight = true
            reloadTimer.stop()
            configFile.writeAdapter()
        }
    }

    Timer {
        id: reloadTimer
        interval: 100
        repeat: false
        onTriggered: {
            if (root._writeInFlight || writeTimer.running) {
                root._pendingReload = true
                return
            }
            root._loading = true
            configFile.reload()
        }
    }

    FileView {
        id: legacyProbe
        path: Directories.shellConfigPath
        preload: false
        blockAllReads: true
        printErrors: false
    }

    FileView {
        id: configFile
        path: root.filePath
        watchChanges: true
        printErrors: false

        onFileChanged: {
            if (root._writeInFlight || writeTimer.running) {
                root._pendingReload = true
                return
            }
            reloadTimer.restart()
        }
        onAdapterUpdated: {
            if (root._loading || !root.ready) return
            root.revision = (root.revision + 1) % 2147483647
            root.configChanged()
            writeTimer.restart()
        }
        onSaved: root._completeWrite()
        onSaveFailed: error => {
            console.warn("[ArawatoConfig] Save failed:", error)
            root._completeWrite()
        }
        onLoaded: {
            root._loading = false
            try {
                const raw = String(configFile.text() ?? "")
                const parsed = raw.length > 0 ? JSON.parse(raw) : null
                if (parsed && parsed.arawato && typeof parsed.arawato === "object" && !parsed.look) {
                    root._loading = true
                    root._assignInto(store, parsed.arawato)
                    root._loading = false
                    writeTimer.restart()
                }
            } catch (e) {}
            root.ready = true
            root.revision = (root.revision + 1) % 2147483647
            root.configChanged()
        }
        onLoadFailed: error => {
            root._loading = false
            if (error === FileViewError.FileNotFound) {
                root._migrateFromLegacyConfig()
                root.ready = true
                writeTimer.restart()
            } else {
                console.warn("[ArawatoConfig] Load failed:", error)
                root.ready = true
            }
            root.revision = (root.revision + 1) % 2147483647
            root.configChanged()
        }

        adapter: JsonAdapter {
            id: store
            property string profile: "tui"
            property JsonObject look: JsonObject {
                property string theme: "classic"
                property string panelStyle: "tui"
                property string scheme: "dark"
                property string palette: "arawato"
                property string accent: "#D10A12" // literal: arawato default crimson
                property string customAccent: "#D10A12" // literal: arawato default custom accent
                property string sampledAccent: ""
                property string shape: "chevron"
                property string labels: "glyph"
                property int notch: 12
                property int overlap: 9
                property int borderWidth: 1
                property bool doubleBorder: true
                property bool glow: false
                property bool blur: false
                property bool scanlines: false
                property bool vignette: false
                property bool backdropBlur: false
                property int corners: 0
                property real surfaceAlpha: 0.94
                property real borderAlpha: 0.34
                property string font: "Share Tech Mono"
                property string displayFont: "VT323"
                property real fontScale: 1.0
                property real motion: 1.0
            }
            property JsonObject bars: JsonObject {
                property bool reserveSpace: true
                property int height: 34
                property int margin: 6
                property list<string> screenList: []
                property bool dockPaletteTint: true
                property list<string> collapsedSegments: ["notes", "hour", "cpu", "net", "weather", "ai", "anime", "focus", "shelf", "updates", "vpn"]
                property JsonObject top: JsonObject {
                    property bool enabled: true
                    property string edge: "top"
                    property string align: "end"
                    property list<string> segments: ["appsStuff", "workspaces", "mainMenu"]
                }
                property JsonObject bottom: JsonObject {
                    property bool enabled: true
                    property string edge: "bottom"
                    property string align: "start"
                    property list<string> segments: ["bat", "ram", "music", "notes", "hour", "dock"]
                }
            }
            property JsonObject widgets: JsonObject {
                property bool enabled: true
                property bool grouped: false
                property string variant: "tui"
                property string lyricsVariant: "floating"
                property string screenLayoutsJson: "{}"
                property int x: -1
                property int y: -1
                property int width: 460
                property int height: 0
                property int clockX: -1
                property int clockY: -1
                property int clockW: 230
                property int clockH: 0
                property int weatherX: -1
                property int weatherY: -1
                property int weatherW: 230
                property int weatherH: 0
                property int mediaX: -1
                property int mediaY: -1
                property int mediaW: 468
                property int mediaH: 0
                property bool showClock: true
                property bool showWeather: true
                property bool showMedia: true
                property bool showVisualizer: true
                property bool vinylSpin: true
            }
            property JsonObject core: JsonObject {
                property string mode: "onDemand"
                property bool adjacent: true
            }
            property JsonObject background: JsonObject {
                property bool dimWallpaper: true
                property real dimOpacity: 0.45
                property bool backdropEnable: true
                property real backdropDim: 0.45
                property string wallpaperMode: "reel"
                property string wallpaperTarget: "main"
                property bool livePreview: true
                property bool syncPalette: true
                property bool desktopMenu: true
            }
            property JsonObject performance: JsonObject {
                property bool followShell: true
                property int metricsIntervalMs: 1800
            }
            property JsonObject animations: JsonObject {
                property bool panelTransitions: true
            }
            property JsonObject settings: JsonObject {
                property bool overlay: true
            }
            property JsonObject notes: JsonObject {
                property list<string> items: []
            }
            property JsonObject lock: JsonObject {
                property bool enabled: true
                property bool vinylSpin: true
                property bool showVisualizer: true
                property bool showLyrics: false
            }
            property JsonObject quickPanel: JsonObject {
                property bool showConnections: true
                property bool showEnergy: true
                property bool showToggles: true
                property bool showUtilities: true
                property bool showAudio: true
                property bool showBrightness: true
                property bool showNotifications: true
                property int maxNotifsHistory: 40
            }
            property JsonObject osd: JsonObject {
                property bool powerProfile: false
            }
            property JsonObject corners: JsonObject {
                property string topLeft: "overview"
                property string topRight: "quickpanel"
                property string bottomLeft: "none"
                property string bottomRight: "none"
            }
            property JsonObject anime: JsonObject {
                property string cli: "anicli-esp"
                property list<int> following: []
            }
        }
    }
}
