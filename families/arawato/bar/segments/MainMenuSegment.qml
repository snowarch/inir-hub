pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 6

    // Red
    Text {
        text: Network.ethernet
            ? "⇅ETH"
            : (Network.wifiEnabled
                ? ("⇅" + (Network.wifiStatus === "connected" || Network.wifiStatus === "limited" ? Network.networkStrength + "%" : "—"))
                : "⇅OFF")
        color: (Network.ethernet || Network.wifiStatus === "connected") ? ArawatoStyle.bone : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    // Bluetooth
    Text {
        visible: BluetoothStatus.available
        text: !BluetoothStatus.enabled
            ? "ᛒOFF"
            : (BluetoothStatus.connected ? ("ᛒ" + BluetoothStatus.activeDeviceCount) : "ᛒON")
        color: BluetoothStatus.connected ? ArawatoStyle.crimson : (BluetoothStatus.enabled ? ArawatoStyle.bone : ArawatoStyle.mute)
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    // Audio salida
    Text {
        readonly property bool muted: Audio.sink?.audio?.muted ?? false
        text: muted ? "♪MUTE" : ("♪" + Math.round(Audio.value * 100) + "%")
        color: muted ? ArawatoStyle.mute : ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }

    // Micrófono silenciado (solo cuando está muteado para no saturar)
    Text {
        visible: Audio.micMuted
        text: "⊘MIC"
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }
}
