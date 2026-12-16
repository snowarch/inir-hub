pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ColumnLayout {
    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        Text { text: Translation.tr("LINK"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        Item { Layout.fillWidth: true }
        Text {
            text: Network.ethernet ? "ETHERNET" : (Network.wifiEnabled ? (Network.wifiSsid || Network.wifiStatus.toUpperCase()) : "DISABLED")
            color: ArawatoStyle.bone
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Text { text: Translation.tr("SIGNAL"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        Item { Layout.fillWidth: true }
        Text {
            text: Network.ethernet ? "100% WIRE" : (Network.wifiEnabled ? Network.networkStrength + "%" : "—")
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }
    }
}
