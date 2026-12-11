pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.arawato.style

Text {
    id: root

    property string outputName: ""

    text: DateTime.timeDisplay
    color: ArawatoStyle.bone
    font.family: ArawatoStyle.fontUi
    font.pixelSize: ArawatoStyle.textUi
}
