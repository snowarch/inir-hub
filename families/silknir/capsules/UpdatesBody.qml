pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded Updates capsule body: pending package count, refresh and inir update launcher.
Item {
    id: root
    property var targetScreen: null

    readonly property int pending: Updates.available ? Number(Updates.count ?? 0) : 0

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusCol.implicitHeight + 16
            radius: SilkStyle.radiusRow
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: Updates.updateAdvised ? SilkStyle.colorAmber : SilkStyle.colorThread

            ColumnLayout {
                id: statusCol
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: !Updates.available
                        ? Translation.tr("Package checker unavailable on this system.")
                        : (root.pending > 0
                            ? (root.pending + " " + Translation.tr("updates pending"))
                            : Translation.tr("System is up to date."))
                    wrapMode: Text.WordWrap
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMeta
                    font.weight: root.pending > 0 ? Font.DemiBold : Font.Normal
                    color: root.pending > 0 ? SilkStyle.colorSilk : SilkStyle.colorMoss
                }

                Text {
                    visible: Updates.available && Updates.updateAdvised
                    Layout.fillWidth: true
                    text: Translation.tr("Updates recommended")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorAmber
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: SilkStyle.radiusChip
                color: chkMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: Translation.tr("Check now")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    id: chkMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Updates.refresh()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: SilkStyle.radiusChip
                color: updMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorAmber

                Text {
                    anchors.centerIn: parent
                    text: Translation.tr("Update iNiR")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    font.weight: Font.DemiBold
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    id: updMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        SilkState.closeAll()
                        Quickshell.execDetached(["inir", "update"])
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
