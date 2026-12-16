pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.shapes
import "../shapes/ShapeGeometry.js" as Geom

Rectangle {
    id: root

    readonly property var demoShapes: [
        { id: "chevron", label: "CHEVRON" },
        { id: "round", label: "ROUND" },
        { id: "puzzle", label: "PUZZLE" },
        { id: "step", label: "STEP" },
        { id: "link", label: "LINK" },
        { id: "square", label: "SQUARE" }
    ]
    readonly property var demoSegments: [
        { label: "APPS", active: false },
        { label: "WS 01", active: true },
        { label: "MENU", active: false }
    ]
    readonly property bool isLink: ArawatoStyle.shapeMode === "link"
    readonly property int linkSpan: Math.max(14, ArawatoStyle.notch + 4)

    Layout.fillWidth: true
    implicitHeight: previewCol.implicitHeight + 16
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.crimsonDim

    ColumnLayout {
        id: previewCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text {
                Layout.fillWidth: true
                text: "┤ " + Translation.tr("LIVE BAR INTERLOCK PREVIEW") + " // " + ArawatoStyle.shapeMode.toUpperCase() + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }
            Text {
                text: ArawatoStyle.panelStyle.toUpperCase() + " · " + ArawatoStyle.themeMode.toUpperCase()
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(46, ArawatoStyle.barHeight + 14)
            color: ArawatoStyle.graphite
            border.width: 1
            border.color: ArawatoStyle.dim

            Row {
                anchors.centerIn: parent
                spacing: Geom.interlockSpacing(ArawatoStyle.shapeMode, ArawatoStyle.notch, ArawatoStyle.overlap, ArawatoStyle.barHeight)

                Repeater {
                    model: root.demoSegments
                    delegate: Item {
                        id: seg
                        required property var modelData
                        required property int index
                        implicitWidth: 108
                        implicitHeight: ArawatoStyle.barHeight
                        z: modelData.active ? 5 : 1

                        ChevronShape {
                            anchors.fill: parent
                            shapeMode: ArawatoStyle.shapeMode
                            pointSide: "right"
                            flatStart: seg.index === 0
                            flatEnd: false
                            active: seg.modelData.active
                        }

                        Text {
                            anchors.centerIn: parent
                            text: seg.modelData.label
                            color: seg.modelData.active ? ArawatoStyle.crimson : ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            font.bold: seg.modelData.active
                        }

                        Item {
                            visible: root.isLink && seg.index < root.demoSegments.length - 1
                            x: seg.width - 3
                            y: Math.round(seg.height * 0.5) - 3
                            width: root.linkSpan + 6
                            height: 6
                            z: 10
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 3; anchors.rightMargin: 3; height: 1; color: ArawatoStyle.crimson }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; width: 6; height: 6; color: ArawatoStyle.crimson }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; width: 6; height: 6; color: ArawatoStyle.bone; border.width: 1; border.color: ArawatoStyle.dim }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: root.demoShapes
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool sel: ArawatoStyle.shapeMode === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: sel ? ArawatoStyle.crimson : (shMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite)
                    border.width: 1
                    border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textMicro
                        font.bold: sel
                    }
                    MouseArea {
                        id: shMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ArawatoStyle.setConfigValue("look.shape", modelData.id)
                    }
                }
            }
        }
    }
}
