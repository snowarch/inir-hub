pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.arawato.style

Text {
    id: root
    property string outputName: ""

    readonly property int count: Array.from(ArawatoStyle.cfg?.notes?.items ?? []).length
    text: "[" + count + "]"
    color: count > 0 ? ArawatoStyle.crimson : ArawatoStyle.mute
    font.family: ArawatoStyle.fontUi
    font.pixelSize: ArawatoStyle.textUi
}
