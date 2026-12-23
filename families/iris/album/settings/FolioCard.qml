import QtQuick
import qs.modules.iris.components
import qs.modules.iris.prism.core

// A card of the side column: one thing on its own ground, as tall as what it holds.
Item {
    id: root
    default property alias content: inner.data
    // Off: nothing to say now, so it takes no room.
    property bool shown: true
    property real pad: PrismTheme.dp(15)
    readonly property real radius: PrismTheme.rowRadius

    implicitHeight: root.shown ? inner.tall + 2 * root.pad : 0
    visible: root.shown

    FolioSlab { anchors.fill: parent; radius: root.radius }
    Item {
        id: inner
        readonly property real tall: inner.children.length > 0 ? inner.children[0].implicitHeight : 0
        x: root.pad
        y: root.pad
        width: root.width - 2 * root.pad
        height: inner.tall
    }
}
