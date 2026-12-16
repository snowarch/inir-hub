pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Rectangle {
    id: root

    implicitHeight: teleCol.implicitHeight + 12
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.crimsonDim

    function asciiBar(ratio: real, len: int): string {
        const r = Math.max(0, Math.min(1, Number.isFinite(ratio) ? ratio : 0))
        const filled = Math.round(r * len)
        return "[" + "|".repeat(filled) + ".".repeat(Math.max(0, len - filled)) + "]"
    }

    ColumnLayout {
        id: teleCol
        anchors.fill: parent
        anchors.margins: 6
        spacing: 3

        Text {
            text: "┤ " + Translation.tr("SYSTEM TELEMETRY") + " ├"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        Text {
            Layout.fillWidth: true
            readonly property real val: ResourceUsage.cpuUsage ?? 0
            text: "CPU " + root.asciiBar(val, 12) + " " + Math.round(val * 100) + "%"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        Text {
            Layout.fillWidth: true
            readonly property real val: ResourceUsage.memoryUsedPercentage ?? 0
            text: "RAM " + root.asciiBar(val, 12) + " " + Math.round(val * 100) + "%"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        Text {
            visible: Battery.available
            Layout.fillWidth: true
            readonly property real val: Battery.percentage ?? 0
            text: (Battery.isCharging ? "BT+ " : "BAT ") + root.asciiBar(val, 12) + " " + Math.round(val * 100) + "%"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            spacing: 4

            Repeater {
                model: [
                    { label: Translation.tr("[TERM]"), cmd: ["inir", "terminal"] },
                    { label: Translation.tr("[CONF]"), action: "settings" },
                    { label: Translation.tr("[EXIT]"), cmd: ["inir", "ipc", "call", "session", "toggle"] }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: qMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphite
                    border.width: 1
                    border.color: qMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }

                    MouseArea {
                        id: qMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            GlobalStates.overviewOpen = false
                            if (modelData.action === "settings") {
                                GlobalStates.openSettings()
                            } else {
                                Quickshell.execDetached(modelData.cmd)
                            }
                        }
                    }
                }
            }
        }
    }
}
