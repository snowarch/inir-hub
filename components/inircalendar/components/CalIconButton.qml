pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

MouseArea {
    id: root

    property string icon: ""
    property string tooltip: ""
    property bool active: false
    property bool danger: false
    property bool spinIcon: false
    property int size: 32

    readonly property bool hovered: root.containsMouse
    readonly property real d: CalendarStyle.density

    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    implicitWidth: Math.round(root.size * root.d)
    implicitHeight: Math.round(root.size * root.d)

    scale: pressed ? CalendarStyle.pressScale(0.95) : 1.0
    Behavior on scale {
        enabled: CalendarStyle.motionEnabled
        NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
    }

    CalSquircle {
        anchors.fill: parent
        radius: CalendarStyle.radiusButton
        color: {
            if (root.danger) return root.containsMouse ? CalendarStyle.tintFillHover(CalendarStyle.danger) : CalendarStyle.tintFill(CalendarStyle.danger)
            if (root.active) return CalendarStyle.accentFill
            if (root.pressed) return CalendarStyle.fillActive
            if (root.containsMouse) return CalendarStyle.fillHover
            return "transparent"
        }

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.icon
            iconSize: Math.round(18 * root.d)
            color: root.danger ? CalendarStyle.danger : (root.active ? CalendarStyle.inkOnAccentFill : CalendarStyle.text)
            RotationAnimator on rotation {
                running: root.spinIcon
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }
        }
    }

    StyledToolTip {
        text: root.tooltip
        extraVisibleCondition: root.containsMouse && root.tooltip.length > 0
    }
}
