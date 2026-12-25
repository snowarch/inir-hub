pragma ComponentBehavior: Bound

// Beside the lyrics: the cover large (Scene cuts the small clock over it out of the blur), how far the song is (click or
// drag to move through it), its name and its artist. With the pointer come the controls under them, and the cover
// shrinks a little to make room. Measured on a 1080 high screen, where the cover is 640 wide.

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property real d: 1
    property var song: null // the SongCard, which knows the song and moves through it
    property var light: null // the screen's brightness
    property real controls: 0 // 0 to 1: how far the controls are in
    readonly property bool busy: volume.pressed || bright.pressed || track.pressed
    signal swapPressed()
    signal used()

    readonly property point clockAt: Qt.point(root.x + root.width / 2, root.y + Math.round(28 * root.d)) // its middle

    width: Math.round(640 * root.d)
    height: Math.round(870 * root.d)

    Cover {
        id: cover
        d: root.d
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(82 * root.d)
        width: Math.round((640 - 70 * root.controls) * root.d)
        full: root.width
        corner: Math.round(14 * root.d)
    }

    component Clock: Text {
        anchors.verticalCenter: track.verticalCenter
        color: FamilyStyle.onMedia
        opacity: 0.72
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round(19 * root.d)
        font.weight: FamilyStyle.weight(Font.Medium)
        font.features: ({ "tnum": 1 })
        visible: track.visible
    }
    Clock {
        anchors.right: track.left
        anchors.rightMargin: Math.round(14 * root.d)
        text: root.song.clockText(root.song.shownAt)
    }
    SeekBar {
        id: track
        d: root.d
        song: root.song
        anchors.horizontalCenter: parent.horizontalCenter
        y: cover.y + cover.height + Math.round(32 * root.d)
        width: Math.round(481 * root.d)
        height: Math.round(16 * root.d)
    }
    Clock {
        anchors.left: track.right
        anchors.leftMargin: Math.round(14 * root.d)
        text: root.song.clockText(root.song.length)
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: cover.y + cover.height + Math.round(66 * root.d)
        width: root.width
        spacing: Math.round(3 * root.d)
        component Line: Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: FamilyStyle.onMedia
            font.family: FamilyStyle.fontMain
        }
        Line {
            text: root.song.title || Translation.tr("Nothing is playing")
            font.pixelSize: Math.round(42 * root.d)
            font.weight: FamilyStyle.weight(Font.Bold)
        }
        Line {
            text: root.song.artist
            opacity: 0.72
            font.pixelSize: Math.round(27 * root.d)
        }
    }

    // ── Rewind, pause, forward and the way to the bars; the volume; the brightness ──
    Item {
        id: deck
        anchors.horizontalCenter: parent.horizontalCenter
        y: cover.y + cover.height + Math.round(168 * root.d)
        width: track.width
        height: layers.height
        opacity: root.controls
        visible: opacity > 0
        // A click between them does not close the screen
        MouseArea { anchors.fill: parent; anchors.margins: -Math.round(12 * root.d); hoverEnabled: true }
        Column {
            id: layers
            width: parent.width
            spacing: Math.round(10 * root.d)
            Item { // five round keys, evenly apart from edge to edge, pause under the middle of the name
                width: parent.width
                height: Math.round(72 * root.d)
                SongKey {
                    d: root.d
                    disc: 60
                    glyphSize: 28
                    glyph: volume.quiet ? "volume_off" : "volume_mute"
                    label: Translation.tr("Mute")
                    usable: Audio.ready
                    onPressed: Audio.toggleMute()
                }
                SongKeys {
                    d: root.d
                    song: root.song
                    size: 34
                    disc: 60
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: parent.height
                    spacing: Math.round((parent.width - 312 * root.d) / 4)
                }
                SongKey {
                    anchors.right: parent.right
                    d: root.d
                    disc: 60
                    glyphSize: 28
                    glyph: "graphic_eq"
                    label: Translation.tr("Show the bars")
                    onPressed: root.swapPressed()
                }
            }
            VolumeSlider { id: volume; width: parent.width; d: root.d; onMoved: root.used() }
            LightSlider { id: bright; width: parent.width; d: root.d; light: root.light; onMoved: root.used() }
        }
    }
}
