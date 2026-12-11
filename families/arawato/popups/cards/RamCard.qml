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
    Component.onCompleted: ArawatoMetrics.acquire(this)
    Component.onDestruction: ArawatoMetrics.release(this)

    readonly property int ramPct: Math.round(Math.max(0, Math.min(1, ResourceUsage.memoryUsedPercentage)) * 100)
    readonly property int cpuPct: Math.round(Math.max(0, Math.min(1, ResourceUsage.cpuUsage)) * 100)
    readonly property int swapPct: Math.round(Math.max(0, Math.min(1, ResourceUsage.swapUsedPercentage)) * 100)

    Text {
        text: "RAM " + "█".repeat(Math.round(ramPct / 10)) + "░".repeat(10 - Math.round(ramPct / 10)) + " " + ramPct + "% (" + ArawatoMetrics.memoryUsedGbText + ")"
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
    Text {
        text: "SWP " + "█".repeat(Math.round(swapPct / 10)) + "░".repeat(10 - Math.round(swapPct / 10)) + " " + swapPct + "%"
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
    Text {
        text: "CPU " + "█".repeat(Math.round(cpuPct / 10)) + "░".repeat(10 - Math.round(cpuPct / 10)) + " " + cpuPct + "% · TMP " + ResourceUsage.maxTemp + "°C"
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
}
