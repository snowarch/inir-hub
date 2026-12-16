pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable System Resources capsule segment (lazy ResourceUsage inside ResourcesBody).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "resources"
    closedWidth: 152
    openWidth: 304
    openHeight: 218
    bodySource: Qt.resolvedUrl("../../capsules/ResourcesBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "memory"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: SilkStyle.colorMoss
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Battery.available
            ? Translation.tr("System") + " · " + Math.round(Number(Battery.percentage ?? 0) * 100) + "%"
            : Translation.tr("Resources")
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
