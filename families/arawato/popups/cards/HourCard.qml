pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

ColumnLayout {
    id: root
    spacing: 7

    property int monthOffset: 0
    readonly property date todayDate: DateTime.clock.date
    readonly property date viewDate: new Date(todayDate.getFullYear(), todayDate.getMonth() + monthOffset, 1)
    readonly property int viewYear: viewDate.getFullYear()
    readonly property int viewMonth: viewDate.getMonth()
    readonly property int daysInMonth: new Date(viewYear, viewMonth + 1, 0).getDate()
    readonly property int firstWeekday: (new Date(viewYear, viewMonth, 1).getDay() + 6) % 7 // Mon=0
    readonly property bool isCurrentMonth: viewYear === todayDate.getFullYear() && viewMonth === todayDate.getMonth()
    readonly property var upcomingEvents: {
        const _dep = Events.list ? Events.list.length : 0
        return Events.getUpcomingEvents(14).slice(0, 6)
    }

    function addQuickEvent(): void {
        const title = evInput.text.trim()
        if (title.length === 0) return
        Events.addEvent(title, "", new Date(), "general", "normal", 0, "none")
        evInput.text = ""
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        MainMenuBtn { label: "◀"; onClicked: root.monthOffset -= 1 }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDate(root.viewDate, "MMMM yyyy").toUpperCase()
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textUi
            font.bold: true
        }
        MainMenuBtn { visible: root.monthOffset !== 0; label: "[●]"; onClicked: root.monthOffset = 0 }
        MainMenuBtn { label: "▶"; onClicked: root.monthOffset += 1 }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 3
        rowSpacing: 3

        Repeater {
            model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
            delegate: Text {
                required property string modelData
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
            }
        }

        Repeater {
            model: root.firstWeekday + root.daysInMonth
            delegate: Rectangle {
                id: dayCell
                required property int index
                readonly property int dayNum: index - root.firstWeekday + 1
                readonly property bool validDay: dayNum >= 1
                readonly property bool isToday: validDay && root.isCurrentMonth && dayNum === root.todayDate.getDate()
                Layout.fillWidth: true
                height: 22
                color: isToday ? ArawatoStyle.crimson : (validDay ? ArawatoStyle.carbon : "transparent")
                border.width: validDay ? 1 : 0
                border.color: isToday ? ArawatoStyle.crimson : ArawatoStyle.dim
                Text {
                    visible: dayCell.validDay
                    anchors.centerIn: parent
                    text: dayCell.dayNum < 10 ? "0" + dayCell.dayNum : String(dayCell.dayNum)
                    color: dayCell.isToday ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    font.bold: dayCell.isToday
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: evCol.implicitHeight + 12
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.dim

        ColumnLayout {
            id: evCol
            anchors.fill: parent
            anchors.margins: 6
            spacing: 4

            Text {
                text: "┤ " + Translation.tr("UPCOMING EVENTS") + " (" + root.upcomingEvents.length + ") ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: evInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 4; spacing: 4
                    TextInput {
                        id: evInput; Layout.fillWidth: true; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; selectByMouse: true
                        Keys.onReturnPressed: root.addQuickEvent()
                        Keys.onEnterPressed: root.addQuickEvent()
                        Text { visible: evInput.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("QUICK EVENT TODAY + ENTER..."); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
                    }
                    MainMenuBtn { label: "[+]"; accent: true; onClicked: root.addQuickEvent() }
                }
            }

            Text {
                visible: root.upcomingEvents.length === 0
                text: Translation.tr("  [NO UPCOMING EVENTS]")
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
            }

            Repeater {
                model: root.upcomingEvents
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        Layout.fillWidth: true
                        text: "▸ " + String(modelData?.title ?? "Event")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textMicro
                        elide: Text.ElideRight
                    }
                    Text {
                        text: "×"
                        color: evDelMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        MouseArea { id: evDelMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (modelData?.id !== undefined) Events.removeEvent(modelData.id) }
                    }
                }
            }
        }
    }
}
