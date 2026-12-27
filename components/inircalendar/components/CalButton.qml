pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

MouseArea {
    id: root

    property string text: ""
    property string icon: ""
    property bool active: false
    property bool primary: false
    property bool danger: false
    property bool compact: false
    property bool spinIcon: false
    property string tooltip: ""

    readonly property real d: CalendarStyle.density
    readonly property bool accented: root.primary || root.active

    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    opacity: enabled ? 1.0 : 0.44
    Behavior on opacity {
        enabled: CalendarStyle.motionEnabled
        NumberAnimation { duration: CalendarStyle.feedbackDuration }
    }

    implicitWidth: Math.max(
        Math.round((root.compact ? 32 : 36) * root.d),
        Math.round(row.implicitWidth + (root.text.length > 0 ? (root.compact ? 18 : 24) : 14) * root.d)
    )
    implicitHeight: Math.round((root.compact ? 30 : 34) * root.d)

    scale: pressed ? CalendarStyle.pressScale(0.97) : 1.0
    Behavior on scale {
        enabled: CalendarStyle.motionEnabled
        NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
    }

    CalSquircle {
        anchors.fill: parent
        radius: CalendarStyle.isAnsi ? 0 : (CalendarStyle.isNihil ? Math.round(height / 2) : CalendarStyle.radiusButton)
        color: {
            if (root.danger) return root.containsMouse ? CalendarStyle.tintFillHover(CalendarStyle.danger) : CalendarStyle.tintFill(CalendarStyle.danger)
            if (root.accented) return root.containsMouse ? CalendarStyle.accentHover : CalendarStyle.accentFill
            if (root.pressed) return CalendarStyle.fillActive
            if (root.containsMouse) return CalendarStyle.fillHover
            return CalendarStyle.isAnsi ? "transparent" : CalendarStyle.formPlate
        }
        strokeWidth: CalendarStyle.isAnsi ? 1 : ((root.accented || CalendarStyle.isIris) ? 0 : 1)
        strokeColor: root.danger
            ? CalendarStyle.danger
            : (CalendarStyle.isAnsi && (root.accented || root.containsMouse) ? CalendarStyle.accent : CalendarStyle.plateEdge)

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Math.round(6 * root.d)

            MaterialSymbol {
                visible: root.icon.length > 0 && (!CalendarStyle.isAnsi || root.text.length === 0)
                text: root.icon
                iconSize: Math.round((root.compact ? 16 : 17) * root.d)
                color: root.danger ? CalendarStyle.danger : (root.accented ? CalendarStyle.inkOnAccentFill : CalendarStyle.text)
                RotationAnimator on rotation {
                    running: root.spinIcon
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                }
            }

            StyledText {
                visible: root.text.length > 0
                text: CalendarStyle.isAnsi ? `[ ${CalendarStyle.say(root.text)} ]` : root.text
                font.family: CalendarStyle.isAnsi ? CalendarStyle.fontMono : CalendarStyle.fontLabel
                font.pixelSize: root.compact ? CalendarStyle.typeMeta : CalendarStyle.typeLabel
                font.weight: CalendarStyle.weight(root.accented ? Font.DemiBold : Font.Medium)
                color: root.danger ? CalendarStyle.danger : (root.accented ? CalendarStyle.inkOnAccentFill : CalendarStyle.text)
            }
        }
    }
}
