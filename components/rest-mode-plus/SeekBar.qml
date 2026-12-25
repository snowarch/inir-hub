// How far the song is; click or drag to move through it
import QtQuick
import qs.modules.common

Rectangle {
    id: root
    property real d: 1
    property var song: null // the SongCard, which knows the song and moves through it
    readonly property bool pressed: seek.pressed
    readonly property bool lively: seek.pressed || (seek.enabled && seek.containsMouse)

    radius: height / 2
    color: FamilyStyle.onMediaFill
    visible: root.song.length > 0
    readonly property real part: root.visible ? Math.max(0, Math.min(1, root.song.shownAt / root.song.length)) : 0
    Rectangle {
        readonly property real past: Math.max(0, width - (root.width - root.radius)) // into the round end
        height: parent.height
        width: Math.max(root.height, parent.width * root.part)
        color: FamilyStyle.onMedia
        topLeftRadius: root.radius
        bottomLeftRadius: root.radius
        topRightRadius: past
        bottomRightRadius: past
    }
    MouseArea {
        id: seek
        property string song
        anchors.fill: parent
        anchors.topMargin: -Math.round(10 * root.d) // easier to hit than the bar
        anchors.bottomMargin: anchors.topMargin
        enabled: root.song.seekable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Just short of the end, or the player skips to the next song
        function at(x: real): real { return Math.max(0, Math.min(root.song.length - 1, root.song.length * x / width)) }
        onPressedChanged: root.song.grabbed = seek.pressed
        onPressed: mouse => { seek.song = root.song.song; root.song.wanted = seek.at(mouse.x) }
        onPositionChanged: mouse => { if (seek.pressed && seek.song === root.song.song) root.song.wanted = seek.at(mouse.x) }
        onReleased: root.song.seekNow()
        onCanceled: root.song.wanted = -1
    }
}
