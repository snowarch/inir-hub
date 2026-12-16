pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ColumnLayout {
    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        Text { text: String(Weather.data?.city || Translation.tr("WEATHER")).toUpperCase(); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        Item { Layout.fillWidth: true }
        Text { text: String(Weather.data?.temp ?? "--°"); color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textTitle; font.bold: true }
    }

    Text {
        visible: String(Weather.data?.condition ?? "").length > 0
        text: String(Weather.data?.condition ?? "")
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
    }
}
