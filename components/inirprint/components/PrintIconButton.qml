pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

PrintButton {
    id: root

    property string materialIcon: "print"
    property int iconSize: Math.round(17 * PrinterStyle.density)
    readonly property var ansiGlyphMap: ({
        refresh: "r",
        open_in_new: "win",
        close_fullscreen: "ovl",
        keep: "pin",
        close: "x",
        add: "+",
        remove: "-",
        delete: "del",
        content_copy: "cp",
        play_arrow: "|>",
        pause: "||",
        stop: "[]",
        replay: "re",
        folder_open: "dir",
        search: "/",
        chevron_left: "<",
        chevron_right: ">",
        visibility: "eye",
        tune: "cfg"
    })
    readonly property string ansiTag: root.ansiGlyphMap[root.materialIcon] ?? "*"

    implicitWidth: PrinterStyle.isAnsi
        ? Math.max(Math.round(30 * PrinterStyle.density), ansiFace.implicitWidth + 10)
        : Math.round(30 * PrinterStyle.density)
    implicitHeight: Math.round((PrinterStyle.isAnsi ? 26 : 30) * PrinterStyle.density)
    quiet: true

    Text {
        id: ansiFace
        visible: PrinterStyle.isAnsi
        anchors.centerIn: parent
        text: `[${root.ansiTag}]`
        textFormat: Text.PlainText
        color: root.foreground
        font.family: PrinterStyle.fontMono
        font.pixelSize: PrinterStyle.typeCaption
        font.weight: root.selected || root.hovered ? Font.Bold : Font.Normal
        renderType: Text.NativeRendering
    }

    MaterialSymbol {
        visible: !PrinterStyle.isAnsi
        anchors.centerIn: parent
        text: root.materialIcon
        iconSize: root.iconSize
        fill: root.selected ? 1 : 0
        animateFill: true
        font.weight: root.selected || root.hovered ? PrinterStyle.weight(Font.DemiBold) : PrinterStyle.weight(Font.Normal)
        color: root.foreground
    }
}
