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
    AlbumGlow { anchors.fill: parent; strength: IrisTone.light ? 0.24 : 0.5 }
    AlbumMesh {
        id: song
        anchors.fill: parent
        opacity: root.sung ? 1 : 0
        Behavior on opacity { enabled: root.island?.visualExpanded ?? false; NumberAnimation { duration: IrisStyle.duration(360); easing.type: Easing.InOutQuad } }
        source: MediaArtwork.displaySource
        moving: (root.island?.playing ?? false) && (root.island?.visualExpanded ?? false)
    }
    // Out of a bar, the page is the bar while it is beside it, and its light comes only below: no seam where one body
    // leaves the other.
    Rectangle {
        id: seam
        readonly property real bar: root.island?.barAcross ?? 0
        readonly property string edge: String(root.island?.edge ?? "top")
        readonly property bool upright: root.island?.vertical ?? false
        readonly property color clear: Qt.alpha(IrisTone.ground, 0)
        visible: bar > 0
        width: upright ? Math.round(bar * 1.6) : parent.width
        height: upright ? parent.height : Math.round(bar * 1.6)
        x: edge === "right" ? parent.width - width : 0
        y: edge === "bottom" ? parent.height - height : 0
        gradient: Gradient {
            orientation: seam.upright ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: seam.edge === "right" || seam.edge === "bottom" ? seam.clear : IrisTone.ground }
            GradientStop { position: seam.edge === "right" || seam.edge === "bottom" ? 0.375 : 0.625; color: IrisTone.ground }
            GradientStop { position: 1; color: seam.edge === "right" || seam.edge === "bottom" ? IrisTone.ground : seam.clear }
        }
    }
}
