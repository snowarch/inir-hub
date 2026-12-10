pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.arawato.style

Rectangle {
    id: sld
    property real value: 0.0
    property real maxVal: 1.0
    signal moved(real newValue)

    implicitHeight: 14
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: sldMa.containsMouse || sldMa.pressed ? ArawatoStyle.crimson : ArawatoStyle.dim

    readonly property real ratio: Math.max(0.0, Math.min(1.0, sld.maxVal > 0 ? sld.value / sld.maxVal : 0.0))

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 2
        width: Math.max(0, (parent.width - 4) * sld.ratio)
        color: ArawatoStyle.crimson
    }

    MouseArea {
        id: sldMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function applyPos(mx: real): void {
            const r = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)))
            sld.moved(r * sld.maxVal)
        }
        onPressed: mouse => applyPos(mouse.x)
        onPositionChanged: mouse => { if (pressed) applyPos(mouse.x) }
    }
}
