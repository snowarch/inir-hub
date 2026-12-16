pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common

// Central surface and keyboard-focus coordinator for SiLKNiR.
// Guarantees mutual exclusion (at most one active capsule, drawer, settings overlay or focused rail)
// and closes every surface on screen lock or when the user switches away from SiLKNiR.
Singleton {
    id: root

    readonly property bool worn: Plugins.active === "silknir"
    readonly property var capsuleNames: [
        "utilities", "notifications", "weather", "clock", "music", "resources",
        "updates", "notes", "focus", "ai", "anime", "shelf", "vpn", "game2048"
    ]
    readonly property var surfaceNames: [
        "utilities", "notifications", "weather", "clock", "music", "resources",
        "updates", "notes", "focus", "ai", "anime", "shelf", "vpn", "game2048",
        "drawer", "settings", "rail", "wallpapers", "widgets"
    ]

    property string activeSurface: ""
    property string targetOutput: ""
    property string settingsPage: "look"
    property string editModeTab: "widgets" // "widgets" | "bars"
    // Ephemeral on-demand SilkDock visibility (never persisted; closed by closeAll() and on leaving the family).
    property bool dockOpen: false
    property double dockGrabClosedAt: 0

    readonly property string openCapsule: root.capsuleNames.includes(root.activeSurface) ? root.activeSurface : ""
    readonly property bool drawerOpen: root.activeSurface === "drawer"
    readonly property bool settingsOpen: root.activeSurface === "settings"
    readonly property bool railFocused: root.activeSurface === "rail"
    readonly property bool wallpapersOpen: root.activeSurface === "wallpapers"
    readonly property bool widgetsEditOpen: root.activeSurface === "widgets"
    readonly property bool anyOpen: root.activeSurface.length > 0

    readonly property var targetScreen: {
        if (root.targetOutput.length > 0) {
            const match = Quickshell.screens.find(scr => (scr?.name ?? "") === root.targetOutput)
            if (match) return match
        }
        return GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    }

    function normalizeSurface(name: string): string {
        const key = String(name ?? "").trim().toLowerCase()
        if (key === "launcher" || key === "overview") return "drawer"
        if (key === "quickpanel" || key === "quicksettings") return "utilities"
        if (key === "taskview" || key === "orbit") return "rail"
        if (key === "wallpaper" || key === "wall") return "wallpapers"
        if (key === "widget" || key === "editwidgets") return "widgets"
        if (key === "2048") return "game2048"
        return root.surfaceNames.includes(key) ? key : ""
    }

    function _isDock(surface: string): bool {
        return String(surface ?? "").trim().toLowerCase() === "dock"
    }

    function openDock(): string {
        if (!root.worn) return "inactive"
        if (GlobalStates.screenLocked) return "locked"
        if (!SilkConfig.dockEnabled) return "dock:disabled"
        if (SilkConfig.frameMode !== "interactive") return "frame:" + SilkConfig.frameMode
        root.closeAll()
        root.dockOpen = true
        return "opened:dock"
    }

    // byGrab: closed by an outside click; swallows the immediate re-toggle from the same click.
    function closeDock(byGrab: bool): string {
        if (byGrab === true) root.dockGrabClosedAt = Date.now()
        root.dockOpen = false
        return "closed:dock"
    }

    function toggleDock(): string {
        if (root.dockOpen) return root.closeDock(false)
        if (Date.now() - root.dockGrabClosedAt < 250) return "closed:dock"
        return root.openDock()
    }

    // Bar/Quick Panel trigger: toggles the on-demand dock, or flips dockEnabled in dodge/always modes.
    function activateDock(): string {
        if (!root.worn) return "inactive"
        if (!SilkConfig.dockToggleMode) {
            SilkConfig.setDockEnabled(!SilkConfig.dockEnabled)
            return SilkConfig.dockEnabled ? "dock:on" : "dock:off"
        }
        if (!SilkConfig.dockEnabled) SilkConfig.setDockEnabled(true)
        return root.toggleDock()
    }

    function open(surface: string): string {
        if (!root.worn) return "inactive"
        if (root._isDock(surface)) return root.openDock()
        if (GlobalStates.screenLocked) return "locked"
        const norm = root.normalizeSurface(surface)
        if (norm.length === 0) return "unknown"
        if (SilkConfig.frameMode !== "interactive" && (root.capsuleNames.includes(norm) || norm === "rail"))
            return "frame:" + SilkConfig.frameMode
        root.targetOutput = GlobalStates.resolveOutputName("", [])
        root.dockOpen = false
        root.activeSurface = norm
        if (norm === "widgets") {
            GlobalStates.widgetEditMode = true
        } else if (GlobalStates.widgetEditMode) {
            GlobalStates.widgetEditMode = false
        }
        return "opened:" + norm
    }

    function close(surface: string): string {
        if (!root.worn) return "inactive"
        if (root._isDock(surface)) return root.closeDock(false)
        const norm = root.normalizeSurface(surface)
        if (norm.length === 0 || root.activeSurface === norm) {
            root.closeAll()
            return "closed"
        }
        return "unchanged"
    }

    function toggle(surface: string): string {
        if (!root.worn) return "inactive"
        if (root._isDock(surface)) return root.toggleDock()
        if (GlobalStates.screenLocked) return "locked"
        const norm = root.normalizeSurface(surface)
        if (norm.length === 0) return "unknown"
        if (root.activeSurface === norm) {
            root.closeAll()
            return "closed:" + norm
        }
        return root.open(norm)
    }

    function closeAll(): void {
        root.dockOpen = false
        root.activeSurface = ""
        root.targetOutput = ""
        if (root.worn && GlobalStates.settingsOverlayOpen)
            GlobalStates.settingsOverlayOpen = false
        if (root.worn && GlobalStates.sessionOpen)
            GlobalStates.sessionOpen = false
        if (root.worn && GlobalStates.widgetEditMode) {
            GlobalStates.widgetEditMode = false
            GlobalStates.selectedDesktopWidget = ""
        }
        if (root.worn && (GlobalStates.wallpaperSelectorOpen || GlobalStates.coverflowSelectorOpen || GlobalStates.wallpaperLauncherOpen)) {
            GlobalStates.wallpaperSelectorOpen = false
            GlobalStates.coverflowSelectorOpen = false
            GlobalStates.wallpaperLauncherOpen = false
        }
    }

    function setFrameMode(mode: string): string {
        const ok = SilkConfig.setFrameMode(mode)
        if (!ok) return "invalid"
        if (SilkConfig.frameMode !== "interactive"
                && (root.capsuleNames.includes(root.activeSurface) || root.activeSurface === "rail")) {
            root.activeSurface = ""
        }
        if (SilkConfig.frameMode !== "interactive") root.dockOpen = false
        return "frame:" + SilkConfig.frameMode
    }

    function setBarOverlapMode(mode: string): string {
        const ok = SilkConfig.setBarOverlapMode(mode)
        return ok ? ("overlap:" + SilkConfig.barOverlapMode) : "invalid"
    }

    function setThemePreset(preset: string): string {
        const ok = SilkConfig.setThemePreset(preset)
        return ok ? ("theme:" + SilkConfig.themePreset) : "invalid"
    }

    // Portable multi-compositor check: whether the active workspace on screenName has open windows.
    function hasWindowsOnOutput(screenName: string): bool {
        const workspaces = NiriService.allWorkspaces ?? []
        const windows = NiriService.windows ?? []
        if (workspaces.length === 0 || windows.length === 0)
            return false
        let activeWs = null
        if (screenName && screenName.length > 0) {
            activeWs = workspaces.find(w => w && w.output === screenName && w.is_active) ?? null
        }
        if (!activeWs) {
            activeWs = workspaces.find(w => w && w.is_focused)
                ?? workspaces.find(w => w && w.is_active)
                ?? null
        }
        if (!activeWs || activeWs.id === undefined)
            return false
        return windows.some(win => win
            && win.workspace_id === activeWs.id
            && !win.is_minimized
            && win.is_visible !== false)
    }

    onWornChanged: {
        if (!root.worn) root.closeAll()
    }

    Connections {
        target: SilkConfig
        function onDockEnabledChanged(): void {
            if (!SilkConfig.dockEnabled) root.dockOpen = false
        }
    }

    Connections {
        target: root.worn ? GlobalStates : null
        function onScreenLockedChanged(): void {
            if (GlobalStates.screenLocked) root.closeAll()
        }
    }
}
