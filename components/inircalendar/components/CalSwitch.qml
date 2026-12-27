pragma ComponentBehavior: Bound

import QtQuick
import "../state"

MouseArea {
    id: root

    property bool checked: false
    signal toggled(bool value)

    readonly property real d: CalendarStyle.density
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: Math.round(40 * root.d)
    implicitHeight: Math.round(22 * root.d)
    onClicked: root.toggled(!root.checked)

    // ANSi terminal switch idiom: [x] on, [ ] off
    Rectangle {
        visible: CalendarStyle.isAnsi
        anchors.fill: parent
        color: root.containsMouse ? CalendarStyle.fillHover : "transparent"

        Text {
            anchors.centerIn: parent
            text: root.checked ? "[x]" : "[ ]"
            textFormat: Text.PlainText
            color: root.checked ? CalendarStyle.accent : CalendarStyle.muted
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeMeta
            font.weight: root.checked ? Font.Bold : Font.Normal
            renderType: Text.NativeRendering
        }
    }

    Rectangle {
        visible: !CalendarStyle.isAnsi
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? CalendarStyle.accentFill : CalendarStyle.fillHover
        border.width: root.checked ? 0 : 1
        border.color: CalendarStyle.border

        Behavior on color {
            enabled: CalendarStyle.motionEnabled
            ColorAnimation { duration: CalendarStyle.feedbackDuration }
        }

        Rectangle {
            width: Math.round(16 * root.d)
            height: width
            radius: width / 2
            y: Math.round((parent.height - height) / 2)
            x: root.checked ? parent.width - width - Math.round(3 * root.d) : Math.round(3 * root.d)
            color: root.checked ? CalendarStyle.inkOnAccentFill : CalendarStyle.subtext

            Behavior on x {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: CalendarStyle.feedbackEasing }
            }
        }
    }
}
