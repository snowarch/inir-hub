import QtQuick
import qs.modules.ansi.style
import qs.modules.ansi.modules
import qs.services

FocusScope {
    id: root
    property string current: ""
    property var offered: ModuleList.all
    readonly property string hovered: root.offered[list.currentIndex]?.id ?? ""
    signal picked(string module)
    signal finished()
    focus: true
    Component.onCompleted: { list.currentIndex = Math.max(0, root.offered.findIndex(item => item.id === root.current)); list.forceActiveFocus() }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) { root.finished(); event.accepted = true; return }
        event.accepted = list.key(event)
    }
    MouseArea { anchors.fill: parent }
    TFrame {
        anchors.fill: parent
        ground: true
        groundColor: Tui.bg
        focused: true
        padX: 0
        title: Translation.tr("Module")
        TList {
            id: list
            anchors.fill: parent
            focus: true
            total: root.offered.length
            onUsed: index => root.picked(root.offered[index].id)
            delegate: TRow { words: ModuleList.title(root.offered[index]?.id ?? ""); label: !(root.offered[index]?.own ?? false); end: root.offered[index]?.id === root.current ? "*" : "" }
        }
    }
}
