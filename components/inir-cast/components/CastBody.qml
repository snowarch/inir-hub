pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../state"
import "../state/plan.js" as Plan

// Routing Console body: RouteHeader + SettingsSheet + ChannelRail (left) | Active Stage (right).
ColumnLayout {
    id: body

    property bool open: false
    property int keyIndex: -1
    readonly property int focusedTile: body.keyIndex >= 0
        ? body.keyIndex
        : Math.max(0, Plan.WIRE_MODES.indexOf(CastState.activeWiredMode))

    readonly property real d: CastStyle.density
    readonly property bool compactMode: CastState.verticalLayout
    readonly property real naturalHeight: routeHeader.implicitHeight + body.spacing + scrollContent.implicitHeight

    spacing: Math.round(10 * body.d)
    implicitHeight: body.naturalHeight
    focus: true

    function stepFocus(delta: int): void {
        const total = Plan.WIRE_MODES.length
        for (let step = 1; step <= total; step++) {
            const idx = (body.focusedTile + delta * step + total * 4) % total
            if (CastState.canSelectWiredMode(Plan.WIRE_MODES[idx])) {
                body.keyIndex = idx
                return
            }
        }
    }

    function pickTile(idx: int): void {
        const mode = Plan.WIRE_MODES[idx]
        if (mode && CastState.canSelectWiredMode(mode)) {
            body.keyIndex = idx
            CastState.applyWiredMode(mode)
        }
    }

    Keys.onPressed: event => {
        const k = event.key
        if (k === Qt.Key_Escape) {
            CastState.hide()
        } else if (k === Qt.Key_Left || k === Qt.Key_Up || k === Qt.Key_Backtab) {
            body.stepFocus(-1)
        } else if (k === Qt.Key_Right || k === Qt.Key_Down || k === Qt.Key_Tab) {
            body.stepFocus(1)
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (CastState.activeChannel === "wired")
                body.pickTile(body.focusedTile)
        } else if (k >= Qt.Key_1 && k <= Qt.Key_4) {
            CastState.selectChannel("wired")
            body.pickTile(k - Qt.Key_1)
        } else if (k === Qt.Key_S) {
            CastState.toggleSheet("settings")
        } else if (k === Qt.Key_P && !CastState.windowed) {
            CastState.togglePinned()
        } else if (k === Qt.Key_R) {
            CastState.refresh()
        } else {
            return
        }
        event.accepted = true
    }

    RouteHeader {
        id: routeHeader
        Layout.fillWidth: true
    }

    Flickable {
        id: scroller
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitHeight: scrollContent.implicitHeight
        contentWidth: width
        contentHeight: scrollContent.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: scrollContent
            width: scroller.width
            spacing: Math.round(10 * body.d)

            SettingsSheet {
                Layout.fillWidth: true
            }

            // Wide mode: ChannelRail (left) + Active Stage (right). Compact mode: stacked.
            GridLayout {
                Layout.fillWidth: true
                columns: body.compactMode ? 1 : 2
                columnSpacing: Math.round(10 * body.d)
                rowSpacing: Math.round(10 * body.d)

                ChannelRail {
                    horizontal: body.compactMode
                    Layout.fillWidth: body.compactMode
                    Layout.preferredWidth: body.compactMode ? -1 : Math.round(176 * body.d)
                    Layout.alignment: Qt.AlignTop
                }

                CastPlate {
                    id: stageFrame
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    highlighted: CastState.casting
                    implicitHeight: stageHost.implicitHeight + Math.round(24 * body.d)

                    Item {
                        id: stageHost
                        x: Math.round(12 * body.d)
                        y: Math.round(12 * body.d)
                        width: parent.width - Math.round(24 * body.d)
                        implicitHeight: CastState.activeChannel === "wired" ? wiredStage.implicitHeight
                            : CastState.activeChannel === "browser" ? browserStage.implicitHeight
                            : extraStages.implicitHeight

                        WiredStage {
                            id: wiredStage
                            visible: CastState.activeChannel === "wired"
                            width: parent.width
                            keyIndex: body.keyIndex
                            onTileActivated: idx => body.pickTile(idx)
                            onTileHovered: idx => body.keyIndex = idx
                        }

                        BrowserStage {
                            id: browserStage
                            visible: CastState.activeChannel === "browser"
                            width: parent.width
                        }

                        ExtraStages {
                            id: extraStages
                            visible: CastState.activeChannel === "miracast"
                                || CastState.activeChannel === "vnc"
                                || CastState.activeChannel === "network"
                            width: parent.width
                        }
                    }
                }
            }
        }
    }
}
