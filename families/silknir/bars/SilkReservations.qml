pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// Single-edge 1x1 exclusiveZone reservation stubs for SiLKNiR.
// Active when barOverlapMode === "reserve" OR (dockEnabled && dockOverlapMode === "reserve").
// Coordinates top/bottom bars, bottomBarEdge, SilkTab, SilkRail and SilkDock without collisions.
Scope {
    id: root

    readonly property bool barsEnabled: (Config.options?.enabledPanels ?? []).includes("silknirBars")
    readonly property bool railEnabled: (Config.options?.enabledPanels ?? []).includes("silknirRail")
    readonly property bool dockPanelEnabled: (Config.options?.enabledPanels ?? []).includes("silknirDock")
    readonly property bool barReserving: SilkConfig.barOverlapMode === "reserve"
    readonly property bool dockReserving: root.dockPanelEnabled
        && SilkConfig.dockEnabled
        && !SilkConfig.dockToggleMode
        && SilkConfig.dockOverlapMode === "reserve"
    readonly property bool reserveActive: SilkState.worn
        && SilkConfig.frameMode === "interactive"
        && (root.barReserving || root.dockReserving)

    readonly property int dockDepth: SilkConfig.dockIconSize + 36
    readonly property int topDepth: {
        if (!root.barReserving || !root.barsEnabled) return 0
        const topActive = SilkConfig.barTopEnabled
        const botAtTop = SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "top"
        if (topActive && botAtTop && SilkConfig.bottomBarAlign === SilkConfig.topBarAlign)
            return SilkStyle.reserveTop + 46
        return (topActive || botAtTop) ? SilkStyle.reserveTop : 0
    }
    readonly property int bottomDepth: {
        const barBot = (root.barReserving && root.barsEnabled
            && SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "bottom")
            ? SilkStyle.reserveBottom : 0
        const dockBot = (root.dockReserving && SilkConfig.dockPosition === "bottom")
            ? ((SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "bottom"
                && SilkConfig.bottomBarAlign === "center")
                ? (SilkStyle.reserveBottom + root.dockDepth)
                : root.dockDepth)
            : 0
        return Math.max(barBot, dockBot)
    }
    readonly property int leftDepth: {
        const tabLeft = (root.barReserving && root.railEnabled && SilkConfig.tabEnabled)
            ? SilkStyle.reserveLeft : 0
        const dockLeft = (root.dockReserving && SilkConfig.dockPosition === "left")
            ? ((SilkConfig.tabEnabled ? (SilkStyle.tabEdgeInset + SilkStyle.tabWidth + 10) : SilkStyle.sideEdgeMargin) + root.dockDepth)
            : 0
        return Math.max(tabLeft, dockLeft)
    }
    readonly property int rightDepth: {
        const railRight = (root.barReserving && root.railEnabled && SilkConfig.railEnabled)
            ? SilkStyle.reserveRight : 0
        const dockRight = (root.dockReserving && SilkConfig.dockPosition === "right")
            ? ((SilkConfig.railEnabled ? (SilkStyle.railEdgeInset + SilkStyle.railWidth + 10) : SilkStyle.sideEdgeMargin) + root.dockDepth)
            : 0
        return Math.max(railRight, dockRight)
    }

    LazyLoader {
        active: root.reserveActive

        Variants {
            model: Quickshell.screens

            Scope {
                id: screenScope
                required property ShellScreen modelData

                readonly property string screenName: screenScope.modelData?.name ?? ""
                readonly property bool suppressed: GlobalStates.screenLocked
                    || (screenScope.screenName.length > 0 && GameMode.hasFullscreenOnOutput(screenScope.screenName))

                component EdgeStub: PanelWindow {
                    id: stub
                    required property string edge
                    required property int zoneDepth

                    screen: screenScope.modelData
                    visible: true
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-reserve-" + stub.edge
                    WlrLayershell.layer: WlrLayer.Background
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Normal
                    exclusiveZone: screenScope.suppressed ? 0 : stub.zoneDepth

                    // Strictly one edge per stub (opposite anchors void exclusiveZone in layer-shell)
                    anchors {
                        top: stub.edge === "top"
                        bottom: stub.edge === "bottom"
                        left: stub.edge === "left"
                        right: stub.edge === "right"
                    }

                    implicitWidth: 1
                    implicitHeight: 1
                    mask: Region {}
                }

                EdgeStub { edge: "top"; zoneDepth: root.topDepth }
                EdgeStub { edge: "bottom"; zoneDepth: root.bottomDepth }
                EdgeStub { edge: "left"; zoneDepth: root.leftDepth }
                EdgeStub { edge: "right"; zoneDepth: root.rightDepth }
            }
        }
    }
}
