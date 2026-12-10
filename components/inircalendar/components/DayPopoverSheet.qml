pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

Item {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property string dayKey: CalendarState.dayPopoverKey || CalendarState.selectedDateKey
    readonly property var dayEvents: CalendarState.eventsByDay[root.dayKey] ?? []
    readonly property string dayLabel: DateUtils.formatFullDate(DateUtils.parseDateKey(root.dayKey), CalendarState.uiLocale) || root.dayKey
    property bool entered: false

    Component.onCompleted: root.entered = true

    Rectangle {
        anchors.fill: parent
        color: CalendarStyle.surface
        opacity: root.entered ? 0.62 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: CalendarState.dayPopoverOpen = false
    }

    CalPlate {
        anchors.centerIn: parent
        width: Math.min(root.width - Math.round(48 * root.d), Math.round(440 * root.d))
        height: Math.min(root.height - Math.round(64 * root.d), Math.round(460 * root.d))
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.94

        transform: Translate {
            y: root.entered ? 0 : Math.round(12 * root.d)
            Behavior on y {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
            }
        }
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
            spacing: Math.round(12 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: root.dayLabel
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeHeadline
                    font.weight: CalendarStyle.weight(Font.Bold)
                    elide: Text.ElideRight
                }

                CalIconButton {
                    icon: "content_copy"
                    tooltip: Translation.tr("Copy day agenda")
                    size: 28
                    onClicked: CalendarState.copyDayAgenda(root.dayKey)
                }

                CalIconButton {
                    icon: "close"
                    size: 28
                    onClicked: CalendarState.dayPopoverOpen = false
                }
            }

            ListView {
                id: evList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Math.round(6 * root.d)
                model: root.dayEvents

                delegate: MouseArea {
                    id: row
                    required property var modelData
                    readonly property color c: CalendarStyle.resolveEventColor(modelData.color)

                    width: evList.width
                    height: Math.round(48 * root.d)
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            const pt = row.mapToItem(null, mouse.x, mouse.y)
                            CalendarState.openContextMenu(modelData, pt.x, pt.y)
                        } else {
                            CalendarState.dayPopoverOpen = false
                            CalendarState.openEventPreview(modelData)
                        }
                    }

                    CalPlate {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusTile
                        color: row.containsMouse ? CalendarStyle.fillHover : CalendarStyle.fill

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(8 * root.d)
                            spacing: Math.round(10 * root.d)

                            Rectangle {
                                Layout.fillHeight: true
                                implicitWidth: Math.round(4 * root.d)
                                radius: Math.round(2 * root.d)
                                color: row.c
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(2 * root.d)

                                StyledText {
                                    Layout.fillWidth: true
                                    text: String(row.modelData.title || "")
                                    color: CalendarStyle.text
                                    font.family: CalendarStyle.fontMain
                                    font.pixelSize: CalendarStyle.typeLabel
                                    font.weight: CalendarStyle.weight(Font.DemiBold)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: (row.modelData.allDay
                                        ? Translation.tr("All day")
                                        : (DateUtils.formatTime(row.modelData.start, CalendarState.use24Hour) + " – " + DateUtils.formatTime(row.modelData.end, CalendarState.use24Hour)))
                                        + " · " + String(row.modelData.calendarName || "")
                                    color: CalendarStyle.subtext
                                    font.family: CalendarStyle.fontMain
                                    font.pixelSize: CalendarStyle.typeCaption
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                CalButton {
                    text: Translation.tr("Open day view")
                    icon: "view_day"
                    onClicked: {
                        CalendarState.selectDate(root.dayKey)
                        CalendarState.setView("day")
                        CalendarState.dayPopoverOpen = false
                    }
                }

                Item { Layout.fillWidth: true }

                CalButton {
                    primary: true
                    icon: "add"
                    text: Translation.tr("New event")
                    onClicked: CalendarState.openNewEvent(root.dayKey, 9)
                }
            }
        }
    }
}
