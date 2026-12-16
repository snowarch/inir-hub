pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.overview
import qs.modules.arawato.notifications
import qs.modules.arawato.osd
import qs.modules.shared.lock
import qs.modules.shared.overlay
import qs.modules.shared.polkit
import qs.modules.shared.regionSelector
import qs.modules.shared.screenCorners

Item {
    id: panelsRoot

    component PanelLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        readonly property bool enabledPanel: Config.ready
            && (Config.options?.enabledPanels ?? []).includes(identifier)
            && extraCondition
        loading: enabledPanel
        activeAsync: enabledPanel
    }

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
        property int closeGraceMs: 250
        property bool resident: open
        property Timer closeGrace: Timer {
            interval: loader.closeGraceMs
            onTriggered: loader.resident = loader.open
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
    }

    // Paneles base reutilizados de iNiR
    DeferredPanelLoader { identifier: "iiLock"; component: Lock {} }
    DeferredPanelLoader { identifier: "iiPolkit"; component: Polkit {} }
    DeferredPanelLoader { identifier: "iiRegionSelector"; component: RegionSelector {} }
    DeferredPanelLoader { identifier: "iiScreenCorners"; component: ScreenCorners {} }

    OnDemandPanelLoader { identifier: "iiCheatsheet"; open: GlobalStates.cheatsheetOpen; source: Plugins.baseUrl("modules/shared/cheatsheet/Cheatsheet.qml") }
    OnDemandPanelLoader { identifier: "iiClipboard"; open: GlobalStates.clipboardOpen; source: Plugins.baseUrl("modules/shared/clipboard/ClipboardPanel.qml") }
    OnDemandPanelLoader { identifier: "iiOnScreenKeyboard"; open: GlobalStates.oskOpen; source: Plugins.baseUrl("modules/shared/onScreenKeyboard/OnScreenKeyboard.qml") }
    OnDemandPanelLoader {
        identifier: "iiOverlay"
        open: OverlayContext.wanted ?? (GlobalStates.overlayOpen || OverlayContext.hasPinnedWidgets || OverlayContext.nativeDialogOpen)
        source: Plugins.baseUrl("modules/shared/overlay/Overlay.qml")
    }
    PanelLoader { identifier: "arawatoNotificationPopup"; component: ArawatoNotificationPopup {} }
    Loader { active: CompositorService.niriNative; source: Qt.resolvedUrl("overview/ArawatoBackdrop.qml") }
    ArawatoOverview {}
    ArawatoHotCorners {}
    ArawatoOsd {}
    OnDemandPanelLoader {
        identifier: "arawatoWallpaperSelector"
        requireEnabledPanel: false
        open: GlobalStates.wallpaperSelectorOpen || GlobalStates.coverflowSelectorOpen || GlobalStates.wallpaperLauncherOpen
        source: Qt.resolvedUrl("wallpaper/ArawatoWallpaperSelector.qml")
    }
    OnDemandPanelLoader { identifier: "iiSessionScreen"; open: GlobalStates.sessionOpen; source: Plugins.baseUrl("modules/shared/sessionScreen/SessionScreen.qml") }
    OnDemandPanelLoader { identifier: "iiShellUpdate"; open: ShellUpdates.overlayOpen; source: Plugins.baseUrl("modules/shared/shellUpdate/ShellUpdateOverlay.qml") }
    OnDemandPanelLoader { identifier: "iiRecordingOsd"; open: RecorderStatus.isRecording; source: Plugins.baseUrl("modules/shared/recordingOsd/RecordingOsd.qml") }
}
