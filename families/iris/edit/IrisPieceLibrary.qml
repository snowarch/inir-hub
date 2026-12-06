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
    // With a bar across the edge the pieces are the bar's: a tap puts one in the chosen zone, or takes it off.
    readonly property bool barred: { Config.revision; return IrisOptions.islandZoned() }
    readonly property var extras: root.barred ? IrisPieces.barOwn.filter(piece => piece.id !== "island").concat(IrisPieces.extras)
        : IrisPieces.extras.filter(extra => !IrisFrame.announcements.includes(extra.id))
    property int targetZone: 2
    readonly property bool upright: ["left", "right"].includes(String(Config.options?.iris?.bar?.position ?? "top"))
    readonly property int onCount: {
        Config.revision
        return root.barred ? [].concat(...IrisOptions.barZones()).filter(id => id !== "island" && id !== "|").length : root.extras.filter(extra => root.isOn(extra.id)).length
    }
    function isOn(id: string): bool {
        if (root.barred) return IrisOptions.barZones().some(zone => zone.some(kind => IrisPieces.barKind(kind) === id))
        return Config.options?.iris?.bubbles?.extras?.[id]?.enable ?? false
    }
    function toggle(id: string): void {
        if (root.barred) {
            if (IrisPieces.repeatable(id) || !root.isOn(id)) IrisOptions.addBarPiece(id, root.targetZone)
            else IrisOptions.moveBarPiece(id, -1, "")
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
        readonly property real cell: Math.round(70 * root.d)
        columns: Math.max(4, Math.floor((width + columnSpacing) / (grid.cell + columnSpacing)))
        columnSpacing: Math.round(4 * root.d)
        rowSpacing: Math.round(8 * root.d)

        Repeater {
            model: root.extras
            Item {
                id: tile
                required property var modelData
                readonly property bool on: { Config.revision; return root.isOn(tile.modelData.id) }
                readonly property bool repeat: root.barred && IrisPieces.repeatable(tile.modelData.id)
                readonly property int copies: root.barred ? [].concat(...IrisOptions.barZones()).filter(id => IrisPieces.barKind(id) === tile.modelData.id).length : 0
                readonly property bool ready: root.barred || IrisPieces.available(tile.modelData.id)
                Layout.fillWidth: true
                Layout.preferredHeight: face.height + name.implicitHeight + Math.round(6 * root.d)
                opacity: tile.ready ? 1 : 0.45

                Rectangle {
                    id: face
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.round(42 * root.d)
                    height: width
                    radius: IrisStyle.iconRadius(width)
                    color: tile.on ? IrisStyle.tintFill(IrisStyle.accent)
                        : area.containsMouse ? IrisStyle.fillHover : IrisStyle.fillQuiet
                    scale: area.pressed ? IrisStyle.pressScale(0.9) : area.containsMouse ? 1.04 : 1
                    Behavior on color { ColorAnimation { duration: IrisStyle.feedbackDuration; easing.type: IrisStyle.feedbackEasing } }
                    Behavior on scale { NumberAnimation { duration: IrisStyle.feedbackDuration; easing.type: IrisStyle.feedbackEasing } }
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: IrisPieces.listGlyph(tile.modelData.id)
                        fill: tile.on ? 1 : 0
                        iconSize: Math.round(20 * root.d)
                        color: tile.on ? IrisStyle.accent : IrisStyle.text
                    }
                }
                IrisText {
                    id: name
                    anchors.top: face.bottom
                    anchors.topMargin: Math.round(5 * root.d)
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr(tile.modelData.label) + (tile.repeat && tile.copies > 0 ? " · " + tile.copies : "")
                    color: tile.on ? IrisStyle.text : IrisStyle.muted
                    font.pixelSize: IrisStyle.typeFootnote
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: tile.ready
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: root.barred && IrisPieces.repeatable(tile.modelData.id) ? Accessible.Button : Accessible.CheckBox
                    Accessible.name: root.barred && IrisPieces.repeatable(tile.modelData.id) ? Translation.tr("Add %1").arg(Translation.tr(tile.modelData.label)) : Translation.tr(tile.modelData.label)
                    Accessible.checked: !tile.repeat && tile.on
                    onClicked: root.toggle(tile.modelData.id)
                }
            }
        }
    }
}
