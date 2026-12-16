pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: root

    required property string activeMode
    required property var results
    required property int selectedIndex

    signal indexSelected(int idx)
    signal indexActivated(int idx)

    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.crimsonDim

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 4

        Text {
            text: {
                if (root.activeMode === "clipboard") return "┤ " + Translation.tr("CLIPBOARD HISTORY") + " ├"
                if (root.activeMode === "emoji") return "┤ " + Translation.tr("EMOJI PICKER") + " ├"
                if (root.activeMode === "web") return "┤ " + Translation.tr("WEB SEARCH") + " ├"
                return "┤ " + Translation.tr("APPS & COMMANDS") + " ├"
            }
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: root.results
            currentIndex: root.selectedIndex

            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool isSel: index === root.selectedIndex
                readonly property bool isEmoji: modelData?.kind === "emoji"
                readonly property string iconSrc: isEmoji ? "" : AppSearch.getIconSource(modelData?.icon || modelData?.id, "application-x-executable")
                readonly property string numTag: "[" + String(index + 1).padStart(2, "0") + "]"

                width: appList.width
                height: 25
                color: isSel ? ArawatoStyle.graphiteActive : (itemMa.containsMouse ? ArawatoStyle.graphiteHover : "transparent")
                border.width: isSel ? 1 : 0
                border.color: ArawatoStyle.crimson

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        text: (isSel ? "▸ " : "  ") + numTag
                        color: isSel ? ArawatoStyle.crimson : ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }

                    Image {
                        visible: !isEmoji && iconSrc.length > 0 && status !== Image.Error
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: iconSrc
                        sourceSize.width: 32
                        sourceSize.height: 32
                        asynchronous: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: isEmoji ? String(modelData?.name ?? "") : AppSearch.cleanAppName(modelData?.name ?? "")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: isSel
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: itemMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.indexSelected(index)
                    onClicked: root.indexActivated(index)
                }
            }
        }
    }
}
