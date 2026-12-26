pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.ansi.style

// What plays: the cover written in cells, the song, where it is, and the keys that move it.
Pane {
    id: root
    readonly property var player: MprisController.activePlayer
    readonly property bool playing: MprisController.isPlaying
    readonly property string song: MprisController.titleOf(root.player)
    readonly property string artist: MprisController.artistOf(root.player)
    readonly property string album: String(root.player?.trackAlbum ?? "").trim()
    readonly property string art: MprisController.artUrlOf(root.player)
    readonly property real length: MprisController.lengthOf(root.player)
    property real position: 0
    // Narrow or square, the cover stands over the song; wide, beside it.
    readonly property bool upright: root.cols < 34 || root.rows >= 14 && root.rows * Tui.ch > root.cols * Tui.cw * 0.8
    readonly property bool narrow: root.cols < 24
    readonly property int coverRows: root.upright ? Math.max(0, Math.min(Math.floor(root.cols * Tui.cw / Tui.ch), root.rows - 5)) : Math.min(root.rows, Math.floor(root.cols * 0.44 * Tui.cw / Tui.ch))
    readonly property bool covered: root.art.length > 0 && root.coverRows >= 3
    // With no player, the microphone hears what plays in the room.
    readonly property string named: [SongRec.recognizedTrack?.title, SongRec.recognizedTrack?.subtitle].filter(part => part).join(" - ")
    function listen(): void { SongRec.toggleMonitorSource(root.player ? SongRec.MonitorSource.Monitor : SongRec.MonitorSource.Input); SongRec.toggleRunning(!SongRec.running) }
    empty: root.player ? "" : SongRec.running ? Translation.tr("Listening…") : root.named.length > 0 ? root.named : Translation.tr("Nothing playing")
    cure: root.player || root.desk ? "" : SongRec.running ? Translation.tr("Stop") : Translation.tr("Name this song")
    onCured: root.listen()
    emptyArt: [".------------------.", "| .--------------. |", "| | A  iNiR C-60 | |", "| |  (*)====(*)  | |", "| '--------------' |", "|   o  .____.  o   |", "'-----/------\\-----'"]
    rawStatus: true
    status: !root.player ? "" : SongRec.running ? Tui.say(Translation.tr("Listening…")) : MprisController.playerDisplayName(root.player)
    hints: "␣ " + Translation.tr("Play") + "  n/p " + Translation.tr("Next, previous") + "  ←→ " + Translation.tr("Seek") + "  r " + Translation.tr("Name this song")

    function clockOf(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds || 0))
        const h = Math.floor(s / 3600)
        return (h > 0 ? h + ":" + String(Math.floor(s % 3600 / 60)).padStart(2, "0") : String(Math.floor(s / 60))) + ":" + String(s % 60).padStart(2, "0")
    }
    function read(): void { root.position = root.player ? MprisController.positionOf(root.player) : 0 }
    function seek(to: real): void { MprisController.seek(root.player, Tui.clamp(to, 0, root.length)); root.position = to }
    function key(event: var): bool {
        if (event.key === Qt.Key_R) { root.listen(); return true }
        if (!root.player) return false
        switch (event.key) {
        case Qt.Key_Space: case Qt.Key_Return: MprisController.togglePlaying(); return true
        case Qt.Key_N: MprisController.next(); return true
        case Qt.Key_P: MprisController.previous(); return true
        case Qt.Key_Left: case Qt.Key_H: root.seek(root.position - 5); return true
        case Qt.Key_Right: case Qt.Key_L: root.seek(root.position + 5); return true
        }
        return false
    }
    onPlayerChanged: root.read()
    onSongChanged: root.read()
    Timer { interval: 1000; repeat: true; running: root.live && root.playing; triggeredOnStart: true; onTriggered: root.read() }

    Item {
        anchors.fill: parent
        visible: root.player !== null
        TPicture {
            id: cover
            visible: root.covered
            x: root.upright ? Math.round((parent.width - width) / 2 / Tui.cw) * Tui.cw : 0
            y: root.upright ? 0 : Math.floor((root.rows - root.coverRows) / 2) * Tui.ch
            height: root.coverRows * Tui.ch
            width: Math.round(height / Tui.cw) * Tui.cw
            source: root.art
            grain: height < Tui.ch * 9 ? 0.5 : 0.75
        }
        Column {
            x: root.upright || !root.covered ? 0 : cover.width + Tui.cw * 2
            id: words
            // Beside a tall cover: the song at its head, the keys at its foot, the sound between them.
            readonly property bool tall: !root.upright && root.covered && root.coverRows >= 9
            readonly property int soundRows: words.tall ? root.coverRows - 7 : 0
            y: root.upright && root.covered ? cover.height + (root.rows - root.coverRows > 5 ? Tui.ch : 0) : words.tall ? cover.y : Math.max(0, Math.floor((root.rows - (root.narrow ? 5 : 6)) / 2)) * Tui.ch
            width: root.width - x
            TText { width: parent.width; say: root.song; font.bold: true }
            TText { width: parent.width; say: root.artist; color: Tui.accent; visible: text.length > 0 }
            TText { width: parent.width; say: root.album === root.song ? "" : root.album; color: Tui.dim; visible: words.tall }
            Item { width: 1; height: Tui.ch; visible: !root.upright && !words.tall && root.rows >= 6 }
            Item {
                width: parent.width
                height: (words.soundRows + 2) * Tui.ch
                visible: words.tall
                SpectrumPane { y: Tui.ch; width: Tui.snapW(parent.width); height: words.soundRows * Tui.ch; live: root.live && root.playing && words.tall; quiet: true }
            }
            TSlider {
                width: parent.width
                visible: root.length > 0
                to: Math.max(1, root.length)
                stepSize: 0
                value: root.position
                wheelEnabled: false
                name: Translation.tr("Position")
                onSeekRequested: value => root.seek(value)
            }
            Item {
                width: parent.width
                height: Tui.ch * (root.narrow ? 2 : 1)
                TText { say: root.clockOf(root.position); color: Tui.dim; visible: root.length > 0 }
                TText { anchors.right: parent.right; say: root.clockOf(root.length); color: Tui.dim; visible: root.length > 0 }
                Row {
                    y: parent.height - Tui.ch
                    anchors.horizontalCenter: parent.horizontalCenter
                    TButton { plain: true; raw: true; label: "<<"; name: Translation.tr("Previous"); focusable: false; enabled: MprisController.canGoPrevious; onClicked: MprisController.previous() }
                    TButton { plain: true; raw: true; label: root.playing ? "||" : "|>"; name: Translation.tr("Play or pause"); focusable: false; on: root.playing; onClicked: MprisController.togglePlaying() }
                    TButton { plain: true; raw: true; label: ">>"; name: Translation.tr("Next"); focusable: false; enabled: MprisController.canGoNext; onClicked: MprisController.next() }
                }
            }
        }
    }
}
