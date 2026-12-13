pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import "../state"
import "../components"

// Overlay/window container host for Material and Waffle family surfaces.
Item {
    id: root

    property bool windowed: CalendarState.windowed
    property bool open: CalendarState.open
    property bool anchorBottom: false
    property int cardRadius: CalendarStyle.radiusPanel
    property int edgeOffset: 48

    readonly property alias frame: cardFrame
    readonly property real d: CalendarStyle.density
    readonly property real hostW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real hostH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
    readonly property real shiftTarget: root.open ? 0 : Math.round((root.anchorBottom ? 18 : -18) * root.d)

    // Scrim backdrop when shown as a floating overlay
    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: (!root.windowed && root.open && !CalendarState.pinned) ? (CalendarStyle.dark ? 0.34 : 0.20) : 0.0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !CalendarState.pinned
        onClicked: CalendarState.open = false
    }

    Rectangle {
        id: cardFrame

        property real progress: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on progress {
            enabled: CalendarStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: CalendarStyle.feedbackEasing }
        }

        width: root.windowed ? root.hostW : Math.round(Math.min(1160 * root.d, root.hostW - 36 * root.d))
        height: root.windowed ? root.hostH : Math.round(Math.min(770 * root.d, root.hostH - root.edgeOffset * 2 * root.d))
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.windowed ? 0 : root.shiftTarget
        Behavior on anchors.verticalCenterOffset {
            enabled: CalendarStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: CalendarStyle.feedbackEasing }
        }

        radius: root.windowed ? 0 : root.cardRadius
        color: CalendarStyle.surface
        border.width: root.windowed ? 0 : 1
        border.color: CalendarStyle.border

        opacity: (root.windowed || root.open) ? 1.0 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
        }

        scale: (root.windowed || root.open) ? 1.0 : 0.97
        Behavior on scale {
            enabled: CalendarStyle.motionEnabled && !root.windowed
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: CalendarStyle.feedbackEasing }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        CalendarBody {
            anchors.fill: parent
            anchors.margins: Math.round((root.windowed ? 10 : 14) * root.d)
            open: root.open
            windowed: root.windowed
        }
    }
}
