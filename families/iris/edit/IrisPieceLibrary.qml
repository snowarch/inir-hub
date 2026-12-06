pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.pieces
import qs.modules.iris.frame
import qs.modules.iris.settings

// Every piece iRiS can place, one tile each. A tile carries its own state: lit when the piece is on
// screen. Tap to add or take it away; carry it on screen to place it.
ColumnLayout {
    id: root

    readonly property real d: IrisStyle.density
    // With a bar across the edge the pieces are the bar's: a tap puts one at the end of the bar, or takes it off.
    readonly property bool barred: { Config.revision; return IrisOptions.islandZoned() }
    readonly property var extras: root.barred ? IrisPieces.barOwn.filter(piece => piece.id !== "island").concat(IrisPieces.extras)
        : IrisPieces.extras.filter(extra => !IrisFrame.announcements.includes(extra.id))
    property int targetZone: 2
    readonly property bool upright: ["left", "right"].includes(String(Config.options?.iris?.bar?.position ?? "top"))
    readonly property var zones: root.barred ? IrisOptions.barZones() : [[], [], []]
    readonly property var placed: [].concat(...root.zones)
    readonly property int onCount: {
        Config.revision
        return root.barred ? root.placed.filter(id => id !== "island" && id !== "|").length : root.extras.filter(extra => root.isOn(extra.id)).length
    }
    function isOn(id: string): bool {
        if (root.barred) return root.placed.some(instance => IrisPieces.barKind(instance) === id)
        return Config.options?.iris?.bubbles?.extras?.[id]?.enable ?? false
    }
    function toggle(id: string): void {
        if (root.barred) {
            if (IrisPieces.repeatable(id)) {
                const zones = IrisOptions.barZones()
                const placed = zones.reduce((all, zone) => all.concat(zone), [])
                zones[root.targetZone].push(IrisPieces.nextBarId(id, placed))
                IrisOptions.setBarZones(zones)
                return
            }
            const next = IrisOptions.barZones().map(zone => zone.filter(kind => kind !== id))
            if (!root.isOn(id)) next[root.targetZone].push(id)
            IrisOptions.setBarZones(next)
            return
        }
        Config.setNestedValue("iris.bubbles.extras." + id + ".enable", !root.isOn(id))
    }

    spacing: Math.round(10 * root.d)

    IrisText {
        Layout.fillWidth: true
        text: root.barred ? (root.onCount === 1 ? Translation.tr("1 piece on the bar. Tap one to add it or take it away; carry one along the bar to move it.")
                : Translation.tr("%1 pieces on the bar. Tap one to add it or take it away; carry one along the bar to move it.").arg(root.onCount))
            : root.onCount === 1 ? Translation.tr("1 piece on screen. Tap one to add it or take it away; carry it on screen to place it.")
            : Translation.tr("%1 pieces on screen. Tap one to add it or take it away; carry it on screen to place it.").arg(root.onCount)
        color: IrisStyle.textSecondary
        font.pixelSize: IrisStyle.typeMeta
        wrapMode: Text.WordWrap
    }

    IrisSegmented {
        Layout.fillWidth: true
        visible: root.barred
        options: (root.upright ? ["Top", "Middle", "Bottom"] : ["Left", "Centre", "Right"]).map((label, value) => ({ label: label, value: value }))
        current: root.targetZone
        accessibleName: Translation.tr("Zones")
        onPicked: value => root.targetZone = Number(value)
    }

    GridLayout {
        id: grid
        Layout.fillWidth: true
        readonly property real cell: Math.round(152 * root.d)
        columns: Math.max(1, Math.min(3, Math.floor((width + columnSpacing) / (grid.cell + columnSpacing))))
        columnSpacing: Math.round(8 * root.d)
        rowSpacing: Math.round(8 * root.d)

        Repeater {
            model: root.extras
            Item {
                id: tile
                required property var modelData
                readonly property bool on: { Config.revision; return root.isOn(tile.modelData.id) }
                readonly property bool repeatable: root.barred && IrisPieces.repeatable(tile.modelData.id)
                readonly property int copies: root.barred ? root.placed.filter(id => IrisPieces.barKind(id) === tile.modelData.id).length : 0
                readonly property bool ready: root.barred || IrisPieces.available(tile.modelData.id)
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(Math.round(60 * root.d), content.implicitHeight + Math.round(18 * root.d))
                opacity: tile.ready ? 1 : 0.55
                IrisPlate {
                    anchors.fill: parent
                    radius: IrisStyle.radiusTile
                    lit: tile.on
                    color: area.pressed ? IrisStyle.fillActive
                        : tile.on ? (area.containsMouse ? IrisStyle.tintFillHover(IrisStyle.accent) : IrisStyle.tintFill(IrisStyle.accent))
                        : area.containsMouse || area.activeFocus ? IrisStyle.fillHover : IrisStyle.fillQuiet
                    border.width: area.activeFocus ? 1 : 0
                    border.color: IrisStyle.accent
                    Behavior on color { ColorAnimation { duration: IrisStyle.feedbackDuration; easing.type: IrisStyle.feedbackEasing } }
                }
                RowLayout {
                    id: content
                    anchors.fill: parent
                    anchors.margins: Math.round(9 * root.d)
                    spacing: Math.round(8 * root.d)
                    IrisPlate {
                        Layout.preferredWidth: Math.round(32 * root.d)
                        Layout.preferredHeight: width
                        radius: IrisStyle.iconRadius(width)
                        color: tile.on ? IrisStyle.tintFillHover(IrisStyle.accent) : IrisStyle.fillQuiet
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: IrisPieces.listGlyph(tile.modelData.id)
                            fill: tile.on ? 1 : 0
                            iconSize: Math.round(19 * root.d)
                            color: tile.on ? IrisStyle.accent : IrisStyle.text
                        }
                    }
                    IrisText {
                        Layout.fillWidth: true
                        text: Translation.tr(tile.modelData.label) + (tile.repeatable && tile.copies > 0 ? " · " + tile.copies : "")
                        color: IrisStyle.text
                        font.pixelSize: IrisStyle.typeMeta
                        wrapMode: Text.WordWrap
                    }
                    MaterialSymbol {
                        visible: tile.ready
                        text: tile.repeatable || !tile.on ? "add" : "check"
                        iconSize: Math.round(15 * root.d)
                        color: tile.on ? IrisStyle.accent : IrisStyle.textTertiary
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: tile.ready
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: root.barred && IrisPieces.repeatable(tile.modelData.id) ? Accessible.Button : Accessible.CheckBox
                    Accessible.name: root.barred && IrisPieces.repeatable(tile.modelData.id) ? Translation.tr("Add %1").arg(Translation.tr(tile.modelData.label)) : Translation.tr(tile.modelData.label)
                    Accessible.checked: !tile.repeatable && tile.on
                    activeFocusOnTab: enabled
                    Keys.onReturnPressed: root.toggle(tile.modelData.id)
                    Keys.onSpacePressed: root.toggle(tile.modelData.id)
                    Accessible.onPressAction: root.toggle(tile.modelData.id)
                    onClicked: root.toggle(tile.modelData.id)
                }
            }
        }
    }
}
