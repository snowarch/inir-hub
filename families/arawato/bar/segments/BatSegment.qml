pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root

    property string outputName: ""

    readonly property real pct: Math.max(0, Math.min(1, Battery.percentage))
    readonly property int percentInt: Math.round(pct * 100)
    readonly property int filledCells: Math.max(0, Math.min(5, Math.round(pct * 5)))
    readonly property string barText: "[" + "▮".repeat(filledCells) + "▯".repeat(5 - filledCells) + "]"

    spacing: 5

    Text {
        text: root.percentInt + (Battery.isCharging ? "%+" : "%")
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }

    Text {
        text: root.barText
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
}
