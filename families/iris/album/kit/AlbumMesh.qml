import QtQuick
import qs.modules.iris.style
import qs.modules.iris.components

// The air of a cover: its colours folded into each other behind the words, drifting while the song plays and still when it
// stops. Another cover comes in over the last.
Item {
    id: root
    property string source: ""
    property color page: IrisTone.song.ground
    property real strength: 0.9
    property bool moving: false
    // The lock is read in white whatever the scheme, so its air is the night's.
    property bool night: false

    Rectangle { anchors.fill: parent; color: root.page }
    Image {
        id: tiny
        width: 32
        height: 32
        visible: false
        source: root.source
        sourceSize: Qt.size(32, 32)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        layer.enabled: true
        layer.smooth: true
    }
    ShaderEffect {
        id: air
        anchors.fill: parent
        property var source: tiny
        property real drift: 0
        readonly property real strength: root.strength
        readonly property real day: IrisTone.light && !root.night ? 1 : 0
        readonly property real aspect: air.width / Math.max(1, air.height)
        readonly property color ground: root.page
        // By opacity alone: under a hidden layer (the Island's page material) Qt never draws a child whose `visible` turns.
        opacity: tiny.status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(420); easing.type: Easing.InOutQuad } }
        fragmentShader: Qt.resolvedUrl("AlbumMesh.frag.qsb")
        NumberAnimation on drift {
            from: 0; to: 62.83
            duration: 210000
            loops: Animation.Infinite
            running: root.moving && root.opacity > 0 && IrisStyle.motionEnabled
        }
    }
}
