pragma ComponentBehavior: Bound

// Cover, song, time left, previous / pause / next, the way to the lyrics, and a bar to click or drag through the song

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

CardSurface {
    id: card

    property var player: null
    property var clock: null // SlowedClock: where a slowed copy of a song really is
    property bool lyrics: false // lyrics in the middle instead of the bars
    property bool needed: false // someone else shows the song: keep its time while the card is hidden
    property bool grabbed: false // moved through from the big bar beside the lyrics
    signal swapPressed()

    readonly property string title: MprisController.titleOf(card.player) ?? ""
    readonly property string artist: MprisController.artistOf(card.player) ?? ""
    readonly property real length: MprisController.lengthOf(card.player)
    readonly property bool playing: card.player?.isPlaying ?? false
    property real position: 0

    function read(): void {
        card.position = (card.clock?.own ?? false) && card.clock.player === card.player ? card.clock.at(Date.now())
            : MprisController.positionOf(card.player)
        if (card.wanted >= 0 && !seek.pressed && !card.grabbed && Math.abs(card.position - card.wanted) < 2) card.wanted = -1
    }
    function clockText(s: real): string {
        const t = Math.max(0, Math.round(s)), h = Math.floor(t / 3600), m = Math.floor(t / 60) % 60
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(t % 60).padStart(2, "0")
    }
    onPlayerChanged: card.read()
    Timer { interval: 250; repeat: true; triggeredOnStart: true; running: card.visible || card.needed; onTriggered: card.read() }

    // ── Moving through the song ──
    readonly property bool seekable: card.length > 0 && (card.player?.canSeek ?? false)
    readonly property string song: card.title + "\n" + card.artist
    property real wanted: -1 // where the pointer is, and after letting go until the player is there
    readonly property real shownAt: card.wanted >= 0 ? card.wanted : card.position
    onSongChanged: card.wanted = -1 // the next song began under the pointer: do not jump in that one
    function seekNow(): void {
        if (card.wanted < 0 || !card.seekable) return
        MprisController.seek(card.player, card.wanted)
        catchUp.restart()
    }
    Timer { id: catchUp; interval: 1500; onTriggered: if (!seek.pressed && !card.grabbed) card.wanted = -1 }

    height: Math.round(112 * card.d)

    // Clicks on the card itself do not close
    MouseArea { anchors.fill: parent; hoverEnabled: true }

    Item {
        id: cover
        x: Math.round(16 * card.d)
        width: Math.round(80 * card.d)
        height: width
        anchors.verticalCenter: parent.verticalCenter
        readonly property real corner: FamilyStyle.concentric(card.radius, cover.x, 4)
        Rectangle {
            anchors.fill: parent
            radius: cover.corner
            color: FamilyStyle.onMediaFill
            visible: art.status !== Image.Ready
            MaterialSymbol {
                anchors.centerIn: parent
                text: "music_note"
                iconSize: Math.round(34 * card.d)
                color: FamilyStyle.onMediaSecondary
            }
        }
        Image {
            id: art
            anchors.fill: parent
            visible: false
            layer.enabled: true
            source: MediaArtwork.displaySource
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
        }
        Rectangle { id: artMask; anchors.fill: parent; radius: cover.corner; visible: false; layer.enabled: true }
        MultiEffect {
            anchors.fill: parent
            visible: art.status === Image.Ready
            source: art
            maskEnabled: true
            maskSource: artMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }

    Row {
        id: keys
        anchors.right: parent.right
        anchors.rightMargin: Math.round(16 * card.d)
        y: Math.round(14 * card.d)
        height: Math.round(52 * card.d)
        spacing: Math.round(4 * card.d)
        SongKey {
            d: card.d
            glyph: "skip_previous"
            label: Translation.tr("Previous")
            usable: MprisController.canGoPreviousForPlayer(card.player)
            onPressed: MprisController.previousForPlayer(card.player, false)
        }
        SongKey {
            d: card.d
            main: true
            glyph: card.playing ? "pause" : "play_arrow"
            label: card.playing ? Translation.tr("Pause") : Translation.tr("Play")
            usable: card.player?.canTogglePlaying ?? false
            onPressed: card.player.togglePlaying()
        }
        SongKey {
            d: card.d
            glyph: "skip_next"
            label: Translation.tr("Next")
            usable: MprisController.canGoNextForPlayer(card.player)
            onPressed: MprisController.nextForPlayer(card.player, false)
        }
        // Shows what it brings: the words, or the bars again
        SongKey {
            d: card.d
            glyph: card.lyrics ? "graphic_eq" : "lyrics"
            label: card.lyrics ? Translation.tr("Show the bars") : Translation.tr("Show the lyrics")
            onPressed: card.swapPressed()
        }
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: Math.round(16 * card.d)
        anchors.right: keys.left
        anchors.rightMargin: Math.round(12 * card.d)
        anchors.verticalCenter: keys.verticalCenter
        spacing: Math.round(2 * card.d)
        Text {
            width: parent.width
            text: card.title || Translation.tr("Nothing is playing")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: FamilyStyle.onMedia
            font.family: FamilyStyle.fontMain
            font.pixelSize: Math.round(FamilyStyle.typeTitle * card.d)
            font.weight: FamilyStyle.weight(Font.DemiBold)
        }
        Text {
            width: parent.width
            text: card.artist
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: FamilyStyle.onMediaSecondary
            font.family: FamilyStyle.fontMain
            font.pixelSize: Math.round(FamilyStyle.typeLabel * card.d)
        }
    }

    Item {
        anchors.left: cover.right
        anchors.leftMargin: Math.round(16 * card.d)
        anchors.right: parent.right
        anchors.rightMargin: Math.round(22 * card.d)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(14 * card.d)
        height: Math.round(18 * card.d)
        visible: card.length > 0
        Rectangle {
            id: track
            anchors.left: parent.left
            anchors.right: remaining.left
            anchors.rightMargin: Math.round(12 * card.d)
            anchors.verticalCenter: parent.verticalCenter
            height: Math.round((seek.lively ? 9 : 5) * card.d)
            Behavior on height { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
            radius: height / 2
            color: FamilyStyle.onMediaFill
            readonly property real part: card.length > 0 ? Math.min(1, card.shownAt / card.length) : 0
            Rectangle {
                height: parent.height
                radius: height / 2
                width: Math.max(height, parent.width * track.part)
                color: FamilyStyle.accent
            }
            Rectangle { // the grip, only while it is of use
                width: Math.round(16 * card.d)
                height: width
                radius: width / 2
                color: FamilyStyle.onMedia
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width * track.part - width / 2
                scale: seek.lively ? 1 : 0
                Behavior on scale { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
            }
        }
        MouseArea {
            id: seek
            readonly property bool lively: enabled && (containsMouse || pressed)
            property string song
            x: track.x
            width: track.width
            anchors.verticalCenter: parent.verticalCenter
            height: Math.round(34 * card.d) // easier to hit than the thin bar
            enabled: card.seekable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // Just short of the end, or the player skips to the next song
            function at(x: real): real { return Math.max(0, Math.min(card.length - 1, card.length * x / width)) }
            onPressed: mouse => { seek.song = card.song; card.wanted = seek.at(mouse.x) }
            onPositionChanged: mouse => { if (seek.pressed && seek.song === card.song) card.wanted = seek.at(mouse.x) }
            onReleased: card.seekNow()
            onCanceled: card.wanted = -1
        }
        Text {
            id: remaining
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "-" + card.clockText(card.length - card.shownAt)
            color: FamilyStyle.onMediaSecondary
            font.family: FamilyStyle.fontMain
            font.pixelSize: Math.round(FamilyStyle.typeLabel * card.d)
            font.features: ({ "tnum": 1 })
        }
    }
}
