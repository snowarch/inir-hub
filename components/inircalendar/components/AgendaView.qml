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
    readonly property bool searching: String(CalendarState.activeSearchQuery || "").trim().length > 0

    readonly property var groupedDays: {
        const list = CalendarState.filteredEvents ?? []
        const startKey = root.searching ? "1970-01-01" : CalendarState.selectedDateKey
        const maxDate = DateUtils.dateKey(DateUtils.addDays(CalendarState.selectedDate, 90))
        const map = {}
        const keys = []

        for (let i = 0; i < list.length; i++) {
            const ev = list[i]
            const k = String(ev.start || "").substring(0, 10)
            if (k.length < 10) continue
            if (!root.searching && (k < startKey || k > maxDate)) continue
            if (!map[k]) {
                map[k] = []
                keys.push(k)
            }
            map[k].push(ev)
        }
        keys.sort()

        const out = []
        for (let j = 0; j < keys.length; j++) {
            const dk = keys[j]
            const dt = DateUtils.parseDateKey(dk)
            out.push({
                key: dk,
                isToday: dk === CalendarState.todayKey,
                label: DateUtils.formatFullDate(dt, CalendarState.uiLocale) || dk,
                events: map[dk]
            })
        }
        return out
    }

    // Empty state
    ColumnLayout {
        visible: root.groupedDays.length === 0
        anchors.centerIn: parent
        spacing: Math.round(10 * root.d)

        MaterialSymbol {
            Layout.alignment: Qt.AlignHCenter
            text: root.searching ? "search_off" : "event_available"
            iconSize: Math.round(42 * root.d)
            color: CalendarStyle.muted
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: root.searching
                ? Translation.tr("No events match \"%1\"").arg(CalendarState.activeSearchQuery)
                : Translation.tr("No upcoming events in the next 90 days")
            color: CalendarStyle.text
            font.family: CalendarStyle.fontTitle
            font.pixelSize: CalendarStyle.typeHeadline
            font.weight: CalendarStyle.weight(Font.DemiBold)
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Math.round(8 * root.d)

            CalButton {
                visible: root.searching
                text: Translation.tr("Clear search")
                icon: "close"
                onClicked: CalendarState.searchQuery = ""
            }

            CalButton {
                primary: true
                text: Translation.tr("New event")
                icon: "add"
                onClicked: CalendarState.openNewEvent(CalendarState.selectedDateKey, 9)
            }
        }
    }

    ListView {
        id: agendaList
        visible: root.groupedDays.length > 0
        anchors.fill: parent
        clip: true
        spacing: Math.round(12 * root.d)
        model: root.groupedDays

        delegate: ColumnLayout {
            id: dayGroup
            required property var modelData
            width: agendaList.width
            spacing: Math.round(6 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    text: dayGroup.modelData.label
                    color: dayGroup.modelData.isToday ? CalendarStyle.accent : CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeLabel
                    font.weight: CalendarStyle.weight(Font.Bold)
                }

                CalSquircle {
                    visible: dayGroup.modelData.isToday
                    implicitWidth: todayTag.implicitWidth + Math.round(12 * root.d)
                    implicitHeight: Math.round(20 * root.d)
                    radius: CalendarStyle.compactRadius(10)
                    color: CalendarStyle.accentFill

                    StyledText {
                        id: todayTag
                        anchors.centerIn: parent
                        text: Translation.tr("Today")
                        color: CalendarStyle.inkOnAccentFill
                        font.family: CalendarStyle.fontLabel
                        font.pixelSize: CalendarStyle.typeCaption
                        font.weight: CalendarStyle.weight(Font.DemiBold)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: CalendarStyle.hairline
                    opacity: 0.5
                }
            }

            Repeater {
                model: dayGroup.modelData.events
                delegate: MouseArea {
                    id: evRow
                    required property var modelData
                    readonly property color c: CalendarStyle.resolveEventColor(modelData.color)

                    Layout.fillWidth: true
                    implicitHeight: rowContent.implicitHeight + Math.round(18 * root.d)
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            const pt = evRow.mapToItem(null, mouse.x, mouse.y)
                            CalendarState.openContextMenu(modelData, pt.x, pt.y)
                        } else {
                            CalendarState.openEventPreview(modelData)
                        }
                    }

                    CalPlate {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusTile
                        color: evRow.containsMouse ? CalendarStyle.fillHover : CalendarStyle.fill

                        RowLayout {
                            id: rowContent
                            anchors.fill: parent
                            anchors.margins: Math.round(9 * root.d)
                            spacing: Math.round(12 * root.d)

                            Rectangle {
                                Layout.fillHeight: true
                                implicitWidth: Math.round(4 * root.d)
                                radius: Math.round(2 * root.d)
                                color: evRow.c
                            }

                            StyledText {
                                Layout.preferredWidth: Math.round(94 * root.d)
                                text: evRow.modelData.allDay
                                    ? Translation.tr("All day")
                                    : (DateUtils.formatTime(evRow.modelData.start, CalendarState.use24Hour) + " – " + DateUtils.formatTime(evRow.modelData.end, CalendarState.use24Hour))
                                color: CalendarStyle.subtext
                                font.family: CalendarStyle.fontNumbers
                                font.pixelSize: CalendarStyle.typeMeta
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(2 * root.d)

                                StyledText {
                                    Layout.fillWidth: true
                                    text: String(evRow.modelData.title || "")
                                    color: CalendarStyle.text
                                    font.family: CalendarStyle.fontMain
                                    font.pixelSize: CalendarStyle.typeBody
                                    font.weight: CalendarStyle.weight(Font.DemiBold)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    visible: String(evRow.modelData.location || "").length > 0 || String(evRow.modelData.description || "").length > 0
                                    Layout.fillWidth: true
                                    text: String(evRow.modelData.location || "").length > 0
                                        ? String(evRow.modelData.location)
                                        : String(evRow.modelData.description || "")
                                    color: CalendarStyle.subtext
                                    font.family: CalendarStyle.fontMain
                                    font.pixelSize: CalendarStyle.typeCaption
                                    elide: Text.ElideRight
                                }
                            }

                            CalIconButton {
                                readonly property string mLink: DateUtils.extractMeetingLink(evRow.modelData.location, evRow.modelData.description)
                                visible: mLink.length > 0
                                icon: "videocam"
                                active: true
                                size: 28
                                onClicked: Qt.openUrlExternally(mLink)
                            }

                            StyledText {
                                text: String(evRow.modelData.calendarName || "")
                                color: CalendarStyle.muted
                                font.family: CalendarStyle.fontLabel
                                font.pixelSize: CalendarStyle.typeCaption
                            }
                        }
                    }
                }
            }
        }
    }
}
