pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: root

    property var selectedEntry: null
    property bool entryRunning: false

    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.crimsonDim

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 6
        spacing: 4

        Text {
            text: "┤ " + Translation.tr("SELECTION PREVIEW") + " ├"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                id: iconBox
                width: 36
                height: 36
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: ArawatoStyle.crimsonDim

                readonly property bool isEmoji: root.selectedEntry?.kind === "emoji"
                readonly property string prevIcon: isEmoji ? "" : AppSearch.getIconSource(
                    root.selectedEntry?.icon || root.selectedEntry?.id,
                    "application-x-executable"
                )

                Text {
                    anchors.centerIn: parent
                    visible: iconBox.isEmoji
                    text: String(root.selectedEntry?.emojiChar ?? "")
                    font.pixelSize: ArawatoStyle.textUi
                }

                Image {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    source: iconBox.prevIcon
                    sourceSize.width: 44
                    sourceSize.height: 44
                    asynchronous: true
                    visible: !iconBox.isEmoji && iconBox.prevIcon.length > 0 && status !== Image.Error
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.selectedEntry?.kind === "emoji"
                        ? String(root.selectedEntry?.name ?? "")
                        : AppSearch.cleanAppName(root.selectedEntry?.name ?? "NO SELECTION")
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textUi
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: String(root.selectedEntry?.comment || root.selectedEntry?.genericName || "Desktop item")
                    color: ArawatoStyle.mute
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    elide: Text.ElideRight
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: Translation.tr("Target") + ": " + String(root.selectedEntry?.execString || root.selectedEntry?.id || "---")
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: Translation.tr("State") + ": " + (
                root.selectedEntry?.kind === "clipboard" ? "[CLIPBOARD]" :
                root.selectedEntry?.kind === "emoji" ? "[EMOJI]" :
                root.selectedEntry?.kind === "web" ? "[WEB URL]" :
                (root.entryRunning ? Translation.tr("[RUNNING]") : Translation.tr("[READY]"))
            )
            color: root.entryRunning ? ArawatoStyle.ok : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 28
            color: ArawatoStyle.graphite
            border.width: 1
            border.color: ArawatoStyle.dim
            clip: true

            Text {
                anchors.fill: parent
                anchors.margins: 6
                text: root.selectedEntry?.kind === "clipboard"
                    ? String(root.selectedEntry?.name ?? "")
                    : ("> " + String(root.selectedEntry?.execString || root.selectedEntry?.id || "idle"))
                color: root.selectedEntry?.kind === "clipboard" ? ArawatoStyle.bone : ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideRight
            }
        }
    }
}
