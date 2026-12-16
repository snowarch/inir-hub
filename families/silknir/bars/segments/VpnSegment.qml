pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable VPN & Tailscale capsule segment backed by iNiR's Vpn service (keepAlive only when opened).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "vpn"
    closedWidth: Vpn.connected ? 92 : 82
    openWidth: 320
    openHeight: 280
    bodySource: Qt.resolvedUrl("../../capsules/VpnBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "vpn_lock"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: Vpn.connected ? SilkStyle.colorMoss : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: Vpn.connected ? Translation.tr("VPN") : Translation.tr("Off")
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: Vpn.connected ? SilkStyle.colorSilk : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }
}
