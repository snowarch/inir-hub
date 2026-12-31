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
    property int cardRadius: VoiceStyle.radiusPanel
    property int edgeOffset: 52

    readonly property alias frame: cardFrame
    readonly property real d: VoiceStyle.density
    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
    readonly property real shiftTarget: root.open ? 0 : Math.round((root.anchorBottom ? 18 : -18) * root.d)

    implicitWidth: VoiceState.panelTargetWidth
    implicitHeight: Math.round(body.naturalHeight + 32 * root.d)

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: VoiceState.open = false
    }
    Shortcut {
        sequence: "Ctrl+W"
        enabled: root.open
        onActivated: VoiceState.windowed = !VoiceState.windowed
    }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: (!root.windowed && root.open && !VoiceState.pinned) ? (VoiceStyle.dark ? 0.30 : 0.16) : 0.0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: VoiceStyle.motionEnabled
            NumberAnimation { duration: VoiceStyle.feedbackDuration; easing.type: VoiceStyle.feedbackEasing }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !VoiceState.pinned
        onClicked: VoiceState.open = false
    }

    Rectangle {
        id: cardFrame

        property real progress: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on progress {
            enabled: VoiceStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: VoiceStyle.feedbackEasing }
        }

        readonly property real naturalHeight: body.naturalHeight + Math.round(32 * root.d)
        readonly property string posMode: String(VoiceState.panelPosition || "auto")
        readonly property real padEdge: Math.round(16 * root.d)

        width: root.windowed ? root.availW : Math.round(Math.min(VoiceState.panelTargetWidth, Math.max(340, root.availW - 32 * root.d)))
        height: root.windowed ? root.availH : Math.round(Math.min(Math.max(300, root.availH - Math.round(90 * root.d)), cardFrame.naturalHeight))

        x: root.windowed ? 0
            : (posMode === "left" || posMode === "top-left" || posMode === "bottom-left") ? padEdge
            : (posMode === "right" || posMode === "top-right" || posMode === "bottom-right") ? Math.round(root.availW - width - padEdge)
            : (posMode === "auto" && root.anchorBottom) ? Math.round(root.availW - width - padEdge)
            : Math.round((root.availW - width) / 2)

        y: root.windowed ? 0
            : (posMode === "center" || posMode === "left" || posMode === "right") ? Math.round((root.availH - height) / 2)
            : (posMode === "top" || posMode === "top-left" || posMode === "top-right") ? Math.round(root.edgeOffset * root.d)
            : (posMode === "bottom" || posMode === "bottom-left" || posMode === "bottom-right") ? Math.round(root.availH - height - root.edgeOffset * root.d)
            : (root.anchorBottom ? Math.round(root.availH - height - root.edgeOffset * root.d) : Math.round(root.edgeOffset * root.d))

        radius: root.windowed ? 0 : root.cardRadius
        color: VoiceStyle.surface
        border.width: root.windowed ? 0 : 1
        border.color: VoiceStyle.border
        clip: true

        opacity: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on opacity {
            enabled: VoiceStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: VoiceStyle.feedbackDuration; easing.type: VoiceStyle.feedbackEasing }
        }

        scale: (root.windowed || root.open) ? 1.0 : 0.97
        Behavior on scale {
            enabled: VoiceStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: VoiceStyle.feedbackEasing }
        }

        transform: Translate {
            y: root.windowed ? 0 : root.shiftTarget
            Behavior on y {
                enabled: VoiceStyle.motionEnabled && !root.windowed
                NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: VoiceStyle.feedbackEasing }
            }
        }

        Behavior on x {
            enabled: VoiceStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: VoiceStyle.feedbackEasing }
        }
        Behavior on y {
            enabled: VoiceStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: VoiceStyle.revealDuration; easing.type: VoiceStyle.feedbackEasing }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        VoiceBody {
            id: body
            open: root.open
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
        }
    }
}
