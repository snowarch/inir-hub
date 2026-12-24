import QtQuick
import Quickshell.Services.Mpris
import qs.services
import qs.modules.common.functions
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.album.kit

// What plays, in a side panel or a bubble's card (`mediaCard`): the desktop's song in a row. The cover is the card's near end
// and goes into its colour toward the words; folded, only the words and three keys stay.
Item {
    id: root
    property Item host: null
    readonly property var media: root.host?.playback ?? null
    readonly property var player: root.host?.player ?? null
    readonly property bool playing: root.host?.hasPlayer ?? false
    readonly property bool folded: root.host?.compact ?? false
    readonly property string art: root.playing ? String(root.media?.displayedArtFilePath ?? "") : ""
    readonly property var tone: root.art.length > 0 ? IrisTone.song : IrisTone.now
    readonly property real d: IrisStyle.density
    readonly property real pad: Math.round((root.folded ? 10 : 14) * root.d)
    readonly property real sheet: root.playing && !root.folded ? words.height + time.height + keys.height + root.pad + Math.round(14 * root.d) : Math.round(64 * root.d)
    readonly property bool more: root.playing && (root.host?.showPlayers ?? false) && chips.players.length > 0
    implicitHeight: root.sheet + (root.more ? chips.height + 2 * root.pad : 0)

    Rectangle {
        anchors.fill: parent
        radius: root.host?.plateRadius ?? IrisStyle.radiusTile
        color: root.tone.card
    }
    IrisArtwork {
        id: cover
        visible: root.art.length > 0
        source: root.art
        height: root.more ? root.sheet : root.height
        width: Math.round(height * (root.folded ? 1.25 : 1.04))
        radius: root.host?.plateRadius ?? IrisStyle.radiusTile
        circular: false
        melt: 1
        ground: root.tone.card
        way: root.more ? 25 : 0
        start: 0.46
        end: 0.96
    }
    AlbumAppIcon {
        id: mark
        visible: !cover.visible && icon.length > 0
        x: root.pad
        y: Math.round((root.sheet - height) / 2)
        size: Math.round(36 * root.d)
        icon: root.playing ? root.host?.appMark ?? "" : root.host?.emptyIcon ?? ""
    }
    Column {
        id: words
        x: cover.visible ? cover.width + Math.round(2 * root.d) : mark.visible ? mark.x + mark.width + Math.round(12 * root.d) : root.pad
        y: root.playing && !root.folded ? root.pad : Math.round((root.sheet - height) / 2)
        // The panel's fold key stands in the open card's corner.
        width: (root.playing && root.folded ? keys.x : root.width - root.pad - (root.playing ? Math.round(24 * root.d) : 0)) - x
        AlbumWords { width: parent.width; text: root.playing ? StringUtils.cleanMusicTitle(root.media?.effectiveTitle ?? "") : Translation.tr("Nothing playing"); font.pixelSize: root.folded || !root.playing ? IrisStyle.typeLabel : IrisStyle.typeHeadline; color: root.tone.ink }
        AlbumWords { width: parent.width; visible: text.length > 0; voice: "small"; text: root.playing ? root.media?.effectiveArtist ?? "" : root.host?.emptyDetail ?? ""; color: root.playing && !root.folded ? root.tone.spark : root.tone.ink2 }
    }
    Item {
        id: time
        visible: root.playing && !root.folded
        x: words.x
        y: words.y + words.height + Math.round(4 * root.d)
        width: root.width - x - root.pad
        height: line.height + Math.round(12 * root.d)
        readonly property bool live: root.host?.liveStream ?? false
        AlbumLevel {
            id: line
            width: parent.width
            seekable: (root.media?.effectiveCanSeek ?? false) && !time.live
            value: time.live ? 1 : (root.media?.effectiveLength ?? 0) > 0 ? Math.min(1, root.media.effectivePosition / root.media.effectiveLength) : 0
            ink: root.tone.ink
            track: root.tone.line
            onSeeked: next => root.media.seek(next * root.media.effectiveLength)
        }
        Figure { anchors.left: parent.left; text: StringUtils.friendlyTimeForSeconds(root.media?.effectivePosition ?? 0) }
        Figure { anchors.right: parent.right; text: time.live ? Translation.tr("Live") : "\u2212" + StringUtils.friendlyTimeForSeconds(Math.max(0, (root.media?.effectiveLength ?? 0) - (root.media?.effectivePosition ?? 0))) }
    }
    Row {
        id: keys
        visible: root.playing
        x: root.folded ? root.width - width - Math.round(6 * root.d) : time.x + Math.round((time.width - width) / 2)
        y: root.folded ? Math.round((root.sheet - height) / 2) : time.y + time.height + Math.round(2 * root.d)
        spacing: Math.round((root.folded ? 0 : 2) * root.d)
        Key {
            readonly property bool shuffles: root.host?.canShuffle ?? false
            visible: !root.folded && (shuffles || (root.host?.canSeekBy ?? false))
            size: Math.round(16 * root.d)
            on: shuffles && (root.player?.shuffle ?? false)
            glyph: shuffles ? "shuffle" : "replay_10"
            label: shuffles ? Translation.tr("Shuffle") : Translation.tr("Back 10 seconds")
            onClicked: shuffles ? root.player.shuffle = !on : root.host.seekBy(-10)
        }
        Key { glyph: "fast_rewind"; label: Translation.tr("Previous track"); enabled: root.media?.effectiveCanGoPrevious ?? false; onClicked: root.media.previous() }
        Key { solid: true; ink: root.tone.solid; cut: root.tone.solidInk; glyph: root.media?.effectiveIsPlaying ? "pause" : "play_arrow"; label: root.media?.effectiveIsPlaying ? Translation.tr("Pause") : Translation.tr("Play"); onClicked: root.media.togglePlaying() }
        Key { glyph: "fast_forward"; label: Translation.tr("Next track"); enabled: root.media?.effectiveCanGoNext ?? false; onClicked: root.media.next() }
        Key {
            readonly property bool loops: root.host?.canLoop ?? false
            readonly property int loop: root.host?.loopState ?? MprisLoopState.None
            visible: !root.folded && (loops || (root.host?.canSeekBy ?? false))
            size: Math.round(16 * root.d)
            on: loops && loop !== MprisLoopState.None
            glyph: !loops ? "forward_10" : loop === MprisLoopState.Track ? "repeat_one" : "repeat"
            label: loops ? Translation.tr("Repeat") : Translation.tr("Ahead 10 seconds")
            onClicked: loops ? root.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None : root.host.seekBy(10)
        }
    }
    IrisPlayerChips {
        id: chips
        visible: root.more
        x: root.pad
        y: root.sheet + root.pad
        width: root.width - 2 * root.pad
        player: root.player
        accent: root.tone.ink
    }

    component Key: AlbumMark { anchors.verticalCenter: parent?.verticalCenter; ink: on ? root.tone.spark : root.tone.ink; size: Math.round(20 * root.d) }
    component Figure: AlbumWords { anchors.bottom: parent.bottom; voice: "small"; font.pixelSize: IrisStyle.typeFootnote; color: root.tone.ink3; font.features: ({ "tnum": 1 }) }
}
