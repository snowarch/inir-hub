pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services.deferred
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    readonly property int itemCount: Array.isArray(Shelf.items) ? Shelf.items.length : 0

    Text {
        text: root.itemCount > 0 ? ("SHF·" + root.itemCount) : "SHF"
        color: root.itemCount > 0 ? ArawatoStyle.bone : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }
}
