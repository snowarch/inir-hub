pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core

// Adapter handed to modules/common/FamilyStyle.qml via plugin.json parts.style.
// Exposes live edge insets matching SilkReservations for active bars, rail, tab and SilkDock.
QtObject {
    id: root

    readonly property QtObject style: SilkStyle
    readonly property bool interactive: SilkConfig.frameMode === "interactive"
    readonly property bool barReserving: root.interactive && SilkConfig.barOverlapMode === "reserve"
    readonly property bool dockReserving: root.interactive && SilkConfig.dockEnabled && !SilkConfig.dockToggleMode && SilkConfig.dockOverlapMode === "reserve"
    readonly property int dockDepth: SilkConfig.dockIconSize + 36

    function _topInset(): int {
        if (!root.barReserving) return 0
        const topActive = SilkConfig.barTopEnabled
        const botAtTop = SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "top"
        if (topActive && botAtTop && SilkConfig.bottomBarAlign === SilkConfig.topBarAlign)
            return SilkStyle.reserveTop + 46
        return (topActive || botAtTop) ? SilkStyle.reserveTop : 0
    }

    function _bottomInset(): int {
        const barBot = (root.barReserving && SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "bottom")
            ? SilkStyle.reserveBottom : 0
        const dockBot = (root.dockReserving && SilkConfig.dockPosition === "bottom")
            ? ((SilkConfig.barBottomEnabled && SilkConfig.bottomBarEdge === "bottom"
                && SilkConfig.bottomBarAlign === "center")
                ? (SilkStyle.reserveBottom + root.dockDepth)
                : root.dockDepth)
            : 0
        return Math.max(barBot, dockBot)
    }

    function _leftInset(): int {
        const tabLeft = (root.barReserving && SilkConfig.tabEnabled) ? SilkStyle.reserveLeft : 0
        const dockLeft = (root.dockReserving && SilkConfig.dockPosition === "left")
            ? ((SilkConfig.tabEnabled ? (SilkStyle.tabEdgeInset + SilkStyle.tabWidth + 10) : SilkStyle.sideEdgeMargin) + root.dockDepth)
            : 0
        return Math.max(tabLeft, dockLeft)
    }

    function _rightInset(): int {
        const railRight = (root.barReserving && SilkConfig.railEnabled) ? SilkStyle.reserveRight : 0
        const dockRight = (root.dockReserving && SilkConfig.dockPosition === "right")
            ? ((SilkConfig.railEnabled ? (SilkStyle.railEdgeInset + SilkStyle.railWidth + 10) : SilkStyle.sideEdgeMargin) + root.dockDepth)
            : 0
        return Math.max(railRight, dockRight)
    }

    function insets(screen: var): var {
        if (!root.barReserving && !root.dockReserving)
            return ({ left: 0, top: 0, right: 0, bottom: 0 })
        return ({
            left: root._leftInset(),
            top: root._topInset(),
            right: root._rightInset(),
            bottom: root._bottomInset()
        })
    }

    function frameInset(edge: string): real {
        if (edge === "left") return root._leftInset()
        if (edge === "right") return root._rightInset()
        if (edge === "top") return root._topInset()
        if (edge === "bottom") return root._bottomInset()
        return 0
    }
}
