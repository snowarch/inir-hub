import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.waffle.looks
import qs.modules.waffle.state

BarButton {
    id: root

    checked: WaffleState.taskViewOpen
    squeeze: true
    tip: Translation.tr("Task View")
    onClicked: ShellExec.ipc("taskview", "toggle")

    LIcon {
        anchors.centerIn: parent
        name: "window-multiple"
        filled: root.checked
        size: Lattice.s(20)
    }
}
