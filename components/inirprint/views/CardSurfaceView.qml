pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import "../state"
import "../components"

// Overlay/window container host for Material (ii), Waffle, and fallback family surfaces.
Item {
    id: root

    property bool windowed: false
    property bool open: false
    property bool anchorBottom: false
    property int cardRadius: PrinterStyle.radiusPanel
    property int edgeOffset: 52

    readonly property alias frame: cardFrame
    readonly property real d: PrinterStyle.density
    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
    readonly property real shiftTarget: root.open ? 0 : Math.round((root.anchorBottom ? 18 : -18) * root.d)

    implicitWidth: PrinterState.panelTargetWidth
    implicitHeight: Math.round(body.naturalHeight + 32 * root.d)

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: PrinterState.open = false
    }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: (!root.windowed && root.open && !PrinterState.pinned) ? (PrinterStyle.dark ? 0.30 : 0.18) : 0.0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: PrinterStyle.motionEnabled
            NumberAnimation { duration: PrinterStyle.feedbackDuration; easing.type: PrinterStyle.feedbackEasing }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !PrinterState.pinned
        onClicked: PrinterState.open = false
    }

    Rectangle {
        id: cardFrame

        property real progress: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on progress {
            enabled: PrinterStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: PrinterStyle.feedbackEasing }
        }

        readonly property real naturalHeight: body.naturalHeight + Math.round(32 * root.d)
        readonly property real minTargetHeight: Math.round(180 * root.d)
        readonly property string posMode: String(PrinterState.panelPosition || "auto")
        readonly property real padEdge: Math.round(16 * root.d)

        width: root.windowed ? root.availW : Math.round(Math.min(PrinterState.panelTargetWidth, Math.max(320, root.availW - 32 * root.d)))
        height: root.windowed ? root.availH : Math.round(Math.min(Math.max(240, root.availH - Math.round(90 * root.d)), Math.max(cardFrame.minTargetHeight, cardFrame.naturalHeight)))

        x: root.windowed ? 0
            : posMode === "left" ? padEdge
            : posMode === "right" ? Math.round(root.availW - width - padEdge)
            : Math.round((root.availW - width) / 2)
        y: root.windowed ? 0
            : (posMode === "center" || posMode === "left" || posMode === "right") ? Math.round((root.availH - height) / 2)
            : posMode === "top" ? Math.round(root.edgeOffset * root.d)
            : posMode === "bottom" ? Math.round(root.availH - height - root.edgeOffset * root.d)
            : (root.anchorBottom ? Math.round(root.availH - height - root.edgeOffset * root.d) : Math.round(root.edgeOffset * root.d))

        radius: root.windowed ? 0 : root.cardRadius
        color: PrinterStyle.surface
        border.width: root.windowed ? 0 : 1
        border.color: PrinterStyle.border

        opacity: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on opacity {
            enabled: PrinterStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: PrinterStyle.feedbackDuration; easing.type: PrinterStyle.feedbackEasing }
        }

        scale: (root.windowed || root.open) ? 1.0 : 0.97
        Behavior on scale {
            enabled: PrinterStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: PrinterStyle.feedbackEasing }
        }

        transform: Translate {
            y: root.windowed ? 0 : root.shiftTarget
            Behavior on y {
                enabled: PrinterStyle.motionEnabled && !root.windowed
                NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: PrinterStyle.feedbackEasing }
            }
        }

        Behavior on x {
            enabled: PrinterStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: PrinterStyle.feedbackEasing }
        }
        Behavior on y {
            enabled: PrinterStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: PrinterStyle.revealDuration; easing.type: PrinterStyle.feedbackEasing }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        PrintBody {
            id: body
            open: root.open
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
        }
    }
}
