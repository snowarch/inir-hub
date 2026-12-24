import QtQuick
import qs.modules.iris.style
import qs.modules.iris.album.kit

// The sky over the day: the arch the sun walks from its rise to its set, lit as far as it has come, the sun on it. After
// dark the arch is the night's and the moon walks it.
Item {
    id: root
    required property var leaf
    property real share: 0
    property bool day: true
    readonly property real stroke: leaf.face.dp(11)
    readonly property real r: Math.min(root.width / 2, root.height - leaf.face.dp(4)) - leaf.face.dp(4)
    readonly property real cy: root.height - leaf.face.dp(4)
    readonly property real at: Math.PI * (1 - Math.max(0, Math.min(1, root.share)))
    AlbumMeter {
        anchors.fill: parent
        centre: Qt.point(root.width / 2, root.cy)
        radius: root.r
        stroke: root.stroke
        start: -90
        sweep: 180
        value: root.share
        tint: root.day ? root.leaf.spark : root.leaf.ink2
        hot: root.leaf.ink
        rest: Qt.alpha(root.leaf.ink, 0.18) // iris-literal: the way still to go
    }
    Rectangle {
        readonly property real walk: root.r - root.stroke / 2
        width: Math.round(root.stroke * 1.5)
        height: width
        radius: width / 2
        x: Math.round(root.width / 2 + Math.cos(root.at) * walk - width / 2)
        y: Math.round(root.cy - Math.sin(root.at) * walk - height / 2)
        color: root.leaf.ink
        border.width: root.leaf.face.dp(3)
        border.color: root.leaf.bare ? "transparent" : root.leaf.tone.light ? root.leaf.tone.card : root.leaf.tone.ground
    }
}
