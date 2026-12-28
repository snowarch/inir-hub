pragma ComponentBehavior: Bound

// Vinyl Player host for NiHiL: frosted glass / solid surface built strictly with public FamilyStyle tokens,
// honoring NiHiL's safe-area insets, compositor blur regions, and emerge/recede motion.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.services

PanelWindow {
    id: root

    property bool open: false
    property string tab: "lyrics"
    signal tabRequested(string name)
    signal closeRequested()

    property real revealAmt: root.open ? 1 : 0
    Behavior on revealAmt {
        enabled: FamilyStyle.motionEnabled
        NumberAnimation {
            duration: root.open ? Math.max(1, FamilyStyle.emergeDuration) : Math.max(1, FamilyStyle.recedeDuration)
            easing.type: root.open ? Easing.OutCubic : Easing.InCubic
        }
    }

    readonly property var safeBox: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.screen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real gap: Math.round(14 * Math.max(0.75, FamilyStyle.density))
    readonly property real leftInset: (root.safeBox?.left ?? 0) + root.gap
    readonly property real rightInset: (root.safeBox?.right ?? 0) + root.gap
    readonly property real topInset: (root.safeBox?.top ?? 0) + root.gap
    readonly property real bottomInset: (root.safeBox?.bottom ?? 0) + root.gap
    readonly property bool isTop: Skin.effectivePosition.startsWith("top-")

    visible: root.open || root.revealAmt > 0.01
    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:vinyl-player"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open
        ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
        : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: CompositorService.blurRegions && FamilyStyle.glassy && root.revealAmt > 0.2
        ? glassRegion : null
    mask: root.open ? null : glassRegion
    Region { id: glassRegion; item: cardHost }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: root.revealAmt * 0.18
        visible: opacity > 0.004

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            enabled: root.open
            onPressed: root.closeRequested()
        }
    }

    Item {
        id: cardHost
        readonly property point cardPos: Skin.placeCard(
            root.width, root.height,
            card.implicitWidth, card.implicitHeight,
            root.leftInset, root.rightInset, root.topInset, root.bottomInset
        )
        width: card.implicitWidth
        height: card.implicitHeight
        x: cardHost.cardPos.x
        y: cardHost.cardPos.y
        Behavior on x {
            enabled: root.open && root.revealAmt > 0.95 && FamilyStyle.motionEnabled
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: root.open && root.revealAmt > 0.95 && FamilyStyle.motionEnabled
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
        transform: Translate {
            y: (root.isTop ? -1 : 1) * (1 - root.revealAmt) * 14
        }
        opacity: root.revealAmt

        Rectangle {
            anchors.fill: parent
            radius: FamilyStyle.radiusCard
            color: FamilyStyle.bodySurface
            border.width: 1
            border.color: FamilyStyle.hairlineStrong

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
