pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.arawato.style
import qs.modules.arawato.state

RowLayout {
    id: root

    property string outputName: ""

    readonly property real pct: Math.max(0, Math.min(1, ArawatoMetrics.memoryUsedPercentage))
    readonly property int filledCells: Math.max(0, Math.min(4, Math.round(pct * 4)))
    readonly property string barText: "▕" + "█".repeat(filledCells) + "░".repeat(4 - filledCells)

    spacing: 5

    function syncKeepAlive(): void {
        if (root.visible && ArawatoState.worn)
            ArawatoMetrics.acquire(root)
        else
            ArawatoMetrics.release(root)
    }

    Component.onCompleted: syncKeepAlive()
    Component.onDestruction: ArawatoMetrics.release(root)
    onVisibleChanged: syncKeepAlive()

    Connections {
        target: ArawatoState
        function onWornChanged(): void {
            root.syncKeepAlive()
        }
    }

    Text {
        text: ArawatoMetrics.memoryUsedGbText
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
