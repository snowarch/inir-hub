pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.arawato.style

Rectangle {
    id: btn
    property string label: ""
    property bool active: false
    property bool accent: false
    signal clicked()

    implicitWidth: btnTxt.implicitWidth + 12
    implicitHeight: 22
    color: btnMa.containsMouse
        ? ArawatoStyle.crimson
        : (btn.active ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
    border.width: 1
    border.color: (btn.active || btn.accent || btnMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

    Text {
        id: btnTxt
        anchors.centerIn: parent
        text: btn.label
        color: (btn.active || btnMa.containsMouse) ? ArawatoStyle.bone : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: btn.active
    }

    MouseArea {
        id: btnMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
