import QtQuick
import qs
import qs.services
import qs.modules.common.functions
import qs.modules.shared.mediaControls.components
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.album.kit
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

Item {
    id: root
    property bool active: true
    property string form: "cover"
    readonly property bool bar: root.form === "bar"
    readonly property var player: MprisController.activePlayer
    readonly property bool playing: root.player !== null && media.effectiveTitle.length > 0
    readonly property real share: media.effectiveIsLive ? 1 : media.effectiveLength > 0 ? Math.min(1, media.effectivePosition / media.effectiveLength) : 0
    implicitHeight: !root.playing ? PrismTheme.dp(48) : root.bar ? PrismTheme.dp(68) : width

    PlayerBase { id: media; player: root.player; positionUpdatesActive: root.active && root.visible && root.playing }

    // The song's own page: its cover at the head, gone into its colour where the words and the keys stand.
    readonly property var tone: IrisTone.song
    Rectangle {
        id: art
        anchors.fill: parent
        visible: root.playing && !root.bar
        radius: PrismTheme.rowRadius
        color: root.tone.card
        IrisMelt {
            width: parent.width
            height: Math.min(parent.height, song.y + PrismTheme.dp(28))
            source: art.visible ? media.displayedArtFilePath : ""
            ground: root.tone.card
            radius: PrismTheme.rowRadius
            start: 0.42
        }
    }
    // The bar: the cover small at the left, the song, its two keys, and the time as a hairline along the foot.
    Rectangle {
        id: strip
        anchors.fill: parent
        visible: root.playing && root.bar
        radius: PrismTheme.rowRadius
        color: root.tone.card
        IrisArtwork {
            id: thumb
            x: PrismTheme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            width: PrismTheme.dp(48)
            height: width
            radius: PrismTheme.dp(12)
            source: strip.visible ? media.displayedArtFilePath : ""
            decodeSize: width * 2
        }
        Column {
            anchors.left: thumb.right
            anchors.leftMargin: PrismTheme.dp(12)
            anchors.right: barKeys.left
            anchors.rightMargin: PrismTheme.dp(8)
            anchors.verticalCenter: parent.verticalCenter
            spacing: PrismTheme.dp(1)
            PrismText { width: parent.width; text: media.effectiveTitle; color: root.tone.ink; font.pixelSize: PrismTheme.body; font.weight: Font.DemiBold }
            PrismText { width: parent.width; text: media.effectiveArtist; color: root.tone.ink2; font.pixelSize: PrismTheme.small }
        }
        Row {
            id: barKeys
            anchors.right: parent.right
            anchors.rightMargin: PrismTheme.dp(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: PrismTheme.dp(4)
            AlbumMark { anchors.verticalCenter: parent.verticalCenter; solid: true; ink: root.tone.solid; cut: root.tone.solidInk; size: PrismTheme.dp(20); glyph: media.effectiveIsPlaying ? "pause" : "play_arrow"; label: media.effectiveIsPlaying ? Translation.tr("Pause") : Translation.tr("Play"); onClicked: media.togglePlaying() }
            AlbumMark { anchors.verticalCenter: parent.verticalCenter; ink: root.tone.ink; size: PrismTheme.dp(18); glyph: "fast_forward"; label: Translation.tr("Next track"); enabled: media.effectiveCanGoNext; onClicked: media.next() }
        }
        Rectangle {
            x: strip.radius
            anchors.bottom: parent.bottom
            width: Math.round((parent.width - 2 * x) * root.share * 2) / 2
            height: PrismTheme.dp(2)
            color: Qt.alpha(root.tone.ink, 0.7) // iris-literal: the time gone by
        }
    }

    Item {
        anchors.fill: parent
        visible: !root.playing
        // The idle player is a quiet line on the column's card, leaving the page's art alone.
        FolioSlab { anchors.fill: parent; radius: PrismTheme.rowRadius }
        PrismGlyph {
            id: rest
            x: PrismTheme.dp(15)
            anchors.verticalCenter: parent.verticalCenter
            text: "music_note"
            iconSize: PrismTheme.dp(20)
            filled: true
            color: IrisTone.spark
        }
        PrismText {
            anchors.left: rest.right
            anchors.leftMargin: PrismTheme.dp(12)
            anchors.right: parent.right
            anchors.rightMargin: PrismTheme.dp(12)
            anchors.verticalCenter: parent.verticalCenter
            text: Translation.tr("Nothing playing")
            color: PrismTheme.ink2
            font.pixelSize: PrismTheme.body
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }
    Column {
        id: song
        visible: art.visible
        x: PrismTheme.dp(16)
        y: parent.height - height - PrismTheme.dp(14)
        width: parent.width - PrismTheme.dp(32)
        spacing: PrismTheme.dp(3)
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: media.effectiveTitle
            color: root.tone.ink
            font.pixelSize: PrismTheme.head
            font.weight: Font.DemiBold
            font.letterSpacing: -PrismTheme.head * 0.012
        }
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: media.effectiveArtist
            color: root.tone.ink2
            font.pixelSize: PrismTheme.body
        }
        Item { width: 1; height: PrismTheme.dp(10) }
        // The scrubber, its times at each end.
        Item {
            width: parent.width
            height: PrismTheme.dp(18)
            PrismText { id: at; anchors.verticalCenter: parent.verticalCenter; text: StringUtils.friendlyTimeForSeconds(media.effectivePosition); figures: true; color: root.tone.ink2; font.pixelSize: PrismTheme.caption * 0.9 }
            PrismText { id: total; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: media.lengthText; figures: true; color: root.tone.ink2; font.pixelSize: PrismTheme.caption * 0.9 }
            Rectangle {
                id: bar
                anchors.left: at.right; anchors.leftMargin: PrismTheme.dp(8)
                anchors.right: total.left; anchors.rightMargin: PrismTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                height: seek.containsMouse || seek.pressed ? PrismTheme.dp(6) : PrismTheme.dp(4)
                radius: height / 2
                color: Qt.alpha(root.tone.ink, 0.18) // iris-literal: the line still to play
                Behavior on height { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                Rectangle { width: Math.round(parent.width * root.share * 2) / 2; height: parent.height; radius: parent.radius; color: root.tone.ink }
                MouseArea {
                    id: seek
                    anchors.fill: parent
                    anchors.margins: -PrismTheme.dp(6)
                    hoverEnabled: true
                    enabled: media.effectiveCanSeek
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => media.seek(media.effectiveLength * Math.max(0, Math.min(1, (mouse.x - PrismTheme.dp(6)) / bar.width)))
                }
            }
        }
        Item { width: 1; height: PrismTheme.dp(8) }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: PrismTheme.dp(20)
            AlbumMark { anchors.verticalCenter: parent.verticalCenter; ink: root.tone.ink; size: PrismTheme.dp(22); glyph: "fast_rewind"; label: Translation.tr("Previous track"); enabled: media.effectiveCanGoPrevious; onClicked: media.previous() }
            AlbumMark { solid: true; ink: root.tone.solid; cut: root.tone.solidInk; size: PrismTheme.dp(26); glyph: media.effectiveIsPlaying ? "pause" : "play_arrow"; label: media.effectiveIsPlaying ? Translation.tr("Pause") : Translation.tr("Play"); onClicked: media.togglePlaying() }
            AlbumMark { anchors.verticalCenter: parent.verticalCenter; ink: root.tone.ink; size: PrismTheme.dp(22); glyph: "fast_forward"; label: Translation.tr("Next track"); enabled: media.effectiveCanGoNext; onClicked: media.next() }
        }
    }
}
