pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Quick Panel capsule segment (Wi-Fi, Bluetooth, DND summary -> UtilitiesBody).
SilkCapsule {
    id: root

    property var barSurface: null

    surfaceId: "utilities"
    closedWidth: 156
    openWidth: 368
    openHeight: Math.min(516, Math.max(340, (root.targetScreen?.height ?? 768) - 108))
    bodySource: Qt.resolvedUrl("../../capsules/UtilitiesBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Row {
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: Network.ethernet ? "lan" : (Network.wifiEnabled ? "wifi" : "wifi_off")
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeLabel
            color: (Network.ethernet || Network.wifiEnabled) ? SilkStyle.colorMoss : SilkStyle.colorMute
            opacity: (Network.ethernet || Network.wifiEnabled) ? 1.0 : 0.45
        }

        Text {
            text: BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeLabel
            color: BluetoothStatus.enabled ? SilkStyle.colorSilk : SilkStyle.colorMute
            opacity: BluetoothStatus.enabled ? 1.0 : 0.45
        }

        Text {
            text: Notifications.silent ? "notifications_off" : "notifications"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeLabel
            color: Notifications.silent ? SilkStyle.colorCrimson : SilkStyle.colorMute
            opacity: Notifications.silent ? 1.0 : 0.45
        }
    }

    Text {
        text: Translation.tr("Utilities")
        font.family: SilkStyle.fontDisplay
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
