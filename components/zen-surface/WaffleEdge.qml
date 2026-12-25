import QtQuick
import qs.modules.waffle.looks

// The light a canvas of Waffle's holds, and its hairline.
Item {
    id: root
    property real radius: 0
    LBloom { radius: root.radius }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Lattice.strokeSurface
    }
}
