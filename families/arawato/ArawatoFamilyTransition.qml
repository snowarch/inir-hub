pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.arawato.style

Item {
    id: root

    required property var overlay
    readonly property real blur: ArawatoStyle.lowPower ? 0.0 : 0.45
    readonly property real tint: 0.22
    readonly property color plate: ArawatoStyle.carbon
    property bool entered: false
    readonly property bool lit: !root.overlay._phase && root.entered

    anchors.fill: parent

    Timer {
        interval: 0
        running: true
        repeat: false
        onTriggered: root.entered = true
    }

    Rectangle {
        anchors.centerIn: parent
        width: 280
        height: 118
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.crimson
        opacity: root.lit ? 1.0 : 0.0

        Behavior on opacity {
            enabled: ArawatoStyle.animationsEnabled
            NumberAnimation { duration: ArawatoStyle.fastDuration; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent; anchors.margins: 3
            color: "transparent"; border.width: 1; border.color: ArawatoStyle.dim
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "aRaWaTo"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontDisplay
                font.pixelSize: Math.round(34 * ArawatoStyle.fontScale)
                font.letterSpacing: 4
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: root.lit ? 160 : 12
                height: 2
                color: ArawatoStyle.crimson
                Behavior on width {
                    enabled: ArawatoStyle.animationsEnabled
                    NumberAnimation { duration: ArawatoStyle.expandDuration; easing.type: Easing.OutCubic }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "┤ TUI SHELL // CHEVRON CORE ├"
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
            }
        }
    }
}
