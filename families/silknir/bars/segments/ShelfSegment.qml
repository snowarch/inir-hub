pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.services.deferred
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Shelf (drag-and-drop file/text holder) capsule segment backed by deferred Shelf service.
SilkCapsule {
    id: root

    property var barSurface: null

    readonly property int itemCount: Array.isArray(Shelf.items) ? Shelf.items.length : 0

    surfaceId: "shelf"
    closedWidth: 78
    openWidth: 344
    openHeight: 370
    bodySource: Qt.resolvedUrl("../../capsules/ShelfBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "inventory_2"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.itemCount > 0 ? SilkStyle.colorAmber : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: String(root.itemCount)
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: root.itemCount > 0 ? SilkStyle.colorSilk : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }
}
