import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.common.glyph

// The playing cover, full height at a surface's near edge, losing focus toward the words beside it. With nothing to
// show a note in light stands in.
Item {
    id: root
    property url source: MediaArtwork.displaySource
    property bool ready: MediaArtwork.ready
    property real radius: Lattice.radiusPanel
    property real start: 0.46

    StyledImage {
        id: art
        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(Math.max(1, root.width * 2), Math.max(1, root.width * 2))
    }
    GlyphDissolve {
        anchors.fill: parent
        source: art
        visible: root.ready && art.status === Image.Ready
        way: 0
        start: root.start
        end: 1
        radius: root.radius
        points: 0
        ragged: 0.06
    }
    LLight {
        anchors.fill: parent
        visible: !root.ready || art.status !== Image.Ready
        icon: visible ? "music-note-2" : ""
        way: 0
    }
}
