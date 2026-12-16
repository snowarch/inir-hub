pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state
ColumnLayout {
    spacing: 6
    readonly property int pct: Math.round(Math.max(0, Math.min(1, Battery.percentage)) * 100)
    readonly property int cells: Math.round((pct / 100) * 16)

    RowLayout {
        Text {
            text: pct + "%"
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontDisplay
            font.pixelSize: ArawatoStyle.textUi * 2
        }
        Text {
            text: Battery.isCharging ? "CHARGING" : "DISCHARGING"
            color: ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi
        }
    }
    Text {
        text: "█".repeat(cells) + "░".repeat(16 - cells)
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
}
