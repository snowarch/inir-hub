pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.iris.style
import qs.modules.iris.components

// A look on its own desktop, drawn small: the person's wallpaper, the Island, a widget and the Dock in that look's
// surface, corners, colours and faces, placed as the look places them. Everything comes from IrisThemes.swatch.
ClippingRectangle {
    id: root
    required property var look
    // Album refuses glass and keeps its accent for what is live, so its desktop is drawn on its own paper and ink.
    readonly property var seen: IrisDesign.album && root.look.design === "album" ? Object.assign({}, root.look, { surface: IrisTone.card, glass: false, accent: IrisTone.solid,
        highlight: root.look.accent, knob: IrisTone.solidInk }) : root.look
    property var screen: GlobalStates.focusedScreen
    /// Room kept free of the shell's parts at the left, for words laid over the wallpaper.
    property real lead: 0
    readonly property real u: root.height / 100
    readonly property color body: root.seen.glass ? Qt.alpha(root.seen.surface, Math.max(0.42, Math.min(0.82, root.seen.tint + 0.3))) : root.seen.surface
    readonly property bool pale: 0.2126 * root.seen.surface.r + 0.7152 * root.seen.surface.g + 0.0722 * root.seen.surface.b > 0.55
    readonly property color ink: root.pale ? "#16161a" : "#f4f4f6" // iris-literal: ink over the look this drawing shows, not the worn one
    readonly property real edge: root.seen.framed ? 4 * root.u : 0
    function corner(size: real): real { return Math.max(1, Math.min(size / 2, size * 0.5 * root.seen.shape)) }
    color: root.seen.surface

    component Body: Rectangle {
        color: root.body
        border.width: 1
        border.color: Qt.alpha(root.ink, root.seen.rim || root.seen.lines > 1.2 ? 0.2 : 0.07)
        Behavior on radius { enabled: IrisStyle.motionEnabled; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on color { enabled: IrisStyle.motionEnabled; ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }
    component Word: Text {
        color: root.ink
        font.family: root.seen.titleFont
        font.weight: Font.DemiBold
    }

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: root.edge
        radius: root.edge > 0 ? 7 * root.u * Math.min(1.3, root.seen.shape) : 0
        color: "transparent"
        IrisWallpaperView {
            anchors.fill: parent
            screen: root.screen
            live: false
            decodeSize: Qt.size(Math.round(width), Math.round(height))
        }
    }

    // The Island, hanging from the edge when the look melts it there; a full bar or menu bar spans the edge.
    Body {
        id: island
        readonly property bool hung: root.seen.notch || root.seen.framed
        readonly property bool spans: root.seen.layout === "full" || root.seen.layout === "menubar"
        readonly property real margin: island.hung ? root.edge : root.edge + 4 * root.u
        width: island.spans ? root.width - root.lead - 2 * island.margin : clock.implicitWidth + 16 * root.u
        height: island.spans ? 11 * root.u : 13 * root.u
        x: Math.round(island.spans ? root.lead + island.margin : root.lead + (root.width - root.lead - width) / 2)
        y: island.hung ? root.edge - (island.spans ? 0 : radius * 0.2) : 4 * root.u
        topLeftRadius: island.hung ? 0 : radius
        topRightRadius: island.hung ? 0 : radius
        radius: Math.max(2, Math.min(height / 2, height * 0.5 * root.seen.shape))
        Word {
            id: clock
            anchors.centerIn: parent
            text: DateTime.time
            font.family: root.seen.numbersFont
            font.weight: root.seen.figureWeight
            font.pixelSize: Math.max(8, Math.round(7 * root.u))
        }
    }

    // A widget with what a look colours: a title, a level, a switch that is on.
    Body {
        id: card
        x: Math.round(root.lead + root.edge + 8 * root.u)
        y: Math.round(26 * root.u)
        width: Math.round(62 * root.u)
        height: Math.round(45 * root.u)
        radius: Math.max(2, Math.min(height / 2, 11 * root.u * root.seen.shape))
        readonly property real pad: 7 * root.u
        Word {
            x: card.pad
            y: card.pad * 0.8
            text: DateTime.time.split(":")[0]
            font.family: root.seen.numbersFont
            font.weight: root.seen.figureWeight
            font.pixelSize: Math.round(17 * root.u)
        }
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: card.pad
            y: card.pad * 1.2
            width: 17 * root.u
            height: 9.6 * root.u
            radius: Math.max(1.5, height / 2 * Math.min(1, root.seen.shape))
            color: root.seen.accent
            Rectangle {
                x: parent.width - width - 1.3 * root.u
                anchors.verticalCenter: parent.verticalCenter
                width: 7 * root.u
                height: width
                radius: Math.max(1, width / 2 * Math.min(1, root.seen.shape))
                color: root.seen.knob ?? "white" // iris-literal: the knob of the look this drawing shows
            }
        }
        Rectangle {
            x: card.pad
            anchors.bottom: parent.bottom
            anchors.bottomMargin: card.pad
            width: parent.width - 2 * card.pad
            height: 4 * root.u
            radius: Math.max(1, height / 2 * Math.min(1, root.seen.shape))
            color: Qt.alpha(root.ink, 0.16)
            Rectangle { width: parent.width * 0.62; height: parent.height; radius: parent.radius; color: root.seen.accent }
            Rectangle { x: parent.width * 0.62 + 2 * root.u; width: parent.width * 0.14; height: parent.height; radius: parent.radius; color: root.seen.highlight }
        }
    }

    Body {
        id: dock
        readonly property bool hung: root.seen.dockNotch || root.seen.framed
        readonly property bool side: root.seen.dockPosition === "left" || root.seen.dockPosition === "right"
        readonly property real cell: 10 * root.u
        readonly property real pad: 3 * root.u
        width: dock.side ? cell + 2 * pad : 5 * cell + 4 * pad + 2 * pad
        height: dock.side ? 5 * cell + 4 * pad + 2 * pad : cell + 2 * pad
        x: dock.side ? (root.seen.dockPosition === "left" ? root.lead + root.edge + (dock.hung ? 0 : 4 * root.u) : root.width - width - root.edge - (dock.hung ? 0 : 4 * root.u)) : Math.round(root.lead + (root.width - root.lead - width) / 2)
        y: dock.side ? Math.round((root.height - height) / 2) : root.seen.dockPosition === "top" ? root.edge + 18 * root.u : root.height - height - root.edge - (dock.hung ? 0 : 4 * root.u)
        radius: Math.max(2, 8 * root.u * root.seen.shape)
        Repeater {
            model: [root.seen.accent, Qt.alpha(root.ink, 0.5), root.seen.highlight, Qt.alpha(root.ink, 0.32), Qt.alpha(root.ink, 0.5)]
            Rectangle {
                required property color modelData
                required property int index
                x: dock.pad + (dock.side ? 0 : index * (dock.cell + dock.pad))
                y: dock.pad + (dock.side ? index * (dock.cell + dock.pad) : 0)
                width: dock.cell
                height: dock.cell
                radius: root.seen.pieceShape === "square" ? 1.5 * root.u : root.seen.pieceShape === "circle" ? width / 2 : 3.4 * root.u
                color: modelData
            }
        }
    }
}
