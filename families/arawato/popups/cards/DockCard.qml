pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import QtQuick.Layouts
import qs.modules.arawato.style
import qs.modules.arawato.state

ColumnLayout {
    spacing: 6
    readonly property var winList: ArawatoState.windows

    Text {
        visible: winList.length === 0
        text: Translation.tr("No active windows in session")
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }

    Repeater {
        model: winList
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            height: 26
            color: wMa.containsMouse ? ArawatoStyle.crimson : "transparent"
            border.width: 1
            border.color: Boolean(modelData?.focused) ? ArawatoStyle.crimson : ArawatoStyle.crimsonDim

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 8
                text: (Boolean(modelData?.focused) ? "▸ " : "  ") + String(modelData?.title ?? modelData?.appId ?? "window")
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                elide: Text.ElideRight
            }
            MouseArea {
                id: wMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ArawatoState.focusWindow(modelData)
                    ArawatoState.closePopups()
                }
            }
        }
    }
}
