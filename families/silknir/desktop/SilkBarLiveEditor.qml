pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core
import "../bars/SilkSegmentRegistry.js" as Registry

// Live interactive bar & segment editor embedded inside SilkWidgetEdit's "Bars" tab.
// Lets the user toggle bars, switch silhouettes/alignment, enable/disable any of the 21 segments,
// and reorder them in real time with immediate persistence in SilkConfig.
Flickable {
    id: root

    property string activeBar: "top" // "top" | "bottom"

    readonly property string segKey: root.activeBar === "top" ? "topSegments" : "bottomSegments"
    readonly property string enableKey: root.activeBar === "top" ? "barTopEnabled" : "barBottomEnabled"
    readonly property string alignKey: root.activeBar === "top" ? "topBarAlign" : "bottomBarAlign"
    readonly property bool barOn: root.activeBar === "top" ? SilkConfig.barTopEnabled : SilkConfig.barBottomEnabled
    readonly property string barAlign: root.activeBar === "top" ? SilkConfig.topBarAlign : SilkConfig.bottomBarAlign
    readonly property var activeList: {
        void SilkConfig.revision
        return root.activeBar === "top" ? SilkConfig.topSegments : SilkConfig.bottomSegments
    }
    readonly property var allSpecs: Registry.allSpecs()

    function toggleSegment(id: string): void {
        const next = root.activeList.slice()
        const idx = next.indexOf(id)
        if (idx >= 0) next.splice(idx, 1)
        else next.push(id)
        SilkConfig.setValue(root.segKey, next)
    }

    function moveSegment(idx: int, delta: int): void {
        const target = idx + delta
        if (idx < 0 || target < 0 || idx >= root.activeList.length || target >= root.activeList.length)
            return
        const next = root.activeList.slice()
        const tmp = next[idx]
        next[idx] = next[target]
        next[target] = tmp
        SilkConfig.setValue(root.segKey, next)
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: barCol.implicitHeight + 10

    ColumnLayout {
        id: barCol
        width: root.width
        spacing: 8

        // Top / Bottom bar selector
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    { id: "top", label: Translation.tr("Top bar") },
                    { id: "bottom", label: Translation.tr("Bottom bar") }
                ]
                delegate: Rectangle {
                    id: bTab
                    required property var modelData
                    readonly property bool sel: root.activeBar === bTab.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 26
                    radius: SilkStyle.radiusChip
                    color: bTab.sel ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: bTab.sel ? SilkStyle.colorAmber : SilkStyle.colorThread
                    Text {
                        anchors.centerIn: parent
                        text: bTab.modelData.label
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        font.weight: bTab.sel ? Font.DemiBold : Font.Normal
                        color: bTab.sel ? SilkStyle.colorSilk : SilkStyle.colorBone
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.activeBar = bTab.modelData.id }
                }
            }
        }

        // Enable bar + Alignment row
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                implicitWidth: enTxt.implicitWidth + 16
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: root.barOn ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.barOn ? SilkStyle.colorAmber : SilkStyle.colorThread
                Text {
                    id: enTxt
                    anchors.centerIn: parent
                    text: root.barOn ? Translation.tr("Enabled") : Translation.tr("Hidden")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: root.barOn ? SilkStyle.colorSilk : SilkStyle.colorMute
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SilkConfig.setValue(root.enableKey, !root.barOn) }
            }

            Item { Layout.fillWidth: true }

            Repeater {
                model: [
                    { id: "start", label: Translation.tr("Start") },
                    { id: "center", label: Translation.tr("Center") },
                    { id: "end", label: Translation.tr("End") }
                ]
                delegate: Rectangle {
                    id: alChip
                    required property var modelData
                    readonly property bool sel: root.barAlign === alChip.modelData.id
                    implicitWidth: alTxt.implicitWidth + 10
                    implicitHeight: 24
                    radius: SilkStyle.radiusChip
                    color: alChip.sel ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: alChip.sel ? SilkStyle.colorAmber : SilkStyle.colorThread
                    Text { id: alTxt; anchors.centerIn: parent; text: alChip.modelData.label; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: alChip.sel ? SilkStyle.colorSilk : SilkStyle.colorMute }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SilkConfig.setValue(root.alignKey, alChip.modelData.id) }
                }
            }
        }

        // Ordered active strip (Left / Right reorder)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: ordCol.implicitHeight + 14
            radius: SilkStyle.radiusRow
            color: SilkStyle.colorVoid
            border.width: 1
            border.color: SilkStyle.colorThread

            ColumnLayout {
                id: ordCol
                anchors.fill: parent
                anchors.margins: 7
                spacing: 6

                Text {
                    text: root.activeList.length > 0
                        ? Translation.tr("Active order (◀ / ▶ to reorder)")
                        : Translation.tr("No active segments")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorAmber
                }

                Flow {
                    visible: root.activeList.length > 0
                    Layout.fillWidth: true
                    spacing: 5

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
                            implicitHeight: 24
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.fillQuiet
                            border.width: 1
                            border.color: SilkStyle.colorPanelBorder

                            Row {
                                id: ordRow
                                anchors.centerIn: parent
                                spacing: 3

                                Text {
                                    text: "chevron_left"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeMeta
                                    color: ordChip.canLeft ? SilkStyle.colorAmber : SilkStyle.colorMute
                                    opacity: ordChip.canLeft ? 1.0 : 0.35
                                    anchors.verticalCenter: parent.verticalCenter
                                    MouseArea { anchors.fill: parent; enabled: ordChip.canLeft; cursorShape: Qt.PointingHandCursor; onClicked: root.moveSegment(ordChip.index, -1) }
                                }

                                Text {
                                    text: Translation.tr(ordChip.spec ? ordChip.spec.label : ordChip.modelData)
                                    font.family: SilkStyle.fontBody
                                    font.pixelSize: SilkStyle.typeMicro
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
                                    MouseArea { anchors.fill: parent; enabled: ordChip.canRight; cursorShape: Qt.PointingHandCursor; onClicked: root.moveSegment(ordChip.index, 1) }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Toggleable segment catalog (all 21 segments)
        Text {
            text: Translation.tr("Toggle segments") + " (" + root.allSpecs.length + ")"
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            color: SilkStyle.colorMute
        }

        Flow {
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: root.allSpecs
                delegate: Rectangle {
                    id: catChip
                    required property var modelData
                    readonly property bool sel: root.activeList.includes(catChip.modelData.id)

                    implicitWidth: catRow.implicitWidth + 12
                    implicitHeight: 26
                    radius: SilkStyle.radiusChip
                    color: catChip.sel ? SilkStyle.fillActive : (catMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
                    border.width: 1
                    border.color: catChip.sel ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Row {
                        id: catRow
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: catChip.modelData.icon; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeFootnote; color: catChip.sel ? SilkStyle.colorAmber : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: Translation.tr(catChip.modelData.label); font.family: SilkStyle.fontBody; font.pixelSize: SilkStyle.typeMicro; color: catChip.sel ? SilkStyle.colorSilk : SilkStyle.colorBone; anchors.verticalCenter: parent.verticalCenter }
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
    }
}
