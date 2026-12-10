pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.arawato.style

Rectangle {
    id: chip
    property string label: ""
    property bool active: false
    property bool danger: false
    signal clicked()

    implicitWidth: chipTxt.implicitWidth + 8
    implicitHeight: 17
    color: chipMa.containsMouse
        ? ArawatoStyle.crimson
        : (chip.active ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
    border.width: 1
    border.color: (chip.active || chip.danger || chipMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

    Text {
        id: chipTxt
        anchors.centerIn: parent
        text: chip.label
        color: (chip.active || chipMa.containsMouse) ? ArawatoStyle.bone : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: Math.max(9, ArawatoStyle.textSmall - 1)
        font.bold: chip.active
    }

    MouseArea {
        id: chipMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
