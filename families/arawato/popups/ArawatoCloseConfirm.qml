pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

FocusScope {
    id: root

    required property var targetWindow
    signal confirm()
    signal cancel()

    readonly property string winTitle: String(root.targetWindow?.title || root.targetWindow?.app_id || root.targetWindow?.appId || Translation.tr("Active Window"))
    readonly property string winApp: String(root.targetWindow?.app_id || root.targetWindow?.appId || "")

    property real reveal: 1.0
    NumberAnimation {
        id: openAnim
        target: root
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }
    Component.onCompleted: {
        if (ArawatoStyle.panelTransitionsEnabled) {
            root.reveal = 0.0
            openAnim.start()
        } else {
            root.reveal = 1.0
        }
    }

    anchors.fill: parent
    focus: true

    Keys.onEscapePressed: event => { root.cancel(); event.accepted = true }
    Keys.onReturnPressed: event => { root.confirm(); event.accepted = true }
    Keys.onEnterPressed: event => { root.confirm(); event.accepted = true }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.62 * root.reveal)
        MouseArea { anchors.fill: parent; onClicked: root.cancel() }
    }

    Rectangle {
        id: dialogBox
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 32)
        height: dlgCol.implicitHeight + 24
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.crimson
        opacity: root.reveal
        transform: Translate {
            y: (1.0 - root.reveal) * -7
        }

        Rectangle {
            visible: ArawatoStyle.doubleBorder
            anchors.fill: parent; anchors.margins: 3
            color: "transparent"; border.width: 1; border.color: ArawatoStyle.dim
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: dlgCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: "┤ " + Translation.tr("CONFIRM WINDOW CLOSE") + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textUi
                font.bold: true
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: infoCol.implicitHeight + 12
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                ColumnLayout {
                    id: infoCol
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: root.winTitle
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textUi
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: root.winApp.length > 0 && root.winApp !== root.winTitle
                        Layout.fillWidth: true
                        text: "[" + root.winApp + "]"
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        elide: Text.ElideRight
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: cMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.dim
                    Text {
                        anchors.centerIn: parent
                        text: Translation.tr("[CANCEL · ESC]")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }
                    MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cancel() }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: okMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphiteActive
                    border.width: 1
                    border.color: ArawatoStyle.crimson
                    Text {
                        anchors.centerIn: parent
                        text: Translation.tr("[CLOSE · ↵]")
                        color: okMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }
                    MouseArea { id: okMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.confirm() }
                }
            }
        }
    }
}
