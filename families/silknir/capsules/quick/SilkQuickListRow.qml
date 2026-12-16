pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.silknir.core

// Reusable compact selectable list row for Quick Panel lazy dropdowns (Wi-Fi, Bluetooth, Audio).
Rectangle {
    id: root

    property string iconName: ""
    property string label: ""
    property string trailingText: ""
    property bool active: false
    property color activeAccent: SilkStyle.colorAmber

    signal triggered()

    implicitHeight: 26
    radius: SilkStyle.radiusChip
    color: root.active
        ? ColorUtils.applyAlpha(root.activeAccent, 0.20)
        : (rowMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
    border.width: 1
    border.color: root.active ? root.activeAccent : SilkStyle.colorThread

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 6

        Text {
            visible: root.iconName.length > 0
            text: root.iconName
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeFootnote
            color: root.active ? root.activeAccent : SilkStyle.colorMute
        }

        Text {
            Layout.fillWidth: true
            text: root.label
            elide: Text.ElideRight
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            font.weight: root.active ? Font.DemiBold : Font.Normal
            color: root.active ? SilkStyle.colorSilk : SilkStyle.colorBone
        }

        Text {
            visible: root.trailingText.length > 0
            text: root.trailingText
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            color: root.active ? root.activeAccent : SilkStyle.colorMute
        }
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.triggered()
    }
}
