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
    readonly property var ansiGlyphMap: ({
        dock_to_right: "≡",
        chevron_left: "<",
        chevron_right: ">",
        bolt: "+",
        content_copy: "cp",
        sync: "r",
        keep: "pin",
        open_in_new: "win",
        pip_exit: "ovl",
        close: "x",
        visibility: "eye",
        visibility_off: "hid",
        tune: "cfg",
        add: "+",
        delete: "del",
        edit: "ed",
        search: "/",
        undo: "u",
        videocam: "cam",
        expand_more: "v",
        expand_less: "^"
    })
    readonly property string ansiTag: root.ansiGlyphMap[root.icon] ?? "*"

    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    implicitWidth: CalendarStyle.isAnsi
        ? Math.max(Math.round(root.size * root.d), ansiFace.implicitWidth + 10)
        : Math.round(root.size * root.d)
    implicitHeight: Math.round((CalendarStyle.isAnsi ? Math.min(root.size, 28) : root.size) * root.d)

    scale: pressed ? CalendarStyle.pressScale(0.95) : 1.0
    Behavior on scale {
        enabled: CalendarStyle.motionEnabled
        NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
    }

    CalSquircle {
        anchors.fill: parent
        radius: CalendarStyle.radiusButton
        strokeWidth: CalendarStyle.isAnsi && (root.containsMouse || root.active) ? 1 : 0
        strokeColor: root.danger ? CalendarStyle.danger : CalendarStyle.accent
        color: {
            if (root.danger) return root.containsMouse ? CalendarStyle.tintFillHover(CalendarStyle.danger) : CalendarStyle.tintFill(CalendarStyle.danger)
            if (root.active) return CalendarStyle.accentFill
            if (root.pressed) return CalendarStyle.fillActive
            if (root.containsMouse) return CalendarStyle.fillHover
            return "transparent"
        }

        Text {
            id: ansiFace
            visible: CalendarStyle.isAnsi
            anchors.centerIn: parent
            text: root.spinIcon ? "[…]" : `[${root.ansiTag}]`
            textFormat: Text.PlainText
            color: root.danger ? CalendarStyle.danger : (root.active ? CalendarStyle.inkOnAccentFill : (root.containsMouse ? CalendarStyle.text : CalendarStyle.subtext))
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            font.weight: root.active || root.containsMouse ? Font.Bold : Font.Normal
            renderType: Text.NativeRendering
        }

        MaterialSymbol {
            visible: !CalendarStyle.isAnsi
            anchors.centerIn: parent
            text: root.icon
            iconSize: Math.round(18 * root.d)
            color: root.danger ? CalendarStyle.danger : (root.active ? CalendarStyle.inkOnAccentFill : CalendarStyle.text)
            RotationAnimator on rotation {
                running: root.spinIcon && !CalendarStyle.isAnsi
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
