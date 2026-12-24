import QtQuick
import qs.modules.iris.style

// The plate a group of Album's page stands on: a step off the page, one corner, one margin.
Rectangle {
    id: root
    default property alias content: inside.data
    property real pad: Math.round(12 * IrisStyle.density)
    readonly property real room: root.width - 2 * root.pad
    implicitHeight: inside.childrenRect.height + 2 * root.pad
    radius: IrisStyle.radiusTile
    color: IrisTone.card
    Item { id: inside; x: root.pad; y: root.pad; width: root.room; height: parent.height - 2 * root.pad }
}
