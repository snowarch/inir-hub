pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state
ColumnLayout {
    id: root
    spacing: 6
    readonly property date now: DateTime.clock.date
    readonly property int today: now.getDate()
    readonly property int daysInMonth: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: Qt.formatDate(root.now, "MMMM yyyy").toUpperCase()
        color: ArawatoStyle.crimson
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textUi
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 4
        rowSpacing: 4

        Repeater {
            model: root.daysInMonth
            delegate: Rectangle {
                required property int index
                readonly property int dayNum: index + 1
                Layout.fillWidth: true
                height: 22
                color: dayNum === root.today ? ArawatoStyle.crimson : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: dayNum < 10 ? "0" + dayNum : String(dayNum)
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                }
            }
        }
    }
}
