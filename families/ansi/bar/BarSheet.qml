import QtQuick
import qs.modules.ansi.style

// A status line with its ground, as its style draws it: on its edge, or on the desktop while that is arranged.
Item {
    id: root

    property string edge: "top"
    property string output: ""
    property var screen: null
    readonly property bool strip: AnsiBars.style === "strip"
    // The part with a ground, for the compositor's blur; none when each part stands alone.
    readonly property Item ground: root.strip ? root : AnsiBars.style === "float" ? box : null
    signal menu(var item, real at)

    height: AnsiBars.space
    Rectangle { anchors.fill: parent; visible: root.strip; color: Tui.ground }
    // The one line that parts it from the desktop.
    Rectangle {
        visible: root.strip && Tui.frame !== "none"
        y: root.edge === "top" ? parent.height - height : 0
        width: parent.width
        height: Tui.frame === "heavy" || Tui.frame === "block" ? 2 : 1
        color: Tui.line
    }
    TBox {
        id: box
        visible: AnsiBars.style === "float"
        tight: true
        x: AnsiBars.margin
        width: parent.width - x * 2
        y: root.edge === "top" ? AnsiBars.margin : 0
        height: AnsiBars.thickness
    }
    BarLine {
        x: root.strip ? Tui.cw : AnsiBars.style === "float" ? box.x + Tui.cw * 2 : AnsiBars.margin + Tui.cw
        width: Tui.snapW(parent.width - x * 2)
        height: Tui.ch
        y: root.strip ? AnsiBars.padding : (root.edge === "top" ? AnsiBars.margin : 0) + Math.round((AnsiBars.thickness - Tui.ch) / 2)
        output: root.output
        screen: root.screen
        edge: root.edge
        onMenu: (item, at) => root.menu(item, at)
    }
    TScan { anchors.fill: parent; visible: root.strip && strength > 0 }
}
