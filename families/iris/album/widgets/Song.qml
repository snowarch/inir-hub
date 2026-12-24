import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.widgets
import qs.modules.iris.album.kit

// The song as its cover: the picture is the widget, and it melts into its own colour where the words stand. Wide, the cover
// stands beside them; large, with the lyrics found, they take the picture's place and it steps up beside the title.
Print {
    id: sheet
    readonly property bool resting: sheet.face?.resting ?? true
    readonly property var rest: sheet.face?.restState ?? null
    readonly property string art: sheet.face ? (sheet.resting ? sheet.rest?.coverArt ?? "" : sheet.face.art) : ""
    readonly property bool whole: sheet.art.length > 0 && sheet.face !== null && !sheet.face.medium && !(sheet.face.large && sheet.face.lyricsReady && !sheet.resting)
    readonly property bool beside: sheet.art.length > 0 && (sheet.face?.medium ?? false) && !sheet.bare
    tone: !sheet.resting && sheet.art.length > 0 ? IrisTone.song : IrisTone.now

    backdrop: Item {
        // Wide, the cover is the card's own end: from its edge, whole, and the words on the black beside it.
        IrisArtwork {
            visible: sheet.beside
            width: parent.height
            height: parent.height
            source: visible ? sheet.art : ""
            circular: false
            radius: 0
            decodeSize: Math.ceil(parent.height * 2)
        }
        IrisArtwork {
            visible: sheet.whole
            width: parent.width
            height: sheet.face.small ? parent.height : Math.round(parent.height * 0.74)
            source: sheet.whole ? sheet.art : ""
            circular: false
            radius: 0
            decodeSize: Math.ceil(parent.width * 2)
        }
        Rectangle {
            visible: sheet.whole
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: sheet.face.small ? 0.3 : 0.34; color: Qt.alpha(sheet.tone.ground, 0) }
                GradientStop { position: sheet.face.small ? 0.68 : 0.58; color: Qt.alpha(sheet.tone.ground, 0.72) }
                GradientStop { position: sheet.face.small ? 1 : 0.74; color: sheet.tone.ground }
            }
        }
    }
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property var media: page.face.playback
        readonly property bool known: !sheet.resting || (sheet.rest?.known ?? false)
        readonly property bool verse: page.face.large && page.face.lyricsReady && !sheet.resting
        readonly property string title: StringUtils.cleanMusicTitle(sheet.resting ? sheet.rest?.title ?? "" : page.media.effectiveTitle || page.face.source)
        readonly property string artist: sheet.resting ? [sheet.rest?.detail ?? "", page.face.small ? "" : sheet.rest?.when ?? ""].filter(part => part.length > 0).join(" · ") : page.media.effectiveArtist ?? ""

        FaceBlank { visible: !page.known; face: page.face; width: parent.width; anchors.verticalCenter: parent.verticalCenter; glyph: "music_note"; glyphFill: true; tint: sheet.spark; title: Translation.tr("Not playing"); detail: page.face.small ? "" : Translation.tr("Play something and it shows here") }

        TapHandler { enabled: page.known && (page.face.small || (sheet.rest?.tappable ?? false)); onTapped: sheet.resting && !page.face.hasPlayer ? MprisController.resumeLast() : page.media.togglePlaying() }

        Item {
            id: frame
            visible: page.known && !sheet.whole && !sheet.beside
            width: page.face.medium ? page.height : page.face.dp(60)
            height: width
            IrisArtwork { anchors.fill: parent; visible: sheet.art.length > 0; source: frame.visible ? sheet.art : ""; circular: false; radius: page.face.dp(page.face.medium ? 16 : 12); decodeSize: Math.ceil(frame.width * 2) }
            AlbumPlate { anchors.fill: parent; visible: sheet.art.length === 0; share: 0.14 }
        }
        Column {
            id: words
            visible: page.known
            x: sheet.whole ? 0 : frame.width + (sheet.beside ? sheet.pad : 0) + page.face.dp(18)
            width: page.width - x - (page.face.small && !sheet.resting ? page.face.dp(26) : 0)
            y: page.face.small ? page.height - height : page.verse ? Math.round((frame.height - height) / 2) : page.face.medium ? 0 : foot.y - height - page.face.dp(10)
            FaceText { face: page.face; width: parent.width; text: page.title; size: page.face.small ? 14.5 : page.face.medium ? 17 : 21; weight: Font.Bold; color: sheet.ink; wrapMode: page.face.medium && !page.face.playing ? Text.Wrap : Text.NoWrap; maximumLineCount: page.face.medium ? 2 : 1 }
            FaceText { face: page.face; width: parent.width; visible: text.length > 0; text: page.artist; size: page.face.small ? 12 : page.face.medium ? 13.5 : 15; weight: Font.DemiBold; color: page.face.small ? sheet.ink2 : sheet.spark }
        }
        AlbumMusic {
            visible: page.face.small && !sheet.resting && page.known
            anchors.right: parent.right
            y: page.height - height - page.face.dp(4)
            playing: page.face.moving && page.face.playing
            ink: sheet.ink
        }
        AlbumVerse {
            visible: page.verse
            live: visible && page.face.moving
            y: frame.height + page.face.dp(14)
            width: parent.width
            height: foot.y - y - page.face.dp(8)
            ink: sheet.ink
            size: page.face.px(20)
            onSeekRequested: seconds => page.media.seek(seconds)
        }
        Item {
            id: foot
            visible: page.known && !page.face.small
            x: page.face.medium ? words.x : 0
            width: page.width - x
            height: line.height + keys.height
            y: page.height - height
            AlbumLevel {
                id: line
                width: parent.width
                visible: !sheet.resting
                seekable: page.media.effectiveCanSeek
                value: page.face.progress
                ink: sheet.ink
                track: Qt.alpha(sheet.tone.ink, 0.2) // iris-literal: the line still to play, over a picture's colour
                onSeeked: next => page.media.seek(next * page.media.effectiveLength)
            }
            Row {
                id: keys
                y: line.height
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: page.face.dp(page.face.medium ? 10 : 22)
                AlbumMark { anchors.verticalCenter: parent.verticalCenter; size: page.face.dp(page.face.medium ? 26 : 32); ink: sheet.ink; glyph: "fast_rewind"; label: Translation.tr("Previous"); enabled: page.media.effectiveCanGoPrevious; opacity: enabled ? 1 : 0.4; onClicked: page.media.previous() }
                AlbumMark { anchors.verticalCenter: parent.verticalCenter; size: page.face.dp(page.face.medium ? 36 : 44); ink: sheet.ink; glyph: page.face.playing ? "pause" : "play_arrow"; label: page.face.playing ? Translation.tr("Pause") : Translation.tr("Play"); onClicked: sheet.resting && !page.face.hasPlayer ? MprisController.resumeLast() : page.media.togglePlaying() }
                AlbumMark { anchors.verticalCenter: parent.verticalCenter; size: page.face.dp(page.face.medium ? 26 : 32); ink: sheet.ink; glyph: "fast_forward"; label: Translation.tr("Next"); enabled: page.media.effectiveCanGoNext; opacity: enabled ? 1 : 0.4; onClicked: page.media.next() }
            }
        }
    }
}
