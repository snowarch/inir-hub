pragma ComponentBehavior: Bound

// A square that unfolds under the pointer into a name, a percentage and a slider. Drag, click or scroll to change it.

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

CardSurface {
    id: card

    property string glyph
    property string label
    property real value: 0      // 0 to 1, as the system has it
    property bool usable: true
    property bool quiet: false  // muted: the slider greys out
    property bool iconActs: false
    property real full: 600     // width while in use
    property real most: 1       // scrolling may go past the slider's end up to this; the slider itself stops at 1
    property bool ready: true   // a pointer that merely lay here as the window came up does not open it
    signal moved(real value)
    signal iconPressed()

    // While dragging, and until the system catches up, show what was asked for
    property real wanted: -1
    readonly property real current: card.wanted >= 0 ? card.wanted : card.value
    readonly property real level: Math.max(0, Math.min(1, card.current))
    function ask(v: real, top: real): void {
        if (!card.usable) return
        card.wake()
        card.wanted = Math.round(Math.max(0, Math.min(top, v)) * 100) / 100
        card.moved(card.wanted)
        settle.restart()
    }
    Timer { id: settle; interval: 1500; onTriggered: if (slide.pressed) settle.restart(); else card.wanted = -1 }

    // ── Open while the pointer is on it and alive ──
    property bool awake: false
    readonly property bool open: slide.pressed || (hover.hovered && card.awake) || linger.running
    function wake(): void { if (card.ready) { card.awake = true; rest.restart() } }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hover.hovered) { card.wake(); return }
            if (card.awake) linger.restart()
            card.awake = false
        }
        onPointChanged: if (hover.hovered) card.wake()
    }
    Timer { id: linger; interval: 350 }                                // forgives a slip off the edge
    Timer { id: rest; interval: 8000; onTriggered: card.awake = false } // a pointer left lying on it
    property real grown: card.open ? 1 : 0
    Behavior on grown { NumberAnimation { duration: FamilyStyle.moveDuration; easing.type: Easing.OutCubic } }
    width: Math.round(card.height + (card.full - card.height) * card.grown)
    Accessible.role: Accessible.Slider
    Accessible.name: card.label

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onWheel: wheel => { if (wheel.angleDelta.y !== 0) card.ask(card.current + (wheel.angleDelta.y > 0 ? 0.05 : -0.05), card.most) }
    }

    Rectangle {
        id: tile
        x: Math.round(16 * card.d)
        width: Math.round(80 * card.d)
        height: width
        anchors.verticalCenter: parent.verticalCenter
        radius: FamilyStyle.concentric(card.radius, tile.x, 4)
        color: iconTouch.containsMouse ? FamilyStyle.onMediaFill : "transparent"
        Behavior on color { ColorAnimation { duration: FamilyStyle.feedbackDuration } }
        MaterialSymbol {
            anchors.centerIn: parent
            text: card.glyph
            fill: 1
            iconSize: Math.round(36 * card.d)
            color: FamilyStyle.onMedia
        }
        MouseArea {
            id: iconTouch
            anchors.fill: parent
            enabled: card.iconActs && card.usable
            hoverEnabled: enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: card.iconPressed()
        }
    }

    component Caption: Text {
        y: Math.round(4 * card.d)
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round(FamilyStyle.typeTitle * card.d)
    }

    Item {
        anchors.left: tile.right
        anchors.leftMargin: Math.round(18 * card.d)
        anchors.right: parent.right
        anchors.rightMargin: Math.round(22 * card.d)
        anchors.top: tile.top
        anchors.bottom: tile.bottom
        // Comes in once there is room for it
        opacity: Math.max(0, (card.grown - 0.45) / 0.55)
        visible: opacity > 0

        Caption {
            text: card.label
            color: FamilyStyle.onMedia
            font.weight: FamilyStyle.weight(Font.DemiBold)
        }
        Caption {
            anchors.right: parent.right
            text: card.quiet ? Translation.tr("Muted") : Math.round(card.current * 100) + "%"
            color: FamilyStyle.onMediaSecondary
            font.features: ({ "tnum": 1 })
        }
        Rectangle {
            id: track
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(4 * card.d)
            height: Math.round(26 * card.d)
            radius: height / 2
            color: FamilyStyle.onMediaFill
            Rectangle {
                id: filled
                height: parent.height
                radius: height / 2
                width: height + (track.width - height) * card.level // from a dot at nothing to the full track
                color: card.quiet ? FamilyStyle.onMediaSecondary : FamilyStyle.accent
                Rectangle { // the grip
                    anchors.right: parent.right
                    anchors.rightMargin: (filled.height - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round((slide.pressed ? 16 : 12) * card.d)
                    height: width
                    radius: width / 2
                    color: FamilyStyle.inkOnAccent
                }
            }
        }
        MouseArea {
            id: slide
            anchors.fill: track
            anchors.topMargin: -Math.round(10 * card.d)
            anchors.bottomMargin: -Math.round(14 * card.d)
            enabled: card.usable && card.grown > 0.9 // not while it still moves under the pointer
            cursorShape: Qt.PointingHandCursor
            function at(x: real): real { return (x - track.height / 2) / (track.width - track.height) }
            onPressed: mouse => card.ask(slide.at(mouse.x), 1)
            onPositionChanged: mouse => { if (slide.pressed) card.ask(slide.at(mouse.x), 1) }
        }
    }
}
