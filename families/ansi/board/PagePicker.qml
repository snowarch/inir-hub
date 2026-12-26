pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.ansi.style
import qs.modules.ansi.state
import qs.modules.ansi.modules
import "../state/Layouts.js" as Layouts

// What a new page starts as: each template drawn small, its panes where they will stand.
FocusScope {
    id: root
    property int at: 0
    property var templates: AnsiState.templates
    property string title: Translation.tr("New page")
    property int across: Math.max(1, Math.min(root.templates.length, Math.floor((Tui.cols(root.width) - 2) / 24)))
    readonly property int down: Math.ceil(root.templates.length / root.across)
    signal picked(var page)
    signal finished()
    implicitHeight: (root.down * 9 + 1) * Tui.ch
    focus: true
    Component.onCompleted: root.forceActiveFocus()
    Keys.onPressed: event => {
        const many = root.templates.length
        const by = event.key === Qt.Key_Left || event.key === Qt.Key_H || event.key === Qt.Key_Backtab ? -1 : event.key === Qt.Key_Right || event.key === Qt.Key_L || event.key === Qt.Key_Tab ? 1
            : event.key === Qt.Key_Up || event.key === Qt.Key_K ? -root.across : event.key === Qt.Key_Down || event.key === Qt.Key_J ? root.across : 0
        event.accepted = true
        if (event.key === Qt.Key_Escape) root.finished()
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.picked(root.templates[root.at])
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) { if (event.key - Qt.Key_1 < many) root.picked(root.templates[event.key - Qt.Key_1]) }
        else if (by !== 0) root.at = Math.abs(by) === 1 ? (root.at + by + many) % many : Math.max(0, Math.min(many - 1, root.at + by))
    }
    MouseArea { anchors.fill: parent }
    TFrame {
        anchors.fill: parent
        ground: true
        groundColor: Tui.bg
        focused: true
        title: root.title
        Repeater {
            model: root.templates
            THand {
                id: tile
                required property var modelData
                required property int index
                readonly property bool here: root.at === tile.index
                readonly property var place: Layouts.place(tile.modelData.root, 22, 7, 0)
                x: (tile.index % root.across) * 24 * Tui.cw
                y: Math.floor(tile.index / root.across) * 9 * Tui.ch
                width: Tui.cw * 22
                height: Tui.ch * 8
                Accessible.role: Accessible.Button
                // A page has the name it is given; a home, words of the shell.
                readonly property string name: tile.modelData.title ? Tui.say(Translation.tr(tile.modelData.title)) : tile.modelData.name
                Accessible.name: tile.name
                onOverChanged: if (tile.over) root.at = tile.index
                onClicked: root.picked(tile.modelData)
                Repeater {
                    model: tile.place.leaves
                    Rectangle {
                        id: pane
                        required property var modelData
                        x: pane.modelData.x * Tui.cw
                        y: pane.modelData.y * Tui.ch
                        width: pane.modelData.w * Tui.cw - Math.round(Tui.cw / 4)
                        height: pane.modelData.h * Tui.ch - Math.round(Tui.cw / 4)
                        color: tile.here ? Tui.cursorRow : Tui.track
                        TText {
                            x: Math.round(Tui.cw / 2)
                            y: Math.floor((parent.height - Tui.ch) / 2)
                            width: parent.width - Tui.cw
                            horizontalAlignment: Text.AlignHCenter
                            label: true
                            say: ModuleList.title(pane.modelData.module)
                            color: tile.here ? Tui.fg : Tui.soft
                        }
                    }
                }
                Rectangle { y: Tui.ch * 7; width: parent.width; height: Tui.ch; color: tile.here ? Tui.accent : "transparent" }
                TText { y: Tui.ch * 7; width: parent.width; horizontalAlignment: Text.AlignHCenter; say: (tile.index + 1) + ":" + tile.name; font.bold: tile.here; color: tile.here ? Tui.inkOnAccent : Tui.fg }
            }
        }
    }
}
