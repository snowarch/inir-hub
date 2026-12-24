// Rewind, pause, forward: bare white glyphs
import QtQuick
import qs.services
import qs.modules.common

Row {
    id: root
    property real d: 1
    property real size: 46 // of the glyphs; pause is a little bigger
    property real disc: 0    // SongKey's, a little bigger for pause
    property var song: null // the SongCard, which knows the player

    SongKey {
        d: root.d
        glyphSize: root.size
        disc: root.disc
        glyph: "fast_rewind"
        label: Translation.tr("Previous")
        usable: MprisController.canGoPreviousForPlayer(root.song.player)
        onPressed: MprisController.previousForPlayer(root.song.player, false)
    }
    SongKey {
        d: root.d
        glyphSize: root.size * 1.22
        disc: root.disc * 1.2
        glyph: root.song.playing ? "pause" : "play_arrow"
        label: root.song.playing ? Translation.tr("Pause") : Translation.tr("Play")
        usable: root.song.player?.canTogglePlaying ?? false
        onPressed: root.song.player.togglePlaying()
    }
    SongKey {
        d: root.d
        glyphSize: root.size
        disc: root.disc
        glyph: "fast_forward"
        label: Translation.tr("Next")
        usable: MprisController.canGoNextForPlayer(root.song.player)
        onPressed: MprisController.nextForPlayer(root.song.player, false)
    }
}
