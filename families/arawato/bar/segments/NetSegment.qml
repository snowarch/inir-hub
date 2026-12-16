pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""

    readonly property bool online: Network.ethernet || Network.wifiStatus === "connected" || Network.wifiStatus === "limited"
    readonly property string labelText: Network.ethernet
        ? "ETH"
        : (Network.wifiEnabled ? (online ? (Network.networkStrength + "%") : "SCAN") : "OFF")

    spacing: 4

    Text {
        text: root.online ? "●" : "○"
        color: root.online ? ArawatoStyle.crimson : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    Text {
        text: root.labelText
        color: root.online ? ArawatoStyle.bone : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }
}
