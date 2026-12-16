pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    Text {
        text: Vpn.connected ? "VPN:ON" : "VPN"
        color: Vpn.connected ? ArawatoStyle.ok : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: Vpn.connected
    }
}
