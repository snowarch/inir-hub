pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    readonly property int msgCount: Ai.messageIDs ? Ai.messageIDs.length : 0

    Text {
        text: Ai._pendingRequest ? "●THINK" : (root.msgCount > 0 ? ("AI·" + root.msgCount) : "AI")
        color: Ai._pendingRequest ? ArawatoStyle.crimson : (root.msgCount > 0 ? ArawatoStyle.bone : ArawatoStyle.mute)
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: Ai._pendingRequest
    }
}
