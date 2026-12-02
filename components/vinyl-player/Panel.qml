pragma ComponentBehavior: Bound

// Vinyl Player: a compact player card in the top-left corner of the focused screen under Material, in the bottom-left
// one under iRiS (IrisWindow).
// It sits beside Material and never edits it: playback comes from the shell's MprisController,
// lyrics from its LyricsService, the equalizer is the family's own (opened through its IPC).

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

    // Keeps the card loaded while it plays its way out (under iRiS, while its body settles back).
    Timer { id: closing; interval: root.iris ? IrisStyle.settleDuration + 120 : 260 }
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
        active: !root.iris && (root.open || closing.running)

        Scope {
            // A click anywhere off the card closes it: a clear full-screen layer under the card catches it.
            PanelWindow {
                screen: window.screen
                visible: root.open // let clicks through as soon as the card starts closing
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "quickshell:vinyl-player-backdrop"
                WlrLayershell.layer: WlrLayer.Top
                anchors { top: true; bottom: true; left: true; right: true }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: root.open = false
                }
            }

            PanelWindow {
                id: window
                screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
                color: "transparent"
                // Normal keeps the card clear of the bar's exclusive zone, wherever the bar sits.
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: 0
                WlrLayershell.namespace: "quickshell:vinyl-player"
                // Overlay keeps the card above its own click-catching backdrop, which sits on Top.
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                anchors { top: true; left: true }
                // The card always sits `inset` from the screen corner. glowRoom (shadow style only, else 0) widens the
                // window for the accent glow: the window's own margin shrinks first, so the card never moves.
                readonly property real inset: Appearance.sizes.elevationMargin * 2
                readonly property real room: Appearance.sizes.elevationMargin + (Appearance.sizes.glowRoom ?? 0)
                readonly property real edge: Math.max(0, inset - room)
                readonly property real cardOffset: inset - edge
                margins {
                    top: window.edge
                    left: window.edge
                }
                implicitWidth: cardOffset + card.implicitWidth + room
                implicitHeight: cardOffset + card.implicitHeight + room
                mask: Region { item: card }

                PlayerCard {
                    id: card
                    x: window.cardOffset
                    y: window.cardOffset
                    tab: root.tab
                    Component.onCompleted: card.revealed = Qt.binding(() => root.open)
                    onTabRequested: name => root.tab = name
                    focus: true
                    onCloseRequested: root.open = false
                }
            }
        }
    }

    /// Vinyl Player: open or close the player card.
    ///
    /// ```kdl
    /// Mod+Shift+Q { spawn "inir" "vinyl-player" "toggle"; }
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
    }
}
