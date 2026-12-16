pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.services
import "SilkConfigSchema.js" as Schema

// Isolated configuration persistence for SiLKNiR (~/.config/inir/plugins/silknir.json).
// Never writes to config.json or ConfigOptions.qml; FileView.writeAdapter() creates parent dirs via QDir::mkpath.
// Backward-compatible with v1-v1.3 silknir.json; schema, enums and normalizers live in SilkConfigSchema.js.
Singleton {
    id: root

    readonly property bool worn: Plugins.active === "silknir"
    readonly property string filePath: Directories.pluginFile("silknir")
    readonly property var defaults: Schema.DEFAULTS
    readonly property var validFrameModes: Schema.VALID_FRAME_MODES
    readonly property var validBarOverlapModes: Schema.VALID_BAR_OVERLAP_MODES
    readonly property var validThemePresets: Schema.VALID_THEME_PRESETS
    readonly property var validSurfaceEffects: Schema.VALID_SURFACE_EFFECTS
    readonly property var validPanelMotions: Schema.VALID_PANEL_MOTIONS
    readonly property var validBarStyles: Schema.VALID_BAR_STYLES
    readonly property var validDockPositions: Schema.VALID_DOCK_POSITIONS
    readonly property var validDockOverlapModes: Schema.VALID_DOCK_OVERLAP_MODES
    readonly property var validDockBehaviors: Schema.VALID_DOCK_BEHAVIORS

    property bool ready: false
    property int revision: 0
    property bool _loading: false
    property bool _writeInFlight: false
    property bool _pendingReload: false

    // Public validated state (backward-compatible with v1-v1.3 schema)
    readonly property int version: store.version
    readonly property string themePreset: Schema.normEnum(store.themePreset, Schema.VALID_THEME_PRESETS, "silksong")
    readonly property string customAccent: Schema.normHex(store.customAccent)
    readonly property string colorScheme: Schema.normEnum(store.colorScheme, Schema.VALID_COLOR_SCHEMES, "dark")
    readonly property int panelAlpha: Schema.clampInt(store.panelAlpha, 45, 96, 78)
    readonly property string surfaceDensity: Schema.normEnum(store.surfaceDensity, Schema.VALID_SURFACE_DENSITIES, "balanced")
    readonly property string ornamentIntensity: Schema.normEnum(store.ornamentIntensity, Schema.VALID_ORNAMENT_INTENSITIES, "full")
    readonly property bool halo: Boolean(store.halo)
    readonly property bool eco: Boolean(store.eco)
    readonly property string surfaceEffect: Schema.normEnum(store.surfaceEffect, Schema.VALID_SURFACE_EFFECTS, "solid")
    readonly property int effectIntensity: Schema.clampInt(store.effectIntensity, 0, 100, 60)
    readonly property string panelMotion: Schema.normEnum(store.panelMotion, Schema.VALID_PANEL_MOTIONS, "liquid")
    readonly property string frameMode: Schema.normEnum(store.frameMode, Schema.VALID_FRAME_MODES, "interactive")
    readonly property bool frameShowCorners: Boolean(store.frameShowCorners)
    readonly property bool frameShowCrest: Boolean(store.frameShowCrest)
    readonly property bool frameShowBorder: Boolean(store.frameShowBorder)
    readonly property int frameMarginScale: Schema.clampInt(store.frameMarginScale, 50, 140, 100)
    readonly property bool desktopMenuEnabled: Boolean(store.desktopMenuEnabled)
    readonly property string barOverlapMode: Schema.normEnum(store.barOverlapMode, Schema.VALID_BAR_OVERLAP_MODES, "dodge")
    readonly property string barStyle: Schema.normEnum(store.barStyle, Schema.VALID_BAR_STYLES, "capsules")
    readonly property bool barTopEnabled: Boolean(store.barTopEnabled)
    readonly property bool barBottomEnabled: Boolean(store.barBottomEnabled)
    readonly property bool topBarEnabled: root.barTopEnabled
    readonly property bool bottomBarEnabled: root.barBottomEnabled
    readonly property string topBarAlign: Schema.normEnum(store.topBarAlign, Schema.VALID_BAR_ALIGNS, "end")
    readonly property string bottomBarAlign: Schema.normEnum(store.bottomBarAlign, Schema.VALID_BAR_ALIGNS, "start")
    readonly property string bottomBarEdge: Schema.normEnum(store.bottomBarEdge, Schema.VALID_BAR_EDGES, "bottom")
    readonly property var topSegments: { void root.revision; return Schema.normSegmentList(store.topSegments, Schema.DEFAULT_TOP_SEGMENTS) }
    readonly property var bottomSegments: { void root.revision; return Schema.normSegmentList(store.bottomSegments, Schema.DEFAULT_BOTTOM_SEGMENTS) }
    readonly property bool railEnabled: Boolean(store.railEnabled)
    readonly property bool tabEnabled: Boolean(store.tabEnabled)
    readonly property bool capsuleUtilities: Boolean(store.capsuleUtilities)
    readonly property bool capsuleNotifications: Boolean(store.capsuleNotifications)
    readonly property bool capsuleWeather: Boolean(store.capsuleWeather)
    readonly property bool capsuleClock: Boolean(store.capsuleClock)
    readonly property bool capsuleMusic: Boolean(store.capsuleMusic)
    readonly property bool capsuleResources: Boolean(store.capsuleResources)
    readonly property bool dockEnabled: Boolean(store.dockEnabled)
    readonly property string dockPosition: Schema.normEnum(store.dockPosition, Schema.VALID_DOCK_POSITIONS, "bottom")
    readonly property string dockOverlapMode: Schema.normEnum(store.dockOverlapMode, Schema.VALID_DOCK_OVERLAP_MODES, "dodge")
    readonly property string dockBehavior: Schema.normEnum(store.dockBehavior, Schema.VALID_DOCK_BEHAVIORS, "toggle")
    readonly property bool dockToggleMode: root.dockBehavior === "toggle"
    readonly property bool dockCloseOnActivate: Boolean(store.dockCloseOnActivate)
    readonly property int dockIconSize: Schema.clampInt(store.dockIconSize, 24, 52, 32)
    readonly property bool dockTintIcons: Boolean(store.dockTintIcons)
    readonly property bool quickShowPrivacy: Boolean(store.quickShowPrivacy)
    readonly property bool quickShowConnections: Boolean(store.quickShowConnections)
    readonly property bool quickShowToggles: Boolean(store.quickShowToggles)
    readonly property bool quickShowTools: Boolean(store.quickShowTools)
    readonly property bool quickShowAudio: Boolean(store.quickShowAudio)
    readonly property bool quickShowBrightness: Boolean(store.quickShowBrightness)
    readonly property bool quickShowWidgetShortcuts: Boolean(store.quickShowWidgetShortcuts)
    readonly property bool widgets: Boolean(store.widgets)
    readonly property bool backdropEnabled: Boolean(store.backdropEnabled)
    readonly property int backdropScrimOpacity: Schema.clampInt(store.backdropScrimOpacity, 10, 85, 42)
    readonly property bool syncAdaptiveOnWallpaper: Boolean(store.syncAdaptiveOnWallpaper)
    readonly property bool wallpaperLivePreview: Boolean(store.wallpaperLivePreview)
    readonly property string wallpaperTarget: Schema.normEnum(store.wallpaperTarget, ["main", "backdrop", "both"], "main")
    readonly property string wallpaperViewMode: Schema.normEnum(store.wallpaperViewMode, Schema.VALID_WALLPAPER_VIEW_MODES, "skewed")
    readonly property bool drawerCloseOnLaunch: Boolean(store.drawerCloseOnLaunch)
    readonly property bool drawerShowModeChips: Boolean(store.drawerShowModeChips)
    readonly property bool drawerShowFooterHints: Boolean(store.drawerShowFooterHints)
    readonly property bool drawerShowDefaultApps: Boolean(store.drawerShowDefaultApps)
    readonly property bool customLock: Boolean(store.customLock)
    readonly property string lockBackgroundMode: Schema.normEnum(store.lockBackgroundMode, Schema.VALID_LOCK_BG_MODES, "desktop")
    readonly property string lockBackgroundPath: String(store.lockBackgroundPath ?? "").trim()
    readonly property int lockBlur: Schema.clampInt(store.lockBlur, 0, 100, 24)
    readonly property int lockScrim: Schema.clampInt(store.lockScrim, 0, 100, 62)
    readonly property bool lockShowClock: Boolean(store.lockShowClock)
    readonly property bool lockShowMedia: Boolean(store.lockShowMedia)
    readonly property bool lockShowLyrics: Boolean(store.lockShowLyrics)
    readonly property bool lockShowPowerActions: Boolean(store.lockShowPowerActions)
    readonly property bool lockShowStatus: Boolean(store.lockShowStatus)
    readonly property bool sessionConfirm: Boolean(store.sessionConfirm)
    readonly property bool toastsEnabled: Boolean(store.toastsEnabled)
    readonly property int toastDurationMs: Schema.clampInt(store.toastDurationMs, 3000, 15000, 7000)
    readonly property string toastPosition: Schema.normEnum(store.toastPosition, Schema.VALID_TOAST_POSITIONS, "bottomRight")
    readonly property bool osdEnabled: Boolean(store.osdEnabled)
    readonly property int osdDurationMs: Schema.clampInt(store.osdDurationMs, 800, 4000, 1500)
    readonly property var notesItems: { void root.revision; return Schema.cloneStringList(store.notesItems) }
    readonly property var animeFollowing: { void root.revision; return Schema.cloneStringList(store.animeFollowing) }
    readonly property string animeCli: Schema.normEnum(store.animeCli, Schema.VALID_ANIME_CLIS, "anicli-esp")
    readonly property int game2048BestScore: Schema.clampInt(store.game2048BestScore, 0, 9999999, 0)

    // Power-aware & memory-aware effective flags
    readonly property bool lowPowerActive: Boolean(Config.options?.performance?.lowPower ?? false)
    readonly property bool memoryOver: Boolean(MemoryPressureService.over)
    readonly property bool ecoEffective: root.eco || root.lowPowerActive
    readonly property bool haloEffective: root.halo && !root.ecoEffective
    readonly property bool motionEffective: Appearance.animationsEnabled && !root.ecoEffective
    readonly property string effectivePanelMotion: root.motionEffective ? root.panelMotion : "none"
    readonly property bool advancedSurfaceEffect: root.surfaceEffect === "blurred" || root.surfaceEffect === "liquid"
    readonly property bool surfaceEffectSuppressed: root.advancedSurfaceEffect && (root.ecoEffective || root.memoryOver)
    readonly property string effectiveSurfaceEffect: root.surfaceEffectSuppressed
        ? "solid"
        : (root.lowPowerActive && root.surfaceEffect !== "solid" ? "solid" : root.surfaceEffect)
    readonly property bool dockTintEffective: root.dockTintIcons && !root.ecoEffective && !root.memoryOver

    function isValidHex(raw: string): bool { return Schema.isValidHex(raw) }

    function setValue(key: string, value: var): bool {
        const k = Schema.resolveKey(key)
        if (!(k in Schema.DEFAULTS) || k === "version") return false
        const next = Schema.normalizeValue(k, value)
        if (!Schema.valuesEqual(store[k], next)) {
            store[k] = next
            root.revision++
        }
        return true
    }

    function isModified(key: string): bool {
        void root.revision
        const k = Schema.resolveKey(key)
        if (!(k in Schema.DEFAULTS)) return false
        return !Schema.valuesEqual(root[k], Schema.defaultFor(k))
    }

    function isSectionModified(keys: var): bool {
        void root.revision
        const list = Array.isArray(keys) ? keys : []
        for (let i = 0; i < list.length; i++) {
            if (root.isModified(String(list[i]))) return true
        }
        return false
    }

    function resetKey(key: string): void {
        const k = Schema.resolveKey(key)
        if (!(k in Schema.DEFAULTS) || k === "version") return
        const defVal = Schema.defaultFor(k)
        if (!Schema.valuesEqual(store[k], defVal)) {
            store[k] = defVal
            root.revision++
        }
    }

    function resetSection(keys: var): void {
        const list = Array.isArray(keys) ? keys : []
        let changed = false
        for (let i = 0; i < list.length; i++) {
            const k = Schema.resolveKey(String(list[i]))
            if ((k in Schema.DEFAULTS) && k !== "version") {
                const defVal = Schema.defaultFor(k)
                if (!Schema.valuesEqual(store[k], defVal)) {
                    store[k] = defVal
                    changed = true
                }
            }
        }
        if (changed) root.revision++
    }

    function resetAll(): void {
        const keys = Object.keys(Schema.DEFAULTS)
        let changed = false
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            const defVal = Schema.defaultFor(k)
            if (!Schema.valuesEqual(store[k], defVal)) {
                store[k] = defVal
                changed = true
            }
        }
        if (changed) root.revision++
    }

    function resetDefaults(): void { root.resetAll() }

    function setFrameMode(mode: string): bool { return Schema.VALID_FRAME_MODES.includes(String(mode ?? "").trim().toLowerCase()) && root.setValue("frameMode", mode) }
    function setBarOverlapMode(mode: string): bool { return Schema.VALID_BAR_OVERLAP_MODES.includes(String(mode ?? "").trim().toLowerCase()) && root.setValue("barOverlapMode", mode) }
    function setThemePreset(preset: string): bool { return Schema.VALID_THEME_PRESETS.includes(String(preset ?? "").trim().toLowerCase()) && root.setValue("themePreset", preset) }
    function setSurfaceEffect(mode: string): bool { return Schema.normEnum(mode, Schema.VALID_SURFACE_EFFECTS, "").length > 0 && root.setValue("surfaceEffect", mode) }
    function setPanelMotion(mode: string): bool { return Schema.VALID_PANEL_MOTIONS.includes(String(mode ?? "").trim().toLowerCase()) && root.setValue("panelMotion", mode) }
    function setBarStyle(style: string): bool { return Schema.VALID_BAR_STYLES.includes(String(style ?? "").trim().toLowerCase()) && root.setValue("barStyle", style) }
    function setDockEnabled(enabled: bool): void { root.setValue("dockEnabled", enabled) }
    function setPanelAlpha(alpha: int): void { root.setValue("panelAlpha", alpha) }
    function setHalo(enabled: bool): void { root.setValue("halo", enabled) }
    function setEco(enabled: bool): void { root.setValue("eco", enabled) }
    function setWidgets(enabled: bool): void { root.setValue("widgets", enabled) }
    function setCustomLock(enabled: bool): void { root.setValue("customLock", enabled) }
    function setGame2048BestScore(score: int): void { root.setValue("game2048BestScore", score) }

    function _completeWrite(): void {
        root._writeInFlight = false
        if (root._pendingReload) {
            root._pendingReload = false
            fileReloadTimer.restart()
        }
    }

    onWornChanged: {
        if (root.worn && root.ready && !root._writeInFlight)
            fileReloadTimer.restart()
    }

    Timer {
        id: fileReloadTimer
        interval: 100
        repeat: false
        onTriggered: {
            if (!root.worn) return
            if (root._writeInFlight || fileWriteTimer.running) {
                root._pendingReload = true
                return
            }
            root._loading = true
            configFile.reload()
        }
    }

    Timer {
        id: fileWriteTimer
        interval: 100
        repeat: false
        onTriggered: {
            root._writeInFlight = true
            fileReloadTimer.stop()
            configFile.writeAdapter()
        }
    }

    FileView {
        id: configFile
        path: root.filePath
        watchChanges: root.worn
        printErrors: false

        onFileChanged: if (root.worn) fileReloadTimer.restart()
        onAdapterUpdated: {
            if (root._loading || !root.ready) return
            root.revision++
            fileWriteTimer.restart()
        }
        onSaved: root._completeWrite()
        onSaveFailed: error => {
            console.warn("[SilkConfig] Save failed:", error)
            root._completeWrite()
        }
        onLoaded: {
            root._loading = true
            let normalizedChanged = false
            const keys = Object.keys(Schema.DEFAULTS)
            for (let i = 0; i < keys.length; i++) {
                const k = keys[i]
                if (k === "version") continue
                const norm = Schema.normalizeValue(k, store[k])
                if (!Schema.valuesEqual(store[k], norm)) {
                    store[k] = norm
                    normalizedChanged = true
                }
            }
            root.ready = true
            root._loading = false
            root.revision++
            if (normalizedChanged) fileWriteTimer.restart()
        }
        onLoadFailed: error => {
            root._loading = false
            if (error === FileViewError.FileNotFound) {
                root.ready = true
                fileWriteTimer.restart()
            } else {
                console.warn("[SilkConfig] Load failed:", error)
                root.ready = true
            }
            root.revision++
        }

        adapter: JsonAdapter {
            id: store
            property int version: 1
            property string themePreset: "silksong"
            property string customAccent: ""
            property string colorScheme: "dark"
            property int panelAlpha: 78
            property string surfaceDensity: "balanced"
            property string ornamentIntensity: "full"
            property bool halo: true
            property bool eco: false
            property string surfaceEffect: "solid"
            property int effectIntensity: 60
            property string panelMotion: "liquid"
            property string frameMode: "interactive"
            property bool frameShowCorners: true
            property bool frameShowCrest: true
            property bool frameShowBorder: true
            property int frameMarginScale: 100
            property bool desktopMenuEnabled: true
            property string barOverlapMode: "dodge"
            property string barStyle: "capsules"
            property bool barTopEnabled: true
            property bool barBottomEnabled: true
            property string topBarAlign: "end"
            property string bottomBarAlign: "start"
            property string bottomBarEdge: "bottom"
            property list<string> topSegments: ["utilities", "notifications", "weather", "clock"]
            property list<string> bottomSegments: ["music", "resources"]
            property bool railEnabled: true
            property bool tabEnabled: true
            property bool capsuleUtilities: true
            property bool capsuleNotifications: true
            property bool capsuleWeather: true
            property bool capsuleClock: true
            property bool capsuleMusic: true
            property bool capsuleResources: true
            property bool dockEnabled: false
            property string dockPosition: "bottom"
            property string dockOverlapMode: "dodge"
            property string dockBehavior: "toggle"
            property bool dockCloseOnActivate: true
            property int dockIconSize: 32
            property bool dockTintIcons: false
            property bool quickShowPrivacy: true
            property bool quickShowConnections: true
            property bool quickShowToggles: true
            property bool quickShowTools: true
            property bool quickShowAudio: true
            property bool quickShowBrightness: true
            property bool quickShowWidgetShortcuts: true
            property bool widgets: true
            property bool backdropEnabled: true
            property int backdropScrimOpacity: 42
            property bool syncAdaptiveOnWallpaper: false
            property bool wallpaperLivePreview: true
            property string wallpaperTarget: "main"
            property string wallpaperViewMode: "skewed"
            property bool drawerCloseOnLaunch: true
            property bool drawerShowModeChips: true
            property bool drawerShowFooterHints: true
            property bool drawerShowDefaultApps: true
            property bool customLock: false
            property string lockBackgroundMode: "desktop"
            property string lockBackgroundPath: ""
            property int lockBlur: 24
            property int lockScrim: 62
            property bool lockShowClock: true
            property bool lockShowMedia: true
            property bool lockShowLyrics: false
            property bool lockShowPowerActions: true
            property bool lockShowStatus: true
            property bool sessionConfirm: true
            property bool toastsEnabled: true
            property int toastDurationMs: 7000
            property string toastPosition: "bottomRight"
            property bool osdEnabled: true
            property int osdDurationMs: 1500
            property list<string> notesItems: []
            property list<string> animeFollowing: []
            property string animeCli: "anicli-esp"
            property int game2048BestScore: 0
        }
    }
}
