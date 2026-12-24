import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// The gallery's one large card: the widget the hand is on. What it is at its head, the sizes it comes in at its foot, and
// between them the widget itself where this desktop has a picture of it, else its glyph in light, off the card's corner.
// One gives way to the next in place. It can be pulled onto the desktop from here as from its row.
AlbumPull {
    id: root

    property var entry: null
    property var pictureOf: key => ""

    modelData: root.entry
    pictureUrl: root.pictureOf(root.key)
    picture: plate
    enabled: root.entry !== null
    opacity: root.lifted ? 0.4 : 1
    Accessible.role: Accessible.Button
    Accessible.name: root.on ? Translation.tr("%1, on the desktop").arg(root.entry?.name ?? "") : Translation.tr("Add %1").arg(root.entry?.name ?? "")
    Accessible.onPressAction: root.taken(false)

    readonly property real pad: Math.round(14 * root.d)
    // The one shown, and the one it takes the place of.
    property bool second: false
    property var shownA: null
    property var shownB: null
    onEntryChanged: root.turn()
    onPictureUrlChanged: root.turn()
    Component.onCompleted: root.turn()
    function turn(): void {
        if (!root.entry) return
        const next = { key: root.key, name: root.entry.name, sizes: root.entry.sizes ?? "", glyph: root.entry.glyph || "widgets", url: root.pictureUrl }
        const now = root.second ? root.shownB : root.shownA
        if (now && now.key === next.key) { if (root.second) root.shownB = next; else root.shownA = next; return }
        if (root.second) root.shownA = next
        else root.shownB = next
        root.second = !root.second
    }

    ClippingRectangle {
        id: plate
        anchors.fill: parent
        radius: IrisStyle.radiusCard
        color: IrisTone.light ? IrisTone.ground : IrisTone.deep

        component Face: Item {
            id: face
            property var said: null
            property bool up: false
            readonly property bool pictured: String(face.said?.url ?? "").length > 0
            anchors.fill: parent
            opacity: face.up ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(180); easing.type: IrisStyle.feedbackEasing } }
            IrisLight {
                visible: !face.pictured
                anchors.fill: parent
                glyph: face.said?.glyph ?? ""
                centre: Qt.point(0.72, 0.62)
                reach: 1.12
                interactive: false
                awake: root.containsMouse
                tint: IrisTone.spark
                warmth: IrisTone.spark2
            }
            IrisImage {
                visible: face.pictured
                anchors.fill: parent
                anchors.margins: root.pad
                anchors.topMargin: root.pad + name.height + Math.round(6 * root.d)
                anchors.bottomMargin: root.pad + sizes.height + Math.round(6 * root.d)
                source: face.said?.url ?? ""
                decodeWidth: Math.round(root.width * 1.5)
                decodeHeight: Math.round(root.width * 1.5)
                fillMode: Image.PreserveAspectFit
            }
            IrisText {
                id: name
                x: root.pad
                y: root.pad - Math.round(2 * root.d)
                width: parent.width - 2 * root.pad - (state.visible ? state.width + Math.round(8 * root.d) : 0)
                text: face.said?.name ?? ""
                elide: Text.ElideRight
                color: IrisTone.ink
                font.pixelSize: IrisStyle.typeBody
                font.weight: IrisStyle.weight(Font.DemiBold)
            }
            IrisText {
                id: sizes
                x: root.pad
                y: parent.height - height - root.pad + Math.round(2 * root.d)
                width: parent.width - 2 * root.pad
                text: face.said?.sizes ?? ""
                elide: Text.ElideRight
                color: IrisTone.ink3
                font.pixelSize: IrisStyle.typeMeta
            }
        }
        Face { said: root.shownA; up: !root.second }
        Face { said: root.shownB; up: root.second }
        MaterialSymbol {
            id: state
            anchors.right: parent.right
            anchors.rightMargin: root.pad - Math.round(2 * root.d)
            y: root.pad - Math.round(3 * root.d)
            visible: root.on || root.containsMouse
            text: root.on ? root.containsMouse ? "center_focus_strong" : "check" : "add"
            iconSize: Math.round(18 * root.d)
            color: root.on ? IrisTone.spark : IrisTone.ink
        }
    }
    Rectangle {
        anchors.fill: plate
        radius: plate.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(IrisTone.ink, 0.1) // iris-literal: the card's edge
    }
}
