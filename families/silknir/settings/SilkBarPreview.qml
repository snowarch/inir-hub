pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Lightweight live preview of SiLKNiR's 4 bar silhouettes (Capsules, Ribbon, Filigree, Hairline).
// Zero timers; uses the same SilkBarChrome and SilkStyle tokens as the real bars.
Rectangle {
    id: root

    readonly property var styles: [
        { id: "capsules", label: Translation.tr("Capsules") },
        { id: "ribbon", label: Translation.tr("Ribbon") },
        { id: "filigree", label: Translation.tr("Filigree") },
        { id: "hairline", label: Translation.tr("Hairline") }
    ]
    readonly property var demoItems: [
        { icon: "tune", label: Translation.tr("Utilities"), active: false },
        { icon: "notifications", label: "3", active: true },
        { icon: "schedule", label: "12:40", active: false }
    ]
    readonly property bool isCapsules: SilkConfig.barStyle === "capsules"

    Layout.fillWidth: true
    implicitHeight: previewCol.implicitHeight + 18
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: SilkConfig.isModified("barStyle") ? SilkStyle.colorAmber : SilkStyle.colorThread

    ColumnLayout {
        id: previewCol
        anchors.fill: parent
        anchors.margins: 9
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: Translation.tr("Live bar silhouette preview")
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeMeta
                font.weight: Font.DemiBold
                color: SilkStyle.colorSilk
            }

            Rectangle {
                visible: SilkConfig.isModified("barStyle")
                implicitWidth: rstLbl.implicitWidth + 10
                implicitHeight: 20
                radius: SilkStyle.radiusChip
                color: rstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorAmber

                Text {
                    id: rstLbl
                    anchors.centerIn: parent
                    text: Translation.tr("Reset")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorAmber
                }

                MouseArea {
                    id: rstMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SilkConfig.resetKey("barStyle")
                }
            }
        }

        // Preview stage
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 54
            radius: SilkStyle.radiusChip
            color: SilkStyle.colorVoid
            border.width: 1
            border.color: SilkStyle.colorThread
            clip: true

            Item {
                id: stageFrame
                anchors.centerIn: parent
                width: demoRow.implicitWidth + (root.isCapsules ? 0 : 14)
                height: 32

                SilkBarChrome {
                    anchors.fill: parent
                    edge: "top"
                    styleMode: SilkConfig.barStyle
                    active: true
                }

                Row {
                    id: demoRow
                    anchors.centerIn: parent
                    spacing: root.isCapsules ? 12 : 6

                    Repeater {
                        model: root.demoItems
                        delegate: Rectangle {
                            id: chip
                            required property var modelData
                            required property int index

                            implicitWidth: chipRow.implicitWidth + 16
                            implicitHeight: 26
                            radius: root.isCapsules ? 13 : SilkStyle.radiusChip
                            color: root.isCapsules
                                ? SilkStyle.colorPanelDefault
                                : (chip.modelData.active ? SilkStyle.fillActive : "transparent")
                            border.width: root.isCapsules ? 1 : (chip.modelData.active ? 1 : 0)
                            border.color: chip.modelData.active ? SilkStyle.colorAmber : SilkStyle.colorPanelBorder

                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    text: chip.modelData.icon
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeMeta
                                    color: chip.modelData.active ? SilkStyle.colorAmber : SilkStyle.colorBone
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: chip.modelData.label
                                    font.family: SilkStyle.fontMono
                                    font.pixelSize: SilkStyle.typeMicro
                                    color: chip.modelData.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }
            }
        }

        // Silhouette selector pills
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.styles
                delegate: Rectangle {
                    id: stChip
                    required property var modelData
                    readonly property bool sel: SilkConfig.barStyle === stChip.modelData.id

                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: SilkStyle.radiusChip
                    color: stChip.sel
                        ? SilkStyle.fillActive
                        : (stMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                    border.width: 1
                    border.color: stChip.sel ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Text {
                        anchors.centerIn: parent
                        text: stChip.modelData.label
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        font.weight: stChip.sel ? Font.DemiBold : Font.Normal
                        color: stChip.sel ? SilkStyle.colorAmber : SilkStyle.colorBone
                    }

                    MouseArea {
                        id: stMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: SilkConfig.setBarStyle(stChip.modelData.id)
                    }
                }
            }
        }
    }
}
