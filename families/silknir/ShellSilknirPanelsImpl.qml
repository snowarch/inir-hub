pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background
import qs.modules.shared.overlay
import qs.modules.silknir.core

// Deferred and on-demand panel host for SiLKNiR.
// Every on-demand surface uses `source:` (compile on first open), releases immediately under
// MemoryPressureService.over and uses strandGuard to prevent orphaned async windows.
Item {
    id: root

    component DeferredPanelLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        readonly property bool enabledPanel: Config.ready
            && (Config.options?.enabledPanels ?? []).includes(identifier)
            && extraCondition
        loading: enabledPanel && GlobalStates.shellEntryReady
        activeAsync: enabledPanel && GlobalStates.deferredPanelsReady
    }

    component OnDemandPanelLoader: LazyLoader {
        id: loader
        required property string identifier
        required property bool open
        property bool extraCondition: true
        property bool requireEnabledPanel: true
        property int closeGraceMs: Math.max(SilkStyle.revealDuration, SilkStyle.panelCloseDuration) + 40
        property bool keep: false
        property int keepMs: 60000
        property bool resident: open

        property Timer closeGrace: Timer {
            interval: loader.keep && !MemoryPressureService.over
                ? Math.max(loader.closeGraceMs, loader.keepMs)
                : loader.closeGraceMs
            onTriggered: loader.resident = loader.open
        }

        property Connections pressure: Connections {
            target: loader.resident && !loader.open ? MemoryPressureService : null
            function onOverChanged(): void {
                if (MemoryPressureService.over && !loader.open && loader.resident)
                    loader.closeGrace.restart()
            }
        }

        readonly property bool enabledPanel: Config.ready
            && (!requireEnabledPanel || (Config.options?.enabledPanels ?? []).includes(identifier))
            && extraCondition

        onOpenChanged: {
            if (open) {
                closeGrace.stop()
                resident = true
            } else {
                closeGrace.restart()
            }
        }

        loading: enabledPanel && resident
        activeAsync: enabledPanel && GlobalStates.deferredPanelsReady && resident

        property Timer strandGuard: Timer {
            interval: 0
            onTriggered: if (loader.active && !loader.resident) loader.active = false
        }
        onItemChanged: loader.strandGuard.restart()
        onResidentChanged: if (!loader.resident) loader.strandGuard.restart()
    }

    // Shared desktop background + widgets (flags.sharedDesktop: true)
    LazyLoader {
        activeAsync: Config.ready && GlobalStates.deferredPanelsReady
            && (Config.options?.enabledPanels ?? []).includes("silknirBackground")
        component: Background { family: "silknir" }
    }

    // Independent per-family widget enable seeder & edit-mode lifecycle guard
    LazyLoader {
        activeAsync: Config.ready && GlobalStates.deferredPanelsReady && SilkState.worn
        source: Qt.resolvedUrl("desktop/SilkWidgetManager.qml")
    }

    // Native Niri/Umbriel overview backdrop (zero MultiEffect/blur; only instantiated when supported and enabled)
    LazyLoader {
        activeAsync: Config.ready && GlobalStates.deferredPanelsReady
            && SilkState.worn && (CompositorService.niriNative || CompositorService.isUmbriel) && SilkConfig.backdropEnabled
        source: Qt.resolvedUrl("frame/SilkBackdrop.qml")
    }

    // Optional exclusiveZone edge reservations (active when bar or dock overlap mode is "reserve")
    LazyLoader {
        activeAsync: Config.ready && GlobalStates.deferredPanelsReady
            && SilkState.worn
            && SilkConfig.frameMode === "interactive"
            && (SilkConfig.barOverlapMode === "reserve"
                || (SilkConfig.dockEnabled && !SilkConfig.dockToggleMode && SilkConfig.dockOverlapMode === "reserve"))
        source: Qt.resolvedUrl("bars/SilkReservations.qml")
    }

    // Deferred interactive surfaces, opt-in SilkDock (0 cost when dockEnabled === false), and passive toasts/OSD
    DeferredPanelLoader { identifier: "silknirBars"; extraCondition: SilkState.worn && SilkConfig.frameMode === "interactive" && SilkConfig.barTopEnabled; source: Qt.resolvedUrl("bars/SilkBarTop.qml") }
    DeferredPanelLoader { identifier: "silknirBars"; extraCondition: SilkState.worn && SilkConfig.frameMode === "interactive" && SilkConfig.barBottomEnabled; source: Qt.resolvedUrl("bars/SilkBarBottom.qml") }
    DeferredPanelLoader { identifier: "silknirDock"; extraCondition: SilkState.worn && SilkConfig.frameMode === "interactive" && SilkConfig.dockEnabled
        && !GlobalStates.screenLocked && (!SilkConfig.dockToggleMode || SilkState.dockOpen); source: Qt.resolvedUrl("bars/SilkDock.qml") }
    DeferredPanelLoader { identifier: "silknirRail"; extraCondition: SilkState.worn && SilkConfig.frameMode === "interactive" && SilkConfig.railEnabled; source: Qt.resolvedUrl("rail/SilkRail.qml") }
    DeferredPanelLoader { identifier: "silknirRail"; extraCondition: SilkState.worn && SilkConfig.frameMode === "interactive" && SilkConfig.tabEnabled; source: Qt.resolvedUrl("rail/SilkTab.qml") }
    DeferredPanelLoader { identifier: "silknirToasts"; extraCondition: SilkState.worn && SilkConfig.toastsEnabled; source: Qt.resolvedUrl("bars/SilkToasts.qml") }
    DeferredPanelLoader { identifier: "silknirOsd"; extraCondition: SilkState.worn && SilkConfig.osdEnabled; source: Qt.resolvedUrl("bars/SilkOsd.qml") }

    // On-demand Exclusive overlays (compile on first open, released under MemoryPressureService.over)
    OnDemandPanelLoader {
        identifier: "silknirDrawer"
        requireEnabledPanel: false
        open: SilkState.worn && SilkState.drawerOpen && !GlobalStates.screenLocked
        source: Qt.resolvedUrl("overlays/SilkDrawer.qml")
    }
    OnDemandPanelLoader {
        identifier: "silknirSettings"
        requireEnabledPanel: false
        open: SilkState.worn && SilkState.settingsOpen && !GlobalStates.screenLocked
        source: Qt.resolvedUrl("overlays/SilkSettings.qml")
    }
    OnDemandPanelLoader {
        identifier: "silknirWallpapers"
        requireEnabledPanel: false
        open: SilkState.worn && !GlobalStates.screenLocked
            && (SilkState.wallpapersOpen
                || GlobalStates.wallpaperSelectorOpen
                || GlobalStates.coverflowSelectorOpen
                || GlobalStates.wallpaperLauncherOpen)
        source: Qt.resolvedUrl("overlays/SilkWallpapers.qml")
    }
    OnDemandPanelLoader {
        identifier: "silknirWidgetEdit"
        requireEnabledPanel: false
        open: SilkState.worn && GlobalStates.widgetEditMode && !GlobalStates.screenLocked
        source: Qt.resolvedUrl("desktop/SilkWidgetEdit.qml")
    }

    // Shared base critical/system panels (loaded by URL, zero eager compile)
    DeferredPanelLoader { identifier: "iiLock"; source: Plugins.baseUrl("modules/shared/lock/Lock.qml") }
    DeferredPanelLoader { identifier: "silknirPolkit"; extraCondition: SilkState.worn; source: Qt.resolvedUrl("overlays/SilkPolkit.qml") }

    // Native Silksong on-demand system overlays
    OnDemandPanelLoader {
        identifier: "silknirSession"
        open: SilkState.worn && GlobalStates.sessionOpen && !GlobalStates.screenLocked
        source: Qt.resolvedUrl("overlays/SilkSession.qml")
    }
    // Shared base on-demand panels (zero cost at rest)
    OnDemandPanelLoader {
        identifier: "iiRegionSelector"
        open: GlobalStates.regionSelectorOpen || GlobalStates.annotationEditorOpen
        source: Plugins.baseUrl("modules/shared/regionSelector/RegionSelector.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiOverlay"
        open: OverlayContext.wanted ?? (GlobalStates.overlayOpen || OverlayContext.hasPinnedWidgets || OverlayContext.nativeDialogOpen)
        source: Plugins.baseUrl("modules/shared/overlay/Overlay.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiTilingOverlay"
        open: GlobalStates.tilingOverlayPickerOpen || GlobalStates.tilingOverlayOsdOpen
        source: Plugins.baseUrl("modules/shared/tilingOverlay/TilingOverlay.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiClipboard"
        open: GlobalStates.clipboardOpen
        source: Plugins.baseUrl("modules/shared/clipboard/ClipboardPanel.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiCheatsheet"
        open: GlobalStates.cheatsheetOpen
        source: Plugins.baseUrl("modules/shared/cheatsheet/Cheatsheet.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiOnScreenKeyboard"
        open: GlobalStates.oskOpen
        source: Plugins.baseUrl("modules/shared/onScreenKeyboard/OnScreenKeyboard.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiRecordingOsd"
        open: RecorderStatus.isRecording
        source: Plugins.baseUrl("modules/shared/recordingOsd/RecordingOsd.qml")
    }
    OnDemandPanelLoader {
        identifier: "iiShellUpdate"
        open: ShellUpdates.overlayOpen
        source: Plugins.baseUrl("modules/shared/shellUpdate/ShellUpdateOverlay.qml")
    }
}
