pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    readonly property int pending: Updates.available ? Number(Updates.count ?? 0) : 0

    Text {
        text: root.pending > 0 ? ("PKG·" + root.pending) : "PKG"
        color: Updates.updateAdvised ? ArawatoStyle.crimson : (root.pending > 0 ? ArawatoStyle.bone : ArawatoStyle.mute)
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: root.pending > 0
    }
}
