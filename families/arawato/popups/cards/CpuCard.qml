pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.state

ColumnLayout {
    spacing: 6

    readonly property real pct: Math.max(0, Math.min(1, ResourceUsage.cpuUsage ?? 0))
    readonly property int filled: Math.max(0, Math.min(20, Math.round(pct * 20)))

    Component.onCompleted: ArawatoMetrics.acquire(this)
    Component.onDestruction: ArawatoMetrics.release(this)

    RowLayout {
        Layout.fillWidth: true
        Text { text: Translation.tr("CPU LOAD"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        Item { Layout.fillWidth: true }
        Text { text: Math.round(pct * 100) + "%"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true }
    }

    Text {
        text: "[" + "█".repeat(filled) + "░".repeat(20 - filled) + "]"
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
}
