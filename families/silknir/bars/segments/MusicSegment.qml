pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable MPRIS Music capsule segment (active track readout -> MusicBody).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "music"
    closedWidth: 162
    openWidth: 316
    openHeight: 210
    bodySource: Qt.resolvedUrl("../../capsules/MusicBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: MprisController.isPlaying ? "graphic_eq" : "album"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: MprisController.isPlaying ? SilkStyle.colorCrimson : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        width: 108
        text: MprisController.activePlayer
            ? (MprisController.titleOf(MprisController.activePlayer) || Translation.tr("Music"))
            : Translation.tr("Music")
        font.family: SilkStyle.fontBody
        font.pixelSize: SilkStyle.typeMeta
        color: MprisController.isPlaying ? SilkStyle.colorSilk : SilkStyle.colorBone
        elide: Text.ElideRight
        anchors.verticalCenter: parent.verticalCenter
    }
}
