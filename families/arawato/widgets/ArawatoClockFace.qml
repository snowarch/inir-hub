pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("CLOCK")
    headerTrailing: Qt.formatDate(DateTime.clock.date, "ddd").toUpperCase()

    readonly property string timeFmt: (Config.options?.time?.secondPrecision ?? false) ? "HH:mm:ss" : String(Config.options?.time?.format || "hh:mm")

    Item { Layout.fillHeight: true }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: Qt.formatTime(DateTime.clock.date, root.timeFmt)
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontDisplay
        font.pixelSize: Math.max(24, Math.min(root.height * 0.44, root.width * 0.24))
        font.letterSpacing: 2
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: ArawatoStyle.crimsonDim
    }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: Qt.formatDate(DateTime.clock.date, "dd MMM yyyy").toUpperCase()
        color: ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        elide: Text.ElideRight
    }

    Item { Layout.fillHeight: true }
}
