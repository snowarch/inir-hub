pragma ComponentBehavior: Bound

// Vinyl Player host for Waffle: Fluent flyout surface built strictly with public qs.modules.waffle.looks (Lattice),
// anchored cleanly above/below the Waffle taskbar on the focused screen.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.waffle.looks
import qs.services

PanelWindow {
    id: root

    property bool open: false
    property string tab: "lyrics"
    signal tabRequested(string name)
    signal closeRequested()

    property real shownProgress: root.open ? 1 : 0
    Behavior on shownProgress {
        enabled: Lattice.motion
        NumberAnimation { duration: root.open ? 220 : 170; easing.type: Easing.OutCubic }
    }

    readonly property var insets: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.screen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real gap: Lattice.space4
    readonly property real leftPad: Math.max(root.gap, (root.insets?.left ?? 0) + root.gap)
    readonly property real rightPad: Math.max(root.gap, (root.insets?.right ?? 0) + root.gap)
    readonly property real topPad: Math.max(root.gap, (root.insets?.top ?? 0) + root.gap)
    readonly property real bottomPad: Math.max(root.gap, (root.insets?.bottom ?? 0) + root.gap)
    readonly property bool isTop: Skin.effectivePosition.startsWith("top-")

    visible: root.open || root.shownProgress > 0.01
    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:vinyl-player"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open
        ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
        : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: CompositorService.blurRegions && Lattice.blurs && root.shownProgress > 0.25
        ? bodyRegion : null
    mask: root.open ? null : bodyRegion
    Region { id: bodyRegion; item: flyoutSurface }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        enabled: root.open
        onPressed: root.closeRequested()
    }

    Item {
        id: flyoutSurface
        readonly property point cardPos: Skin.placeCard(
            root.width, root.height,
            card.implicitWidth, card.implicitHeight,
            root.leftPad, root.rightPad, root.topPad, root.bottomPad
        )
        width: card.implicitWidth
        height: card.implicitHeight
        x: flyoutSurface.cardPos.x
        y: flyoutSurface.cardPos.y
        Behavior on x {
            enabled: root.open && root.shownProgress > 0.95 && Lattice.motion
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: root.open && root.shownProgress > 0.95 && Lattice.motion
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        transform: Translate {
            y: (root.isTop ? -1 : 1) * (1 - root.shownProgress) * Lattice.s(14)
        }
        opacity: root.shownProgress

        WRectangularShadow {
            target: plate
            visible: Boolean(!Appearance.gameModeMinimal)
        }

        Rectangle {
            id: plate
            anchors.fill: parent
            radius: Lattice.radiusPanel
            color: Lattice.blurs ? Lattice.veil(Lattice.flyout, Lattice.paneAlpha) : Lattice.flyout
            border.width: 1
            border.color: Lattice.strokeEdge

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }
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
