pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: Translation.tr("UPTIME")
    headerTrailing: SystemInfo.hostname || ""

    readonly property int secs: Number(root.widget?.sessionSeconds ?? 0)
    readonly property int hrs: Math.floor(secs / 3600)
    readonly property int mins: Math.floor((secs % 3600) / 60)

    Item { Layout.fillHeight: true }

    Text {
        Layout.fillWidth: true
        text: String(root.hrs).padStart(2, "0") + "H " + String(root.mins).padStart(2, "0") + "M"
        color: ArawatoStyle.bone
        font.family: ArawatoStyle.fontDisplay
        font.pixelSize: Math.max(22, Math.min(root.height * 0.40, root.width * 0.22))
    }

    Text {
        Layout.fillWidth: true
        text: String(SystemInfo.distroName || "Linux").toUpperCase()
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textMicro
        elide: Text.ElideRight
    }

    Item { Layout.fillHeight: true }
}
