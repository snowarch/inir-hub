pragma ComponentBehavior: Bound

// The song's clock for a slowed or sped up copy of a song (SlowedSong). The shell's lyrics clock only follows the
// player while the shell has lyrics for the song, and for a copy it has none: Rest Mode+ found the original's itself.
// So while `follow` is on, this clock follows the player: it starts again from each jump the player makes (a seek,
// a new song) and runs one second a second in between. Off, `own` stays false and the shell's clock is used.

import QtQuick
import qs.services

Item {
    id: root
    visible: false

    property var player: null
    property bool follow: false // follow the player
    readonly property bool own: root.follow

    // Where the song really is: `pos` seconds at wall time `ms`, running while `running`
    property real pos: 0
    property real ms: 0
    property bool running: false
    function at(nowMs: real): real {
        const t = root.running ? root.pos + (nowMs - root.ms) / 1000 : root.pos
        const length = MprisController.lengthOf(root.player)
        return Math.max(0, length > 0 ? Math.min(length, t) : t)
    }
    function rebase(): void {
        const now = Date.now()
        root.pos = root.at(now)
        root.ms = now
    }

    // ── What the player says, and where it jumps ──
    property real lastRaw: -1
    property real lastMs: 0
    function read(): void {
        if (!root.player) return
        root.player.positionChanged()
        const now = Date.now(), raw = MprisController.positionOf(root.player), length = MprisController.lengthOf(root.player)
        const expected = root.lastRaw + (root.running ? (now - root.lastMs) / 1000 : 0)
        // Near the end a reading may stop at the song's length while the song still plays: no jump
        const end = length > 0 && raw >= length - 0.5
        if (root.lastRaw < 0 || (!end && Math.abs(raw - expected) > 0.4)) {
            root.pos = raw
            root.ms = now
        }
        root.lastRaw = raw
        root.lastMs = now
    }
    function restart(): void {
        root.lastRaw = -1
        root.running = root.player?.isPlaying ?? false
        root.read()
    }

    readonly property string song: (MprisController.titleOf(root.player) ?? "") + "\n" + (MprisController.artistOf(root.player) ?? "")
    onSongChanged: root.restart()
    onPlayerChanged: root.restart()
    onOwnChanged: if (root.own) root.restart()
    Connections {
        target: root.player
        function onIsPlayingChanged(): void {
            root.rebase()
            root.running = root.player?.isPlaying ?? false
        }
    }
    Timer {
        interval: 250
        repeat: true
        running: root.own
        onTriggered: root.read()
    }
}
