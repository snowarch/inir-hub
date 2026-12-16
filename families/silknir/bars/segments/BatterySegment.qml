pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Compact Battery readout segment (hidden on desktops without UPower battery).
SilkActionPill {
    id: root

    visible: Battery.available
    minWidth: 74
    onTriggered: SilkState.toggle("resources")

    readonly property int pct: Math.round(Math.max(0, Math.min(1, Number(Battery.percentage ?? 0))) * 100)

    Text {
        text: Battery.isCharging
            ? "battery_charging_full"
            : (root.pct <= 15 ? "battery_alert" : (root.pct <= 50 ? "battery_3_bar" : "battery_full"))
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: Battery.isCritical
            ? SilkStyle.colorCrimson
            : (Battery.isCharging ? SilkStyle.colorMoss : SilkStyle.colorAmber)
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: root.pct + "%"
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: Battery.isCritical ? SilkStyle.colorCrimson : SilkStyle.colorSilk
        anchors.verticalCenter: parent.verticalCenter
    }
}
