pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core
import "../bars/SilkSegmentRegistry.js" as Registry

// Selectable chip grid + ordered active list with Left/Right reorder controls and per-bar Reset.
Rectangle {
    id: root

    required property string configKey // "topSegments" | "bottomSegments"
    required property string title
    property string subtitle: ""

    readonly property var allSpecs: Registry.allSpecs()
    readonly property var activeList: {
        void SilkConfig.revision
        return root.configKey === "topSegments" ? SilkConfig.topSegments : SilkConfig.bottomSegments
    }
    readonly property bool modified: {
        void SilkConfig.revision
        return SilkConfig.isModified(root.configKey)
    }

    function hasSegment(id: string): bool {
        return root.activeList.includes(id)
    }

    function toggleSegment(id: string): void {
        const next = root.activeList.slice()
        const idx = next.indexOf(id)
        if (idx >= 0) next.splice(idx, 1)
        else next.push(id)
        SilkConfig.setValue(root.configKey, next)
    }

    function moveSegment(idx: int, delta: int): void {
        const target = idx + delta
        if (idx < 0 || target < 0 || idx >= root.activeList.length || target >= root.activeList.length)
            return
        const next = root.activeList.slice()
        const tmp = next[idx]
        next[idx] = next[target]
        next[target] = tmp
        SilkConfig.setValue(root.configKey, next)
    }

    Layout.fillWidth: true
    implicitHeight: pickerCol.implicitHeight + 18
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: root.modified ? SilkStyle.colorAmber : SilkStyle.colorThread

    ColumnLayout {
        id: pickerCol
        anchors.fill: parent
        anchors.margins: 9
        spacing: 8

        // Header + Reset button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.title
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeLabel
                    font.weight: Font.Medium
                    color: SilkStyle.colorSilk
                }

                Text {
                    visible: root.subtitle.length > 0
                    Layout.fillWidth: true
                    text: root.subtitle
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                    wrapMode: Text.WordWrap
                }
            }

            Rectangle {
                visible: root.modified
                implicitWidth: rstRow.implicitWidth + 12
                implicitHeight: 22
                radius: SilkStyle.radiusChip
                color: rstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorAmber

                RowLayout {
                    id: rstRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "restart_alt"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorAmber
                    }

                    Text {
                        text: Translation.tr("Reset")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorAmber
                    }
                }

                MouseArea {
                    id: rstMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SilkConfig.resetKey(root.configKey)
                }
            }
        }

        // Toggleable catalog chip grid
        Flow {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.allSpecs
                delegate: Rectangle {
                    id: catChip
                    required property var modelData
                    readonly property bool selected: root.hasSegment(catChip.modelData.id)

                    implicitWidth: catRow.implicitWidth + 14
                    implicitHeight: 26
                    radius: SilkStyle.radiusChip
                    color: catChip.selected
                        ? SilkStyle.fillActive
                        : (catMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                    border.width: 1
                    border.color: catChip.selected ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Row {
                        id: catRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: catChip.modelData.icon
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: catChip.selected ? SilkStyle.colorAmber : SilkStyle.colorMute
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: Translation.tr(catChip.modelData.label)
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: catChip.selected ? SilkStyle.colorSilk : SilkStyle.colorBone
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: catMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleSegment(catChip.modelData.id)
                    }
                }
            }
        }

        // Ordered active strip with left/right controls
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: orderCol.implicitHeight + 12
            radius: SilkStyle.radiusChip
            color: SilkStyle.colorVoid
            border.width: 1
            border.color: SilkStyle.colorThread

            ColumnLayout {
                id: orderCol
                anchors.fill: parent
                anchors.margins: 6
                spacing: 6

                Text {
                    text: root.activeList.length > 0
                        ? Translation.tr("Active order (use arrows to reorder)")
                        : Translation.tr("No active segments on this bar")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }

                Flow {
                    visible: root.activeList.length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.activeList
                        delegate: Rectangle {
                            id: ordChip
                            required property string modelData
                            required property int index

                            readonly property var spec: Registry.entryFor(ordChip.modelData)
                            readonly property bool canLeft: ordChip.index > 0
                            readonly property bool canRight: ordChip.index < root.activeList.length - 1

                            implicitWidth: ordRow.implicitWidth + 10
                            implicitHeight: 26
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.fillQuiet
                            border.width: 1
                            border.color: SilkStyle.colorPanelBorder

                            Row {
                                id: ordRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: "chevron_left"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeMeta
                                    color: ordChip.canLeft ? SilkStyle.colorAmber : SilkStyle.colorMute
                                    opacity: ordChip.canLeft ? 1.0 : 0.35
                                    anchors.verticalCenter: parent.verticalCenter

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: ordChip.canLeft
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.moveSegment(ordChip.index, -1)
                                    }
                                }

                                Text {
                                    text: Translation.tr(ordChip.spec ? ordChip.spec.label : ordChip.modelData)
                                    font.family: SilkStyle.fontBody
                                    font.pixelSize: SilkStyle.typeFootnote
                                    color: SilkStyle.colorSilk
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: "chevron_right"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeMeta
                                    color: ordChip.canRight ? SilkStyle.colorAmber : SilkStyle.colorMute
                                    opacity: ordChip.canRight ? 1.0 : 0.35
                                    anchors.verticalCenter: parent.verticalCenter

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: ordChip.canRight
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.moveSegment(ordChip.index, 1)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
