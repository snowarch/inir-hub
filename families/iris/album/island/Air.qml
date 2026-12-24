import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.album.kit

// What every page of the Island is made of: Now Playing, its cover's own colours moving into each other; any other page,
// Album's black with the picture's light coming over its head. One turns into the other in place.
Item {
    id: root
    property var island: null
    readonly property bool sung: root.island?.effectivePage === "media" && MediaArtwork.displaySource.length > 0
        && (Config.options?.iris?.player?.artworkBackground ?? true)
    Rectangle { anchors.fill: parent; color: IrisTone.ground }
    AlbumGlow { anchors.fill: parent; strength: IrisTone.light ? 0.14 : 0.24 }
    AlbumMesh {
        id: song
        anchors.fill: parent
        opacity: root.sung ? 1 : 0
        Behavior on opacity { enabled: root.island?.visualExpanded ?? false; NumberAnimation { duration: IrisStyle.duration(360); easing.type: Easing.InOutQuad } }
        source: MediaArtwork.displaySource
        moving: (root.island?.playing ?? false) && (root.island?.visualExpanded ?? false)
    }
    // Out of a bar, the page starts in the bar's own colour and its light comes slowly below: no seam where one body
    // leaves the other. `barAcross` is how much of the page the bar lies over; -1, and the page is a body of its own.
    Rectangle {
        id: seam
        readonly property real bar: root.island?.barAcross ?? -1
        readonly property string edge: String(root.island?.edge ?? "top")
        readonly property bool upright: root.island?.vertical ?? false
        readonly property real depth: Math.round(seam.bar + 128 * IrisStyle.density)
        function past(share: real): real { return (seam.bar + (seam.depth - seam.bar) * share) / seam.depth }
        visible: bar >= 0
        width: upright ? seam.depth : parent.width
        height: upright ? parent.height : seam.depth
        x: edge === "right" ? parent.width - width : 0
        y: edge === "bottom" ? parent.height - height : 0
        rotation: edge === "right" || edge === "bottom" ? 180 : 0
        gradient: Gradient {
            orientation: seam.upright ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: IrisTone.ground }
            GradientStop { position: seam.past(0); color: IrisTone.ground }
            GradientStop { position: seam.past(0.25); color: Qt.alpha(IrisTone.ground, 0.84) } // iris-literal: a smooth step, sampled
            GradientStop { position: seam.past(0.5); color: Qt.alpha(IrisTone.ground, 0.5) } // iris-literal: a smooth step, sampled
            GradientStop { position: seam.past(0.75); color: Qt.alpha(IrisTone.ground, 0.16) } // iris-literal: a smooth step, sampled
            GradientStop { position: 1; color: Qt.alpha(IrisTone.ground, 0) }
        }
    }
}
