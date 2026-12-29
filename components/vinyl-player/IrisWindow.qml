pragma ComponentBehavior: Bound

// The card under iRiS: in the bottom-left corner of the output in focus, on iRiS's own body (IrisMorphSurface), so
// it wears what iRiS is set to wear, glass over the wallpaper or the plain plate, with iRiS's corners and opening.
// The whole screen listens while it is open, so a click outside closes it, as iRiS's own overlays do.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.iris.frame
import qs.modules.iris.style
import qs.modules.iris.components

PanelWindow {
    id: root

    property bool open: false
    property string tab: "lyrics"
    signal tabRequested(string name)
    signal closeRequested()

    readonly property real d: IrisStyle.density
    // How far the card keeps from the screen's edges and from what iRiS's frame holds there.
    readonly property real gap: Math.round(14 * root.d) // literal: iRiS's room around an overlay (CornerBody)
    function side(edge: string): real {
        return Math.max(0, IrisFrame.safeInset(edge, outputHold.output?.name ?? "") - IrisFrame.band) + root.gap
    }

    visible: root.open || body.progress > 0
    IrisOutputHold {
        id: outputHold
        wanted: GlobalStates.focusedScreen
        live: root.visible
    }
    screen: outputHold.output
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    margins { left: IrisFrame.band; right: IrisFrame.band; top: IrisFrame.band; bottom: IrisFrame.band }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:vinyl-player"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open
        ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
        : WlrKeyboardFocus.None
    // Open, the whole screen listens; closing, only the body still drawn does.
    mask: root.open ? null : bodyRegion
    Region { id: bodyRegion; item: body }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        enabled: root.open
        onPressed: root.closeRequested()
    }

    IrisMorphSurface {
        id: body
        readonly property point cardPos: Skin.placeCard(
            root.width, root.height,
            card.implicitWidth, card.implicitHeight,
            root.side("left"), root.side("right"),
            root.side("top"), root.side("bottom")
        )
        open: root.open
        motionSurface: "panels"
        settles: true
        windowOffset: Qt.point(IrisFrame.band, IrisFrame.band)
        ownField: true
        overlay: true
        color: IrisStyle.surface
        light: IrisStyle.surfaceLight("panels", IrisStyle.wallpaperLight)
        radius: Skin.cardRadius
        width: card.implicitWidth
        height: card.implicitHeight
        x: body.cardPos.x
        y: body.cardPos.y
        Behavior on x {
            enabled: root.open && body.progress > 0.95 && IrisStyle.motionEnabled
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: root.open && body.progress > 0.95 && IrisStyle.motionEnabled
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        PlayerCard {
            id: card
            anchors.fill: parent
            tab: root.tab
            focus: true
            Component.onCompleted: card.revealed = Qt.binding(() => root.open)
            onTabRequested: name => root.tabRequested(name)
            onCloseRequested: root.closeRequested()
        }
    }
}
