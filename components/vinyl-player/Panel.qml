pragma ComponentBehavior: Bound

// Vinyl Player: a compact player card across all 5 official iNiR families:
// Material (top-left), iRiS (IrisWindow), Waffle (WaffleWindow), NiHiL (NihilWindow), and ANSi (AnsiWindow).
// Playback comes from MprisController / YtMusic, lyrics from LyricsService, and EQ from EasyEffects.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.services
import qs.modules.iris.style

Scope {
    id: root

    property bool open: false
    // "lyrics" · "equalizer"
    property string tab: "lyrics"

    function toggle(): void { root.open = !root.open }

    readonly property bool iris: Skin.iris
    readonly property bool waffle: Skin.waffle
    readonly property bool nihil: Skin.nihil
    readonly property bool ansi: Skin.ansi
    readonly property bool material: Skin.material

    // Keeps the card loaded while its close transition settles.
    Timer {
        id: closing
        interval: root.iris ? IrisStyle.settleDuration + 120
            : (root.nihil || root.ansi) ? Math.max(220, FamilyStyle.recedeDuration + 100)
            : 260
    }
    onOpenChanged: if (!root.open) closing.restart()

    LazyLoader {
        active: root.iris && (root.open || closing.running)
        IrisWindow {
            open: root.open
            tab: root.tab
            onTabRequested: name => root.tab = name
            onCloseRequested: root.open = false
        }
    }

    LazyLoader {
        active: root.waffle && (root.open || closing.running)
        WaffleWindow {
            open: root.open
            tab: root.tab
            onTabRequested: name => root.tab = name
            onCloseRequested: root.open = false
        }
    }

    LazyLoader {
        active: root.nihil && (root.open || closing.running)
        NihilWindow {
            open: root.open
            tab: root.tab
            onTabRequested: name => root.tab = name
            onCloseRequested: root.open = false
        }
    }

    LazyLoader {
        active: root.ansi && (root.open || closing.running)
        AnsiWindow {
            open: root.open
            tab: root.tab
            onTabRequested: name => root.tab = name
            onCloseRequested: root.open = false
        }
    }

    LazyLoader {
        active: root.material && (root.open || closing.running)

        PanelWindow {
            id: window
            screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
            color: "transparent"
            // Normal keeps the window clear of Material's bar and dock exclusive zones on every edge.
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:vinyl-player"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open
                ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
                : WlrKeyboardFocus.None
            anchors { top: true; bottom: true; left: true; right: true }
            mask: root.open ? null : cardRegion
            Region { id: cardRegion; item: card }

            readonly property real edgeGap: Appearance.sizes.elevationMargin * 2
            readonly property point cardPos: Skin.placeCard(
                window.width, window.height,
                card.implicitWidth, card.implicitHeight,
                window.edgeGap, window.edgeGap, window.edgeGap, window.edgeGap
            )

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                enabled: root.open
                onPressed: root.open = false
            }

            PlayerCard {
                id: card
                width: card.implicitWidth
                height: card.implicitHeight
                x: window.cardPos.x
                y: window.cardPos.y
                Behavior on x {
                    enabled: root.open && Appearance.animationsEnabled
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
                Behavior on y {
                    enabled: root.open && Appearance.animationsEnabled
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }
                tab: root.tab
                Component.onCompleted: card.revealed = Qt.binding(() => root.open)
                onTabRequested: name => root.tab = name
                focus: true
                onCloseRequested: root.open = false
            }
        }
    }

    /// Vinyl Player: open or close the player card.
    ///
    /// ```kdl
    /// Mod+M repeat=false { spawn "inir" "vinyl-player" "toggle"; }
    /// ```
    IpcHandler {
        target: "vinyl-player"
        /// Open or close the player card
        function toggle(): void { root.toggle() }
        /// Close the player card
        function close(): void { root.open = false }
        /// Open the player card
        function open(): void { root.open = true }
        /// Open the card on the lyrics tab
        function lyrics(): void { root.tab = "lyrics"; root.open = true }
        /// Open the card on the equalizer tab
        function equalizer(): void { root.tab = "equalizer"; root.open = true }
        /// Set or cycle card position: auto, next, top-left, top-center, top-right, center, bottom-left, bottom-center, bottom-right
        function position(pos: string): void { Skin.setPosition(pos) }
        /// Switch deck design: vinyl (default), cd, cassette, minidisc, reel, or next
        function style(name: string): void { Skin.setMediaStyle(name) }
    }
}
