pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("BATTERY")
    headerTrailing: Battery.available && Battery.energyRate > 0 ? (Battery.energyRate.toFixed(1) + "W") : ""

    readonly property int pct: Math.round((Battery.percentage ?? 0) * 100)
    readonly property int bars: Math.round(Math.max(0, Math.min(1, Battery.percentage ?? 0)) * 12)

    Item { Layout.fillHeight: true }

    Text {
        Layout.fillWidth: true
        text: !Battery.available ? "AC // DESKTOP" : (root.pct + "%" + (Battery.isCharging ? " +" : ""))
        color: Battery.isLowAndNotCharging ? ArawatoStyle.crimson : ArawatoStyle.bone
        font.family: ArawatoStyle.fontDisplay
        font.pixelSize: Math.max(22, Math.min(root.height * 0.36, root.width * 0.22))
    }

    Text {
        visible: Battery.available
        Layout.fillWidth: true
        text: "[" + "|".repeat(root.bars) + ".".repeat(Math.max(0, 12 - root.bars)) + "]"
        color: Battery.isCharging ? ArawatoStyle.ok : ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    Text {
        Layout.fillWidth: true
        text: !Battery.available
            ? Translation.tr("On external power")
            : (Battery.isCharging ? Translation.tr("Charging") : (Battery.isFull ? Translation.tr("Full") : Translation.tr("Discharging")))
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textMicro
        elide: Text.ElideRight
    }

    Item { Layout.fillHeight: true }
}
