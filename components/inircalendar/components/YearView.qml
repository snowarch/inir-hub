pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

Flickable {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property int year: CalendarState.currentYear
    readonly property var monthLabels: DateUtils.monthNames(CalendarState.uiLocale)
    readonly property var weekHeaders: DateUtils.weekdayNarrowNames(CalendarState.weekStartsMonday, CalendarState.uiLocale)
    readonly property int gridCols: root.width >= Math.round(820 * root.d) ? 4 : (root.width >= Math.round(560 * root.d) ? 3 : 2)

    clip: true
    contentWidth: width
    contentHeight: yearGrid.implicitHeight + Math.round(12 * root.d)
    boundsBehavior: Flickable.StopAtBounds

    GridLayout {
        id: yearGrid
        width: root.width
        columns: root.gridCols
        columnSpacing: Math.round(10 * root.d)
        rowSpacing: Math.round(10 * root.d)

        Repeater {
            model: 12
            delegate: CalPlate {
                id: monthCard
                required property int index
                readonly property var cells: DateUtils.buildMonthGrid(root.year, index, CalendarState.weekStartsMonday, CalendarState.todayKey)

                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + Math.round(18 * root.d)
                radius: CalendarStyle.radiusCard
                color: CalendarStyle.fill

                ColumnLayout {
                    id: cardCol
                    anchors.fill: parent
                    anchors.margins: Math.round(9 * root.d)
                    spacing: Math.round(5 * root.d)

                    MouseArea {
                        Layout.fillWidth: true
                        implicitHeight: Math.round(22 * root.d)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            CalendarState.selectDate(root.year + "-" + DateUtils.pad2(monthCard.index + 1) + "-01")
                            CalendarState.setView("month")
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.monthLabels[monthCard.index] ?? ""
                            color: CalendarState.currentMonth === monthCard.index ? CalendarStyle.accent : CalendarStyle.text
                            font.family: CalendarStyle.fontTitle
                            font.pixelSize: CalendarStyle.typeLabel
                            font.weight: CalendarStyle.weight(Font.Bold)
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
                            }
                        }

                        Repeater {
                            model: monthCard.cells
                            delegate: MouseArea {
                                id: dayItem
                                required property var modelData
                                readonly property int evCount: modelData.inMonth ? (CalendarState.eventsByDay[modelData.key] ?? []).length : 0
                                readonly property bool selected: CalendarState.selectedDateKey === modelData.key

                                Layout.fillWidth: true
                                implicitHeight: Math.round(22 * root.d)
                                enabled: modelData.inMonth
                                hoverEnabled: modelData.inMonth
                                cursorShape: modelData.inMonth ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!modelData.inMonth) return
                                    CalendarState.selectDate(modelData.key)
                                    if (dayItem.evCount > 0) CalendarState.openDayPopover(modelData.key)
                                }
                                onDoubleClicked: {
                                    if (!modelData.inMonth) return
                                    CalendarState.selectDate(modelData.key)
                                    CalendarState.setView("day")
                                }

                                Rectangle {
                                    visible: dayItem.modelData.inMonth
                                    anchors.centerIn: parent
                                    width: Math.round(20 * root.d)
                                    height: width
                                    radius: CalendarStyle.pillRadius(width)
                                    color: {
                                        if (dayItem.modelData.isToday) return CalendarStyle.accentFill
                                        if (dayItem.selected) return CalendarStyle.fillActive
                                        if (dayItem.containsMouse) return CalendarStyle.fillHover
                                        return "transparent"
                                    }

                                    StyledText {
                                        anchors.centerIn: parent
                                        text: String(dayItem.modelData.day)
                                        font.family: CalendarStyle.fontNumbers
                                        font.pixelSize: CalendarStyle.typeCaption
                                        font.weight: CalendarStyle.weight(dayItem.modelData.isToday || dayItem.evCount > 0 ? Font.Bold : Font.Normal)
                                        color: dayItem.modelData.isToday ? CalendarStyle.inkOnAccentFill : CalendarStyle.text
                                    }

                                    Rectangle {
                                        visible: dayItem.evCount > 0 && !dayItem.modelData.isToday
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
        }
    }
}
