pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Compact Network status segment (Ethernet / Wi-Fi SSID / Offline).
SilkActionPill {
    id: root

    minWidth: 96
    onTriggered: SilkState.toggle("utilities")

    readonly property bool connected: Boolean(Network.ethernet || Network.wifiEnabled)

    Text {
        text: Network.ethernet ? "lan" : (Network.wifiEnabled ? "wifi" : "wifi_off")
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.connected ? SilkStyle.colorMoss : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        width: Math.min(92, implicitWidth)
        text: Network.ethernet
            ? Translation.tr("Wired")
            : (Network.wifiEnabled
                ? (String(Network.networkName ?? "").trim() || Translation.tr("Wi-Fi"))
                : Translation.tr("Offline"))
        font.family: SilkStyle.fontBody
        font.pixelSize: SilkStyle.typeMeta
        color: root.connected ? SilkStyle.colorBone : SilkStyle.colorMute
        elide: Text.ElideRight
        anchors.verticalCenter: parent.verticalCenter
    }
}
