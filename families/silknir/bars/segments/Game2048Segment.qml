pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Silksong-themed 2048 mini-game capsule segment.
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "game2048"
    closedWidth: 74
    openWidth: 320
    openHeight: 416
    bodySource: Qt.resolvedUrl("Game2048Body.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "grid_view"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: SilkState.openCapsule === "game2048" ? SilkStyle.colorAmber : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: "2048"
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        font.weight: SilkState.openCapsule === "game2048" ? Font.DemiBold : Font.Normal
        color: SilkState.openCapsule === "game2048" ? SilkStyle.colorSilk : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
