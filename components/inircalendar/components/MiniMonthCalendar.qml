pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

CalPlate {
    id: root

    readonly property real d: CalendarStyle.density
    property int displayYear: CalendarState.currentYear
    property int displayMonth: CalendarState.currentMonth

    Connections {
        target: CalendarState
        function onSelectedDateKeyChanged(): void {
            root.displayYear = CalendarState.currentYear
            root.displayMonth = CalendarState.currentMonth
        }
    }

    readonly property var monthLabels: DateUtils.monthNames(CalendarState.uiLocale)
    readonly property var weekHeaders: DateUtils.weekdayNarrowNames(CalendarState.weekStartsMonday, CalendarState.uiLocale)
    readonly property var cells: DateUtils.buildMonthGrid(root.displayYear, root.displayMonth, CalendarState.weekStartsMonday, CalendarState.todayKey)

    radius: CalendarStyle.radiusCard
    color: CalendarStyle.fill
    implicitHeight: col.implicitHeight + Math.round(18 * root.d)

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Math.round(9 * root.d)
        spacing: Math.round(6 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(4 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: (root.monthLabels[root.displayMonth] ?? "") + " " + root.displayYear
                color: CalendarStyle.text
                font.family: CalendarStyle.fontTitle
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.DemiBold)
                elide: Text.ElideRight
            }

            CalIconButton {
                icon: "chevron_left"
                size: 24
                onClicked: {
                    const prev = DateUtils.addMonths(new Date(root.displayYear, root.displayMonth, 1), -1)
                    root.displayYear = prev.getFullYear()
                    root.displayMonth = prev.getMonth()
                }
            }

            CalIconButton {
                icon: "chevron_right"
                size: 24
                onClicked: {
                    const next = DateUtils.addMonths(new Date(root.displayYear, root.displayMonth, 1), 1)
                    root.displayYear = next.getFullYear()
                    root.displayMonth = next.getMonth()
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: Math.round(2 * root.d)
            columnSpacing: Math.round(2 * root.d)

            Repeater {
                model: root.weekHeaders
                delegate: StyledText {
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontLabel
                    font.pixelSize: CalendarStyle.typeCaption
                    font.weight: CalendarStyle.weight(Font.Medium)
                }
            }

            Repeater {
                model: root.cells
                delegate: MouseArea {
                    id: cellBtn
                    required property var modelData
                    readonly property bool isSelected: CalendarState.selectedDateKey === modelData.key
                    readonly property int eventCount: (CalendarState.eventsByDay[modelData.key] ?? []).length

                    Layout.fillWidth: true
                    implicitHeight: Math.round(24 * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CalendarState.selectDate(modelData.key)
                    onDoubleClicked: {
                        CalendarState.selectDate(modelData.key)
                        CalendarState.setView("day")
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.round(22 * root.d)
                        height: Math.round(22 * root.d)
                        radius: CalendarStyle.pillRadius(width)
                        color: {
                            if (cellBtn.modelData.isToday) return CalendarStyle.accentFill
                            if (cellBtn.isSelected) return CalendarStyle.fillActive
                            if (cellBtn.containsMouse) return CalendarStyle.fillHover
                            return "transparent"
                        }
                        border.width: cellBtn.isSelected && !cellBtn.modelData.isToday ? 1 : 0
                        border.color: CalendarStyle.accent

                        StyledText {
                            anchors.centerIn: parent
                            text: String(cellBtn.modelData.day)
                            font.family: CalendarStyle.fontNumbers
                            font.pixelSize: CalendarStyle.typeCaption
                            font.weight: CalendarStyle.weight(cellBtn.modelData.isToday || cellBtn.isSelected || (CalendarStyle.isAnsi && cellBtn.eventCount > 0) ? Font.Bold : Font.Normal)
                            font.underline: CalendarStyle.isAnsi && cellBtn.eventCount > 0 && !cellBtn.modelData.isToday
                            color: {
                                if (cellBtn.modelData.isToday) return CalendarStyle.inkOnAccentFill
                                if (CalendarStyle.isAnsi && cellBtn.eventCount > 0 && cellBtn.modelData.inMonth) return CalendarStyle.accent
                                if (cellBtn.modelData.inMonth) return CalendarStyle.text
                                return CalendarStyle.muted
                            }
                            opacity: cellBtn.modelData.inMonth || cellBtn.modelData.isToday ? 1.0 : 0.45
                        }

                        Rectangle {
                            visible: !CalendarStyle.isAnsi && cellBtn.eventCount > 0 && !cellBtn.modelData.isToday
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round(1 * root.d)
                            width: Math.round(4 * root.d)
                            height: width
                            radius: CalendarStyle.pillRadius(width)
                            color: CalendarStyle.accent
                        }
                    }
                }
            }
        }
    }
}
