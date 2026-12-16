pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Lazy-loaded Clock & Monthly Calendar capsule body.
// Driven solely by DateTime.{timeDisplay, date} (SystemClock.Minutes, zero extra timers).
ColumnLayout {
    id: root

    property var targetScreen: null

    readonly property var calendarData: {
        // Bind to DateTime.date so the grid refreshes automatically at midnight without timers.
        const _dateKey = DateTime.date
        const now = new Date()
        const year = now.getFullYear()
        const month = now.getMonth()
        const today = now.getDate()
        const firstDay = (new Date(year, month, 1).getDay() + 6) % 7 // Monday = 0
        const daysInMonth = new Date(year, month + 1, 0).getDate()
        const monthLabel = Qt.formatDate(now, "MMMM yyyy")

        const cells = []
        for (let i = 0; i < firstDay; i++)
            cells.push({ label: "", isToday: false })
        for (let d = 1; d <= daysInMonth; d++)
            cells.push({ label: String(d), isToday: d === today })
        while (cells.length < 42)
            cells.push({ label: "", isToday: false })

        return {
            monthLabel: monthLabel.length > 0
                ? monthLabel.charAt(0).toUpperCase() + monthLabel.slice(1)
                : String(_dateKey),
            cells: cells
        }
    }

    readonly property var weekdayHeaders: [
        Translation.tr("Mo"),
        Translation.tr("Tu"),
        Translation.tr("We"),
        Translation.tr("Th"),
        Translation.tr("Fr"),
        Translation.tr("Sa"),
        Translation.tr("Su")
    ]

    spacing: 8

    // Time + Month header
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: DateTime.timeDisplay
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeTitle
            font.weight: Font.Medium
            color: SilkStyle.colorSilk
        }

        Item { Layout.fillWidth: true }

        Text {
            text: root.calendarData.monthLabel
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorAmber
            elide: Text.ElideRight
        }
    }

    // Full localized date string
    Text {
        Layout.fillWidth: true
        text: DateTime.date
        font.family: SilkStyle.fontBody
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorMute
        elide: Text.ElideRight
    }

    // Hairline divider
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: SilkStyle.colorThread
    }

    // 7-column weekday header
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        rowSpacing: 2
        columnSpacing: 2

        Repeater {
            model: root.weekdayHeaders

            Item {
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 18

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    font.weight: Font.Medium
                    color: SilkStyle.colorAmber
                }
            }
        }
    }

    // 7-column monthly day cells
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        rowSpacing: 2
        columnSpacing: 2

        Repeater {
            model: root.calendarData.cells

            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 20
                radius: SilkStyle.radiusChip
                color: modelData.isToday ? SilkStyle.colorCrimson : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.label
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeFootnote
                    font.weight: parent.modelData.isToday ? Font.DemiBold : Font.Normal
                    color: parent.modelData.isToday ? SilkStyle.colorSilk : SilkStyle.colorBone
                }
            }
        }
    }
}
