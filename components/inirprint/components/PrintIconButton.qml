pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

PrintButton {
    id: root

    property string materialIcon: "print"
    property int iconSize: Math.round(17 * PrinterStyle.density)
    implicitWidth: Math.round(30 * PrinterStyle.density)
    implicitHeight: implicitWidth
    quiet: true

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.materialIcon
        iconSize: root.iconSize
        fill: root.selected ? 1 : 0
        animateFill: true
        font.weight: root.selected || root.hovered ? PrinterStyle.weight(Font.DemiBold) : PrinterStyle.weight(Font.Normal)
        color: root.foreground
    }
}
