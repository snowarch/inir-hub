pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    property bool writable: true
    property bool isNew: true
    property bool isTask: false
    property string eventProvider: "local"
    property string selectedColor: ""
    property string selectedCalendarId: ""
    property string selectedListId: ""

    signal colorPicked(string hex)
    signal calendarPicked(string id)
    signal listPicked(string id)

    readonly property real d: CalendarStyle.density
    spacing: Math.round(10 * root.d)

    // 12 Google Calendar color swatches
    RowLayout {
        visible: root.writable
        Layout.fillWidth: true
        spacing: Math.round(10 * root.d)

        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: Math.round(3 * root.d)
            text: "palette"
            iconSize: Math.round(18 * root.d)
            color: CalendarStyle.subtext
        }

        Flow {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            Repeater {
                model: CalendarState.presetColors
                delegate: MouseArea {
                    id: cSw
                    required property var modelData
                    readonly property bool picked: root.selectedColor.toUpperCase() === String(modelData.hex).toUpperCase()
                    implicitWidth: Math.round(20 * root.d)
                    implicitHeight: implicitWidth
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.colorPicked(cSw.picked ? "" : String(modelData.hex))

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: CalendarStyle.resolveEventColor(cSw.modelData.hex)
                        border.width: cSw.picked ? 2 : 0
                        border.color: CalendarStyle.text
                        MaterialSymbol {
                            visible: cSw.picked
                            anchors.centerIn: parent
                            text: "check"
                            iconSize: Math.round(12 * root.d)
                            color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(cSw.modelData.hex))
                        }
                    }
                }
            }
        }
    }

    // Destination Calendar or Task List selector
    RowLayout {
        visible: root.writable
        Layout.fillWidth: true
        spacing: Math.round(10 * root.d)

        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: Math.round(5 * root.d)
            text: root.isTask ? "checklist" : "calendar_month"
            iconSize: Math.round(18 * root.d)
            color: CalendarStyle.subtext
        }

        Flow {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            Repeater {
                model: root.isTask ? CalendarState.taskLists : CalendarState.writableCalendars
                delegate: MouseArea {
                    id: destChip
                    required property var modelData
                    readonly property bool selected: root.isTask ? (root.selectedListId === modelData.id) : (root.selectedCalendarId === modelData.id)
                    readonly property color dotColor: CalendarStyle.resolveEventColor(modelData.color)
                    implicitWidth: dRow.implicitWidth + Math.round(14 * root.d)
                    implicitHeight: Math.round(28 * root.d)
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.isNew || root.eventProvider === modelData.provider
                    opacity: enabled ? 1.0 : 0.45
                    onClicked: {
                        if (root.isTask) root.listPicked(modelData.id)
                        else root.calendarPicked(modelData.id)
                    }

                    CalSquircle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusButton
                        color: destChip.selected ? CalendarStyle.tintFillHover(destChip.dotColor) : CalendarStyle.fill
                        strokeWidth: destChip.selected ? 1.5 : 0
                        strokeColor: destChip.dotColor

                        RowLayout {
                            id: dRow
                            anchors.centerIn: parent
                            spacing: Math.round(6 * root.d)

                            Rectangle {
                                width: Math.round(8 * root.d)
                                height: width
                                radius: width / 2
                                color: destChip.dotColor
                            }

                            StyledText {
                                text: {
                                    const base = String(destChip.modelData.name || "")
                                    const em = CalendarState.hideEmails ? "" : String(destChip.modelData.accountEmail || "")
                                    const multi = (destChip.modelData.provider === "google" && CalendarState.googleAccounts.length > 1)
                                        || (destChip.modelData.provider === "microsoft" && CalendarState.microsoftAccounts.length > 1)
                                    if (multi && em.length > 0 && base.indexOf("@") === -1) {
                                        return base + " · " + em.split("@")[0]
                                    }
                                    return base
                                }
                                color: CalendarStyle.text
                                font.family: CalendarStyle.fontLabel
                                font.pixelSize: CalendarStyle.typeCaption
                                font.weight: CalendarStyle.weight(destChip.selected ? Font.DemiBold : Font.Normal)
                            }

                            MaterialSymbol {
                                visible: destChip.modelData.provider !== "local"
                                text: destChip.modelData.provider === "microsoft" ? "mail" : (destChip.modelData.provider === "caldav" ? "dns" : "cloud")
                                iconSize: Math.round(12 * root.d)
                                color: CalendarStyle.subtext
                            }
                        }
                    }
                }
            }
        }
    }
}
