import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.album.kit

// What Now Playing's page is made of: the cover's own air.
Item {
    id: root
    property var island: null
    AlbumMesh {
        anchors.fill: parent
        source: MediaArtwork.displaySource
        moving: (root.island?.playing ?? false) && (root.island?.visualExpanded ?? false)
    }
}
