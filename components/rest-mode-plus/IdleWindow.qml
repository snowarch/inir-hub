pragma ComponentBehavior: Bound

// The window. With music: the scene, the words over it and the row of cards; a click beside the cards or any key closes
// it. Without: the clock alone in the middle, and moving the pointer closes it too.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

PanelWindow {
    id: window

    property bool open: false
    property var player: null
    property var clock: null // SlowedClock: where a slowed song really is
    property var copy: null  // SlowedSong: a slowed or sped up copy of a song, with the original's lyrics
    property bool lyrics: false
    property bool mayRest: false // when the music stops, the clock may take over
    signal lyricsRequested(bool on)
    signal closeRequested()

    readonly property bool playing: window.player?.isPlaying ?? false

    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:rest-mode-plus"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: PolkitService.active || !window.open ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

    // ── Music or the clock alone ──
    // Paused from the card: the music stays a minute, in case it goes on
    property bool music: window.playing
    onPlayingChanged: if (window.playing) window.music = true
    Component.onCompleted: window.music = window.playing
    Timer {
        interval: 60000
        running: window.open && window.music && !window.playing
        onTriggered: if (window.mayRest) window.music = false; else window.closeRequested()
    }
    property real calm: window.music ? 0 : 1
    Behavior on calm {
        enabled: stage.settled
        NumberAnimation { duration: FamilyStyle.duration(900); easing.type: Easing.InOutCubic }
    }

    // ── Bars or lyrics ──
    property bool gaveUp: false // no lyrics for this song: the bars come back until the next
    readonly property bool showLyrics: window.music && window.lyrics && !window.gaveUp
    property real swap: window.showLyrics ? 1 : 0
    Behavior on swap {
        enabled: stage.settled
        NumberAnimation { duration: FamilyStyle.duration(900); easing.type: Easing.InOutQuad }
    }
    readonly property real barsShown: Math.max(0, 1 - window.swap / 0.55)        // first one goes,
    readonly property real lyricsShown: Math.max(0, (window.swap - 0.45) / 0.55) // then the other comes
    function swapMiddle(): void {
        const next = !window.showLyrics // after "no lyrics" this looks again
        window.gaveUp = false
        window.lyricsRequested(next)
    }
    Timer {
        interval: 4000
        running: window.showLyrics && words.nothing
        onTriggered: window.gaveUp = true
    }

    Item {
        id: stage
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => { event.accepted = true; window.closeRequested() }

        // 1 on a 1080 high screen
        readonly property real d: Math.max(0.6, Math.min(stage.height / 1080, stage.width / 1600))
        readonly property real clockCentre: 0.155 // of the height; the cards mirror it at the bottom
        property bool settled: false

        property real shown: window.open && (scene.ready || late.ran) ? 1 : 0
        opacity: stage.shown
        layer.enabled: stage.shown < 1 // fades as one picture, not layer by layer
        onShownChanged: if (stage.shown === 1) stage.settled = true
        Behavior on shown {
            NumberAnimation { duration: FamilyStyle.duration(window.open ? 1100 : 320); easing.type: Easing.OutCubic }
        }
        Timer { id: late; property bool ran: false; interval: 2500; running: true; onTriggered: late.ran = true }

        Scene {
            id: scene
            anchors.fill: parent
            screen: window.screen
            d: stage.d
            clockCentre: stage.clockCentre + (0.47 - stage.clockCentre) * window.calm
            barsShown: window.barsShown * (1 - window.calm)
            calm: window.calm
            darker: window.lyricsShown
            listening: window.open && window.playing
        }

        Words {
            id: words
            d: stage.d
            width: Math.round(stage.width * 0.8)
            height: Math.round(stage.height * 0.5)
            x: Math.round((stage.width - width) / 2)
            y: Math.round(stage.height * 0.25)
            opacity: window.lyricsShown
            visible: opacity > 0
            wanted: window.open && window.music && window.lyrics
            previewAt: song.wanted
            clock: window.clock
            copy: window.copy
            onSongChanged: window.gaveUp = false
        }

        // The pointer goes away when it rests. A click on a line of the lyrics plays the song from that line; anywhere
        // else beside the cards it closes.
        MouseArea {
            id: area
            property bool still: true
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: area.still ? Qt.BlankCursor : words.hovered >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
            function lineAt(x: real, y: real): int {
                if (!song.seekable || window.lyricsShown < 0.5) return -1
                const p = words.mapFromItem(area, x, y)
                return words.lineAt(p.x, p.y)
            }
            property point from: Qt.point(-1, -1)
            onPositionChanged: mouse => {
                if (window.music) {
                    area.still = false
                    rest.restart()
                    area.from = Qt.point(-1, -1)
                    words.hovered = area.lineAt(mouse.x, mouse.y)
                    return
                }
                if (area.from.x < 0) area.from = Qt.point(mouse.x, mouse.y)
                // More than a desk that shakes
                else if (Math.hypot(mouse.x - area.from.x, mouse.y - area.from.y) > 12) window.closeRequested()
            }
            onClicked: mouse => {
                const i = window.music ? area.lineAt(mouse.x, mouse.y) : -1
                if (i < 0) { window.closeRequested(); return }
                song.wanted = words.trackTime(words.stageLines[i].time)
                song.seekNow()
                words.follow()
            }
            onExited: words.hovered = -1
            // The wheel scrolls through the lyrics (the cards take it over themselves)
            onWheel: wheel => {
                if (!window.music || window.lyricsShown < 0.5 || !words.singing) { wheel.accepted = false; return }
                words.scroll(wheel.pixelDelta.y !== 0 ? -1.5 * wheel.pixelDelta.y : -wheel.angleDelta.y / 120 * words.notch)
                words.hovered = area.lineAt(wheel.x, wheel.y)
            }
            Timer { id: rest; interval: 2500; onTriggered: { area.still = true; words.hovered = -1 } }
        }

        // ── The song, and a square on each side that unfolds outwards ──
        readonly property real gap: Math.round(20 * stage.d)
        readonly property real cardWidth: Math.floor((stage.width - 2 * Math.round(40 * stage.d) - 2 * stage.gap) / 3)
        readonly property real cardsShown: Math.max(0, 1 - window.calm * 2)
        readonly property var light: Brightness.getMonitorForScreen(window.screen)

        LevelCard {
            d: stage.d
            x: song.x - stage.gap - width
            y: song.y
            height: song.height
            full: stage.cardWidth
            ready: stage.settled
            opacity: stage.cardsShown * (usable ? 1 : 0.5)
            visible: stage.light !== null && opacity > 0
            usable: stage.light?.ready ?? false
            value: stage.light?.brightness ?? 0
            glyph: value < 0.34 ? "brightness_low" : value < 0.67 ? "brightness_medium" : "brightness_high"
            label: Translation.tr("Brightness")
            onMoved: v => stage.light.setBrightness(v)
        }
        SongCard {
            id: song
            d: stage.d
            width: stage.cardWidth
            x: Math.round((stage.width - width) / 2)
            y: Math.round(stage.height * (1 - stage.clockCentre) - height / 2)
            player: window.player
            clock: window.clock
            lyrics: window.showLyrics
            opacity: stage.cardsShown
            visible: opacity > 0
            onSwapPressed: window.swapMiddle()
        }
        LevelCard {
            d: stage.d
            x: song.x + song.width + stage.gap
            y: song.y
            height: song.height
            full: stage.cardWidth
            ready: stage.settled
            usable: Audio.ready
            value: Audio.value
            quiet: Audio.sink?.audio?.muted ?? false
            iconActs: true
            opacity: stage.cardsShown * (usable ? 1 : 0.5)
            visible: opacity > 0
            glyph: quiet || value === 0 ? "volume_off" : value < 0.5 ? "volume_down" : "volume_up"
            label: Translation.tr("Volume")
            most: Math.min(1.5, Audio.ceiling ?? 1) // scroll past the slider's end up to 150 %, within iNiR's own volume limit
            onMoved: v => { if (quiet) Audio.toggleMute(); Audio.setSinkVolume(v) }
            onIconPressed: Audio.toggleMute()
        }
    }
}
