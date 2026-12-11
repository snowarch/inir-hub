pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.arawato.style
import qs.modules.arawato.state

RowLayout {
    id: root
    property string outputName: ""

    readonly property var workspaceList: ArawatoState.workspacesFor(root.outputName)

    spacing: 4

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y < 0) ArawatoState.stepWorkspace(1)
            else if (event.angleDelta.y > 0) ArawatoState.stepWorkspace(-1)
            event.accepted = true
        }
    }

    Text { text: "["; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi }

    Repeater {
        model: root.workspaceList.length > 0 ? root.workspaceList : [{ idx: 1, focused: false }]

        delegate: Text {
            required property var modelData
            readonly property bool activeWs: Boolean(modelData?.focused)

            text: activeWs ? "●" : "○"
            color: activeWs ? ArawatoStyle.crimson : (wsMouse.containsMouse ? ArawatoStyle.bone : ArawatoStyle.mute)
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi

            MouseArea {
                id: wsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true
                    ArawatoState.switchWorkspace(modelData)
                }
            }
        }
    }

    Text { text: "]"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi }
}
