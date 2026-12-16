pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("VITALS")
    headerTrailing: SystemInfo.hostname || "SYS"

    function bar(ratio: real): string {
        const r = Math.max(0, Math.min(1, Number.isFinite(ratio) ? ratio : 0))
        const f = Math.round(r * 10)
        return "[" + "|".repeat(f) + ".".repeat(Math.max(0, 10 - f)) + "]"
    }

    Item { Layout.fillHeight: true }

    Text {
        Layout.fillWidth: true
        readonly property real v: ResourceUsage.cpuUsage ?? 0
        text: "CPU " + root.bar(v) + " " + Math.round(v * 100) + "%"
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        elide: Text.ElideRight
    }

    Text {
        Layout.fillWidth: true
        readonly property real v: ResourceUsage.memoryUsedPercentage ?? 0
        text: "RAM " + root.bar(v) + " " + Math.round(v * 100) + "%"
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        elide: Text.ElideRight
    }

    Text {
        visible: Battery.available
        Layout.fillWidth: true
        readonly property real v: Battery.percentage ?? 0
        text: "BAT " + root.bar(v) + " " + Math.round(v * 100) + "%"
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        elide: Text.ElideRight
    }

    Item { Layout.fillHeight: true }
}
