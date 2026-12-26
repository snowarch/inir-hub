pragma ComponentBehavior: Bound

import qs.modules.shared.lock
import qs.modules.shared.mascot
import qs.modules.shared.regionSelector
import qs.modules.shared.overlay

import QtQuick
import Quickshell
import qs
import qs.modules.common
import qs.services
import qs.services.deferred
import qs.modules.ansi.polkit
import qs.modules.ansi.power
import qs.modules.ansi.osd
import qs.modules.ansi.notifications
import qs.modules.ansi.switcher

// What ANSi loads after the first frame: levels, notifications, the way out, Polkit, the lock and the shared tools it
// wears as they are.
Item {
    id: root

    component DeferredPanelLoader: LazyLoader {
        required property string identifier
        property bool extraCondition: true
        readonly property bool wanted: Config.ready && (Config.options?.enabledPanels ?? []).includes(identifier) && extraCondition
        loading: wanted && GlobalStates.shellEntryReady
        activeAsync: wanted && GlobalStates.deferredPanelsReady
    }

    component OnDemandPanelLoader: LazyLoader {
        id: onDemandLoader
        required property string identifier
        property bool requireEnabledPanel: true
        required property bool open
        property int closeGraceMs: 400
        property bool resident: open
        property Timer closeGrace: Timer {
            interval: onDemandLoader.closeGraceMs
            onTriggered: onDemandLoader.resident = onDemandLoader.open
        }
        readonly property bool enabledPanel: Config.ready && (!requireEnabledPanel || (Config.options?.enabledPanels ?? []).includes(identifier))
        onOpenChanged: {
            if (open) { closeGrace.stop(); resident = true }
            else closeGrace.restart()
        }
        loading: enabledPanel && resident
        activeAsync: enabledPanel && GlobalStates.deferredPanelsReady && resident
    }

    DeferredPanelLoader { identifier: "aOsd"; component: AnsiOsd {} }
    DeferredPanelLoader { identifier: "aNotices"; component: AnsiNotices {} }
    DeferredPanelLoader { identifier: "aPower"; component: AnsiPower {} }
    DeferredPanelLoader { identifier: "aPolkit"; component: AnsiPolkit {} }
    AnsiSwitcher {}
    // Arranging the desktop; held a beat after Done so what is on it can leave.
    OnDemandPanelLoader { identifier: "aBackground"; open: GlobalStates.widgetEditMode; closeGraceMs: 500; source: "./edit/AnsiEditDesk.qml" }
    OnDemandPanelLoader { identifier: "aRest"; requireEnabledPanel: false; open: GlobalStates.restOpen; source: "./lock/AnsiRest.qml" }
    DeferredPanelLoader { identifier: "aLock"; component: Lock {} }
    LazyLoader { activeAsync: Config.ready && GlobalStates.deferredPanelsReady && (Config.options?.ansi?.dock?.enable ?? true); source: "./dock/AnsiDock.qml" }
    // The wallpaper around the workspaces in the overview, or the whole desktop when only it is wanted.
    LazyLoader {
        id: backdrop
        readonly property bool wanted: Config.ready && GlobalStates.deferredPanelsReady && CompositorService.isNiri && (Config.options?.background?.backdrop?.enable ?? false)
        property bool used: false
        onWantedChanged: if (backdrop.wanted) backdrop.used = true
        Component.onCompleted: backdrop.used = backdrop.used || backdrop.wanted
        source: backdrop.used ? Plugins.baseUrl("modules/shared/background/Backdrop.qml") : ""
        activeAsync: backdrop.wanted && backdrop.source !== ""
    }

    // The welcome at startup is the plugin.json part `greeting`: the base builds it first, before these.
    OnDemandPanelLoader { identifier: "iiCheatsheet"; open: GlobalStates.cheatsheetOpen; source: Plugins.baseUrl("modules/shared/cheatsheet/Cheatsheet.qml") }
    OnDemandPanelLoader { identifier: "iiOnScreenKeyboard"; open: GlobalStates.oskOpen; source: Plugins.baseUrl("modules/shared/onScreenKeyboard/OnScreenKeyboard.qml") }
    OnDemandPanelLoader { identifier: "iiOverlay"; open: OverlayContext.wanted ?? (GlobalStates.overlayOpen || OverlayContext.hasPinnedWidgets || OverlayContext.nativeDialogOpen); source: Plugins.baseUrl("modules/shared/overlay/Overlay.qml") }
    DeferredPanelLoader { identifier: "iiRegionSelector"; component: RegionSelector {} }
    OnDemandPanelLoader { identifier: "iiRecordingOsd"; open: RecorderStatus.isRecording; closeGraceMs: 250; source: Plugins.baseUrl("modules/shared/recordingOsd/RecordingOsd.qml") }
    OnDemandPanelLoader { identifier: "iiShellUpdate"; open: ShellUpdates.overlayOpen; closeGraceMs: 250; source: Plugins.baseUrl("modules/shared/shellUpdate/ShellUpdateOverlay.qml") }
    DeferredPanelLoader { identifier: "iiMascotCompanion"; extraCondition: (Config.options?.mascot?.enable ?? false) && (Config.options?.mascot?.companion?.enable ?? true); component: MascotCompanion {} }
}
