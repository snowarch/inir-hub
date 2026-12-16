pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.arawato.style

ColumnLayout {
    id: root
    spacing: 7

    readonly property int pending: Updates.available ? Number(Updates.count ?? 0) : 0

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: upCol.implicitHeight + 14
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: Updates.updateAdvised ? ArawatoStyle.crimson : ArawatoStyle.dim

        ColumnLayout {
            id: upCol
            anchors.fill: parent
            anchors.margins: 7
            spacing: 5

            Text {
                text: "┤ " + Translation.tr("SYSTEM PACKAGES") + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                text: !Updates.available
                    ? Translation.tr("Package checker unavailable on this system.")
                    : (root.pending > 0
                        ? (root.pending + " " + Translation.tr("updates pending"))
                        : Translation.tr("System is up to date."))
                color: root.pending > 0 ? ArawatoStyle.bone : ArawatoStyle.ok
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[CHECK NOW]"); onClicked: Updates.refresh() }
                MainMenuBtn {
                    Layout.fillWidth: true
                    label: Translation.tr("[INIR UPDATE]")
                    accent: true
                    onClicked: Quickshell.execDetached(["inir", "update"])
                }
            }
        }
    }
}
