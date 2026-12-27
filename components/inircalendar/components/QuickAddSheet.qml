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
    property string query: ""
    property bool entered: false
    readonly property var parsed: DateUtils.parseQuickInput(root.query, CalendarState.selectedDate)

    Component.onCompleted: {
        root.entered = true
        quickInput.forceActiveFocus()
    }

    function createNow(): void {
        const p = root.parsed
        if (!p || !p.title) return
        CalendarState.quickAddOpen = false
        CalendarState.selectDate(p.dateKey)
        if (p.isTask) {
            const defList = (CalendarState.taskLists ?? []).length > 0 ? CalendarState.taskLists[0] : null
            CalendarState.saveTask({
                id: "",
                remoteTaskId: "",
                listId: defList ? defList.id : "tlist_local",
                title: p.title,
                notes: "",
                dueDate: p.dateKey,
                dueTime: p.allDay ? "" : p.startTime,
                completed: false,
                priority: "normal",
                color: ""
            })
        } else {
            const defCal = (CalendarState.writableCalendars ?? []).length > 0 ? CalendarState.writableCalendars[0] : null
            const startIso = p.allDay ? p.dateKey : (p.dateKey + "T" + p.startTime + ":00")
            const endIso = p.allDay ? p.dateKey : (p.dateKey + "T" + p.endTime + ":00")
            CalendarState.saveEvent({
                id: "",
                masterId: "",
                remoteEventId: "",
                calendarId: defCal ? defCal.id : "local_personal",
                title: p.title,
                description: "",
                location: "",
                start: startIso,
                end: endIso,
                allDay: p.allDay,
                color: "",
                recurrence: "none",
                recurrenceUntil: "",
                reminderMinutes: 15
            })
        }
    }

    function openFullEditor(): void {
        const p = root.parsed
        CalendarState.quickAddOpen = false
        CalendarState.openQuickDraft(p)
    }

    Rectangle {
        anchors.fill: parent
        color: CalendarStyle.surface
        opacity: root.entered ? 0.56 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: CalendarState.quickAddOpen = false
    }

    CalPlate {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Math.round(48 * root.d), Math.round(root.height * 0.16))
        width: Math.min(root.width - Math.round(48 * root.d), Math.round(560 * root.d))
        height: boxCol.implicitHeight + Math.round(28 * root.d)
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.95

        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: boxCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: "bolt"
                    iconSize: Math.round(20 * root.d)
                    color: CalendarStyle.accent
                }

                TextInput {
                    id: quickInput
                    Layout.fillWidth: true
                    text: root.query
                    color: CalendarStyle.text
                    selectionColor: CalendarStyle.accentFill
                    selectedTextColor: CalendarStyle.inkOnAccentFill
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeHeadline
                    clip: true
                    onTextChanged: root.query = text
                    onAccepted: root.createNow()

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: quickInput.text.length === 0
                        text: Translation.tr("Dentist tomorrow 15:30 1h · or task: Call Alex Friday")
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeBody
                        elide: Text.ElideRight
                    }
                }

                CalIconButton {
                    icon: "close"
                    tooltip: Translation.tr("Close")
                    size: 26
                    onClicked: CalendarState.quickAddOpen = false
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: CalendarStyle.hairline; opacity: 0.55 }

            // Live parsed preview chips
            Flow {
                visible: root.parsed !== null
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: {
                        const p = root.parsed
                        if (!p) return []
                        const chips = [
                            { icon: p.isTask ? "task_alt" : "event", text: p.isTask ? Translation.tr("Task") : Translation.tr("Event"), accent: true },
                            { icon: "title", text: p.title, accent: false },
                            { icon: "calendar_today", text: p.dateKey, accent: false },
                            { icon: "schedule", text: p.allDay ? Translation.tr("All day") : (p.startTime + " – " + p.endTime), accent: false }
                        ]
                        return chips
                    }
                    delegate: CalSquircle {
                        id: pChip
                        required property var modelData
                        implicitWidth: pChipRow.implicitWidth + Math.round(14 * root.d)
                        implicitHeight: Math.round(26 * root.d)
                        radius: CalendarStyle.compactRadius(13)
                        color: pChip.modelData.accent ? CalendarStyle.tintFillHover(CalendarStyle.accent) : CalendarStyle.fill

                        RowLayout {
                            id: pChipRow
                            anchors.centerIn: parent
                            spacing: Math.round(5 * root.d)
                            MaterialSymbol {
                                text: pChip.modelData.icon
                                iconSize: Math.round(13 * root.d)
                                color: pChip.modelData.accent ? CalendarStyle.accent : CalendarStyle.subtext
                            }
                            StyledText {
                                text: pChip.modelData.text
                                color: pChip.modelData.accent ? CalendarStyle.accent : CalendarStyle.text
                                font.family: CalendarStyle.fontLabel
                                font.pixelSize: CalendarStyle.typeCaption
                                font.weight: CalendarStyle.weight(pChip.modelData.accent ? Font.DemiBold : Font.Medium)
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Tip: write date, weekday, time (15:30 / 3pm), duration (30m / 2h) or prefix task:")
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeCaption
                    elide: Text.ElideRight
                }

                CalButton {
                    compact: true
                    icon: "tune"
                    text: Translation.tr("More options")
                    onClicked: root.openFullEditor()
                }

                CalButton {
                    primary: true
                    compact: true
                    icon: "check"
                    text: Translation.tr("Create")
                    enabled: root.parsed !== null && !CalendarState.busyAction
                    onClicked: root.createNow()
                }
            }
        }
    }
}
