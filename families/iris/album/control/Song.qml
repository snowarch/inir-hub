import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.pieces
import qs.modules.iris.style
import qs.modules.iris.album.kit

// What plays, in the Control Center (`controlMedia`): the tile is its cover, melting into the cover's own colour where the
// words and the keys stand. With nothing playing it is a card that offers the music app.
Item {
    id: root
    property Item host: null
    readonly property var media: root.host?.playback ?? null
    readonly property bool playing: root.host?.hasPlayer ?? false
    readonly property bool row: root.host?.strip || root.host?.wide || false
    readonly property bool strip: root.host?.strip ?? false
    readonly property string art: root.playing ? String(MediaArtwork.displaySource ?? "") : ""
    readonly property var tone: IrisTone.song
    readonly property real d: IrisStyle.density
    readonly property real pad: Math.round((root.strip ? 8 : 12) * root.d)
    readonly property real corner: root.host?.radius ?? IrisStyle.radiusTile

    // ── Nothing playing ──
    AlbumField {
        anchors.fill: parent
        visible: !root.playing
        radius: root.corner
        id: rest
        glyph: "music_note"
        opacity: IrisPieces.musicLaunch === "opening" ? 0.7 : 1
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(200); easing.type: IrisStyle.feedbackEasing } }
        Column {
            id: offer
            x: root.pad
            width: parent.width - 2 * root.pad
            y: root.row ? Math.round((parent.height - height) / 2) : parent.height - height - root.pad
            AlbumWords { width: parent.width; text: Translation.tr("Not playing"); font.pixelSize: IrisStyle.typeLabel; color: rest.ink }
            AlbumWords { width: parent.width; voice: "detail"; text: IrisPieces.musicDetail; color: rest.faint }
        }
        AlbumAppIcon {
            visible: !root.row && IrisPieces.musicAppIcon.length > 0
            x: root.pad
            y: root.pad
            size: Math.round(30 * root.d)
            icon: IrisPieces.musicAppIcon
        }
    }

    // ── A song ──
    Rectangle {
        anchors.fill: parent
        visible: root.playing
        radius: root.corner
        color: root.tone.ground
    }
    IrisArtwork {
        id: cover
        visible: root.art.length > 0
        source: root.art
        width: root.row ? Math.round(root.height * 1.2) : root.width
        height: root.row ? root.height : Math.round(root.height * 0.78)
        radius: root.corner
        circular: false
        melt: 1
        ground: root.tone.ground
        way: root.row ? 0 : 90
        // Tall, it is its colour already where the words begin.
        readonly property real clear: root.row ? 1 : Math.max(0.4, Math.min(1, (words.y + 14 * root.d) / Math.max(1, height)))
        start: root.row ? 0.5 : clear - 0.46
        end: clear
    }
    Item {
        visible: root.playing
        anchors.fill: parent
        Column {
            id: words
            x: root.row && cover.visible ? cover.width : root.pad
            width: parent.width - x - (root.strip ? keys.width + root.pad : root.pad)
            y: root.strip ? Math.round((parent.height - height) / 2) : keys.y - height - Math.round(2 * root.d)
            AlbumWords { width: parent.width; text: root.media?.effectiveTitle ?? ""; font.pixelSize: IrisStyle.typeLabel; color: root.tone.ink }
            AlbumWords { width: parent.width; visible: text.length > 0; voice: "small"; text: root.media?.effectiveArtist ?? ""; color: root.tone.ink2 }
        }
        Row {
            id: keys
            readonly property real side: Math.round(28 * root.d)
            x: root.strip ? parent.width - width - Math.round(4 * root.d) : root.host?.wide ? words.x - Math.round(6 * root.d) : Math.round((parent.width - width) / 2)
            y: root.strip ? Math.round((parent.height - height) / 2) : parent.height - height - Math.round(6 * root.d)
            spacing: Math.round((root.strip ? 0 : 8) * root.d)
            enabled: root.host?.live ?? true
            component Key: AlbumMark { anchors.verticalCenter: parent.verticalCenter; implicitWidth: keys.side; ink: root.tone.ink; size: Math.round(18 * root.d) }
            Key { glyph: "fast_rewind"; label: Translation.tr("Previous"); enabled: root.media?.effectiveCanGoPrevious ?? false; onClicked: root.media.previous() }
            Key { glyph: root.media?.effectiveIsPlaying ? "pause" : "play_arrow"; label: root.media?.effectiveIsPlaying ? Translation.tr("Pause") : Translation.tr("Play"); solid: true; ink: root.tone.solid; cut: root.tone.solidInk; size: Math.round(19 * root.d); implicitWidth: Math.round(32 * root.d); onClicked: root.media.togglePlaying() }
            Key { glyph: "fast_forward"; label: Translation.tr("Next"); enabled: root.media?.effectiveCanGoNext ?? false; onClicked: root.media.next() }
        }
    }
}
