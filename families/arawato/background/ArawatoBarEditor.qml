pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.state
import "../bar/SegmentRegistry.js" as SegmentRegistry

// Live TUI chevron bar segment editor embedded in Edit Mode drawer.
ColumnLayout {
    id: root

    property string targetBar: "top" // "top" | "bottom"

    readonly property var barCfg: {
        void ArawatoConfig.revision
        return root.targetBar === "top" ? ArawatoStyle.cfg?.bars?.top : ArawatoStyle.cfg?.bars?.bottom
    }
    readonly property bool barEnabled: Boolean(root.barCfg?.enabled ?? true)
    readonly property string barEdge: String(root.barCfg?.edge ?? root.targetBar)
    readonly property string barAlign: String(root.barCfg?.align ?? (root.targetBar === "top" ? "end" : "start"))
    readonly property var activeSegments: {
        void ArawatoConfig.revision
        return Array.from(root.barCfg?.segments ?? [])
    }
    readonly property var availableSegments: {
        const cur = root.activeSegments
        return Object.keys(SegmentRegistry.SEGMENTS).filter(id => !cur.includes(id))
    }

    function _saveSegments(nextList: var): void {
        ArawatoConfig.setValue("bars." + root.targetBar + ".segments", nextList)
    }

    function moveSegment(idx: int, delta: int): void {
        const list = root.activeSegments.slice()
        const to = idx + delta
        if (idx < 0 || idx >= list.length || to < 0 || to >= list.length) return
        const tmp = list[idx]
        list[idx] = list[to]
        list[to] = tmp
        root._saveSegments(list)
    }

    function removeSegment(id: string): void {
        const list = root.activeSegments.filter(x => x !== id)
        root._saveSegments(list)
    }

    function addSegment(id: string): void {
        if (root.activeSegments.includes(id)) return
        const list = root.activeSegments.slice()
        list.push(id)
        root._saveSegments(list)
    }

    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: [{ id: "top", lbl: "TOP BAR" }, { id: "bottom", lbl: "BOTTOM BAR" }]
            delegate: Rectangle {
                required property var modelData
                readonly property bool sel: root.targetBar === modelData.id
                Layout.fillWidth: true
                implicitHeight: 24
                color: sel ? ArawatoStyle.crimson : ArawatoStyle.carbon
                border.width: 1
                border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                Text {
                    anchors.centerIn: parent
                    text: "[" + modelData.lbl + "]"
                    color: sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textMicro
                    font.bold: sel
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.targetBar = modelData.id }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        WidgetMiniChip {
            label: root.barEnabled ? "BAR:ON" : "BAR:OFF"
            active: root.barEnabled
            onClicked: ArawatoConfig.setValue("bars." + root.targetBar + ".enabled", !root.barEnabled)
        }
        WidgetMiniChip {
            label: "EDGE:" + root.barEdge.toUpperCase()
            active: true
            onClicked: ArawatoConfig.setValue("bars." + root.targetBar + ".edge", root.barEdge === "top" ? "bottom" : "top")
        }
        WidgetMiniChip {
            label: "ALN:" + root.barAlign.toUpperCase()
            active: true
            onClicked: {
                const order = ["start", "center", "end"]
                const next = order[(order.indexOf(root.barAlign) + 1) % order.length]
                ArawatoConfig.setValue("bars." + root.targetBar + ".align", next)
            }
        }
    }

    Text {
        text: "┤ " + Translation.tr("ACTIVE SEGMENTS (REORDER)") + " ├"
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textMicro
        font.bold: true
    }

    ListView {
        id: activeList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 140
        clip: true
        spacing: 3
        model: root.activeSegments

        delegate: Rectangle {
            id: segRow
            required property string modelData
            required property int index
            readonly property var spec: SegmentRegistry.entryFor(modelData)
            readonly property bool isCollapsed: {
                void ArawatoConfig.revision
                return ArawatoState.isSegmentCollapsed(modelData)
            }

            width: activeList.width
            height: 28
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.dim

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: (segRow.spec.glyph ? (segRow.spec.glyph + " ") : "") + segRow.spec.label
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    elide: Text.ElideRight
                }
                WidgetMiniChip {
                    visible: segRow.modelData !== "dock"
                    label: segRow.isCollapsed ? "MINI" : "FULL"
                    active: !segRow.isCollapsed
                    onClicked: ArawatoState.toggleSegmentCollapsed(segRow.modelData)
                }
                WidgetMiniChip { label: "◀"; onClicked: root.moveSegment(segRow.index, -1) }
                WidgetMiniChip { label: "▶"; onClicked: root.moveSegment(segRow.index, 1) }
                WidgetMiniChip { label: "×"; danger: true; onClicked: root.removeSegment(segRow.modelData) }
            }
        }
    }

    Text {
        visible: root.availableSegments.length > 0
        text: "┤ " + Translation.tr("ADD SEGMENTS") + " ├"
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textMicro
        font.bold: true
    }

    Flow {
        visible: root.availableSegments.length > 0
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: root.availableSegments
            delegate: WidgetMiniChip {
                required property string modelData
                label: "+ " + SegmentRegistry.entryFor(modelData).label
                onClicked: root.addSegment(modelData)
            }
        }
    }
}
