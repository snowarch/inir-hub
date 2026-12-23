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
    AlbumGlow { anchors.fill: parent; strength: IrisTone.light ? 0.5 : 0.7 }
    AlbumMesh {
        id: song
        anchors.fill: parent
        opacity: root.sung ? 1 : 0
        Behavior on opacity { enabled: root.island?.visualExpanded ?? false; NumberAnimation { duration: IrisStyle.duration(360); easing.type: Easing.InOutQuad } }
        source: MediaArtwork.displaySource
        moving: (root.island?.playing ?? false) && (root.island?.visualExpanded ?? false)
    }
}
