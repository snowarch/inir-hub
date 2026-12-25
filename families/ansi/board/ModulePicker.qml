import QtQuick
import qs.modules.ansi.style
import qs.modules.ansi.modules
import qs.services

FocusScope {
    id: root
    property string current: ""
    readonly property string hovered: ModuleList.all[list.currentIndex]?.id ?? ""
    signal picked(string module)
    signal finished()
    focus: true
    Component.onCompleted: { list.currentIndex = Math.max(0, ModuleList.all.findIndex(item => item.id === root.current)); list.forceActiveFocus() }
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
            model: ModuleList.all.length
            onUsed: index => root.picked(ModuleList.all[index].id)
            delegate: TRow { words: ModuleList.title(ModuleList.all[index]?.id ?? ""); label: !(ModuleList.all[index]?.own ?? false); end: ModuleList.all[index]?.id === root.current ? "*" : "" }
        }
    }
}
