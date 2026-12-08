import QtQuick
import qs.services
import qs.modules.waffle.looks
import qs.modules.waffle.state

BarButton {
    id: root

    property string outputName: ""
    checked: WaffleState.taskViewOpen
    squeeze: true
    tip: Translation.tr("Task View")
    onClicked: {
        if (WaffleState.taskViewOpen) WaffleState.taskViewOpen = false
        else WaffleState.openTaskView(root.outputName)
    }

    LIcon {
        anchors.centerIn: parent
        name: "window-multiple"
        filled: root.checked
        size: Lattice.s(20)
    }
}
