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
    readonly property var ev: CalendarState.editingEvent ?? ({})
    readonly property bool isNew: !root.ev.id || String(root.ev.id).length === 0
    readonly property bool writable: root.ev.writable !== false

    property bool entered: false
    property bool timeExpanded: false
    property bool fIsTask: Boolean(root.ev.isTask)

    property string fTitle: String(root.ev.title || "")
    property string fCalendarId: String(root.ev.calendarId || "local_personal")
    property string fListId: String(root.ev.listId || ((CalendarState.taskLists ?? []).length > 0 ? CalendarState.taskLists[0].id : "tlist_local"))
    property bool fAllDay: Boolean(root.ev.allDay)
    property string fStartDate: String(root.ev.startDate || CalendarState.selectedDateKey)
    property string fStartTime: String(root.ev.startTime || "09:00")
    property string fEndDate: String(root.ev.endDate || CalendarState.selectedDateKey)
    property string fEndTime: String(root.ev.endTime || "10:00")
    property string fRecurrence: String(root.ev.recurrence || "none")
    property string fLocation: String(root.ev.location || "")
    property string fDescription: String(root.ev.description || "")
    property string fColor: String(root.ev.color || "")
    property int fReminder: Number(root.ev.reminderMinutes || 0)
    property string fPriority: String(root.ev.priority || "normal")
    property bool fCompleted: Boolean(root.ev.completed)
    property string formError: ""
    property var fGuests: (root.ev.attendees ?? []).slice()
    property string fTimeZone: ""
    property bool guestsTouched: false
    readonly property bool cloudCalendar: {
        const p = String(root.activeCalendarObj ? root.activeCalendarObj.provider : (root.ev.provider || ""))
        return p === "google" || p === "microsoft"
    }

    readonly property var activeCalendarObj: (CalendarState.allCalendars ?? []).find(c => c.id === root.fCalendarId) ?? null
    readonly property var activeListObj: (CalendarState.taskLists ?? []).find(l => l.id === root.fListId) ?? null
    readonly property color activeColor: CalendarStyle.resolveEventColor(
        root.fColor.length >= 4
            ? root.fColor
            : (root.fIsTask
                ? (root.activeListObj ? String(root.activeListObj.color || "") : "")
                : (root.activeCalendarObj ? String(root.activeCalendarObj.color || "") : ""))
    )

    readonly property string meetingLink: root.fIsTask ? "" : DateUtils.extractMeetingLink(root.fLocation, root.fDescription)
    readonly property string dateSummary: {
        const sLabel = DateUtils.formatFullDate(DateUtils.parseDateKey(root.fStartDate), CalendarState.uiLocale)
        if (root.fIsTask) {
            return sLabel + (root.fAllDay ? (" · " + Translation.tr("Due date")) : (" · " + root.fStartTime))
        }
        if (root.fAllDay) {
            if (root.fEndDate !== root.fStartDate) {
                return sLabel + " – " + DateUtils.formatFullDate(DateUtils.parseDateKey(root.fEndDate), CalendarState.uiLocale)
            }
            return sLabel + " · " + Translation.tr("All day")
        }
        return sLabel + " · " + root.fStartTime + " – " + root.fEndTime
    }

    Component.onCompleted: root.entered = true

    function applyDuration(minutes: int): void {
        const parts = root.fStartTime.split(":")
        const h = parseInt(parts[0], 10)
        const m = parseInt(parts[1], 10)
        if (isNaN(h) || isNaN(m)) return
        const total = Math.min(23 * 60 + 55, h * 60 + m + minutes)
        root.fEndDate = root.fStartDate
        root.fEndTime = DateUtils.pad2(Math.floor(total / 60)) + ":" + DateUtils.pad2(total % 60)
    }

    function submitSave(): void {
        const cleanTitle = root.fTitle.trim()
        if (cleanTitle.length === 0) {
            root.formError = Translation.tr("Please enter an event title")
            titleInput.forceActiveFocus()
            return
        }
        const dateRx = /^\d{4}-\d{2}-\d{2}$/
        const timeRx = /^\d{2}:\d{2}$/
        if (!dateRx.test(root.fStartDate.trim()) || (!root.fIsTask && !dateRx.test(root.fEndDate.trim()))) {
            root.formError = Translation.tr("Use YYYY-MM-DD format for dates")
            root.timeExpanded = true
            return
        }
        if (!root.fAllDay && (!timeRx.test(root.fStartTime.trim()) || (!root.fIsTask && !timeRx.test(root.fEndTime.trim())))) {
            root.formError = Translation.tr("Use HH:MM format for times")
            root.timeExpanded = true
            return
        }
        if (!root.fIsTask && root.cloudCalendar && !guestsRows.commitPending()) {
            return
        }
        root.formError = ""

        if (root.fIsTask) {
            CalendarState.saveTask({
                id: String(root.ev.id || ""),
                remoteTaskId: String(root.ev.remoteTaskId || ""),
                listId: root.fListId,
                title: cleanTitle,
                notes: root.fDescription.trim(),
                dueDate: root.fStartDate.trim(),
                dueTime: root.fAllDay ? "" : root.fStartTime.trim(),
                completed: root.fCompleted,
                priority: root.fPriority,
                color: root.fColor
            })
            return
        }

        let startIso = root.fStartDate.trim()
        let endIso = root.fEndDate.trim()
        if (root.fAllDay) {
            endIso = DateUtils.dateKey(DateUtils.addDays(DateUtils.parseDateKey(endIso), 1))
        } else {
            startIso = startIso + "T" + root.fStartTime.trim() + ":00"
            endIso = endIso + "T" + root.fEndTime.trim() + ":00"
        }

        CalendarState.saveEvent({
            id: String(root.ev.id || ""),
            masterId: String(root.ev.masterId || ""),
            remoteEventId: String(root.ev.remoteEventId || ""),
            uid: String(root.ev.uid || ""),
            calendarId: root.fCalendarId,
            title: cleanTitle,
            location: root.fLocation.trim(),
            description: root.fDescription.trim(),
            color: root.fColor,
            allDay: root.fAllDay,
            start: startIso,
            end: endIso,
            recurrence: root.fRecurrence,
            reminderMinutes: root.fReminder,
            attendees: root.cloudCalendar ? root.fGuests : [],
            attendeesChanged: root.cloudCalendar && root.guestsTouched,
            timeZone: root.cloudCalendar && !root.fAllDay ? root.fTimeZone.trim() : ""
        })
    }

    Rectangle {
        anchors.fill: parent
        color: CalendarStyle.surface
        opacity: root.entered ? 0.56 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: CalendarState.editorOpen = false
    }

    CalPlate {
        id: popupCard
        anchors.centerIn: parent
        width: Math.min(root.width - Math.round(40 * root.d), Math.round(476 * root.d))
        implicitHeight: Math.min(root.height - Math.round(40 * root.d), cardLayout.implicitHeight + Math.round(28 * root.d))
        height: implicitHeight
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.92

        transform: Translate {
            y: root.entered ? 0 : Math.round(14 * root.d)
            Behavior on y { enabled: CalendarStyle.motionEnabled; NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { enabled: CalendarStyle.motionEnabled; NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: CalendarStyle.motionEnabled; NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            height: Math.round(4 * root.d); radius: Math.round(2 * root.d); color: root.activeColor
            Behavior on color { enabled: CalendarStyle.motionEnabled; ColorAnimation { duration: CalendarStyle.feedbackDuration } }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: cardLayout
            anchors.fill: parent
            anchors.leftMargin: Math.round(18 * root.d)
            anchors.rightMargin: Math.round(18 * root.d)
            anchors.topMargin: Math.round(14 * root.d)
            anchors.bottomMargin: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Rectangle {
                    width: Math.round(28 * root.d)
                    height: Math.round(4 * root.d)
                    radius: Math.round(2 * root.d)
                    color: CalendarStyle.hairline
                }

                Item { Layout.fillWidth: true }

                CalIconButton {
                    visible: root.writable && !root.isNew && !root.fIsTask
                    icon: "content_copy"
                    size: 28
                    enabled: !CalendarState.busyAction
                    onClicked: {
                        const startIso = root.fAllDay ? root.fStartDate : (root.fStartDate + "T" + root.fStartTime + ":00")
                        const endIso = root.fAllDay ? DateUtils.dateKey(DateUtils.addDays(DateUtils.parseDateKey(root.fEndDate), 1)) : (root.fEndDate + "T" + root.fEndTime + ":00")
                        CalendarState.duplicateEvent({
                            calendarId: root.fCalendarId,
                            title: root.fTitle,
                            location: root.fLocation,
                            description: root.fDescription,
                            color: root.fColor,
                            allDay: root.fAllDay,
                            start: startIso,
                            end: endIso,
                            recurrence: root.fRecurrence,
                            reminderMinutes: root.fReminder
                        })
                    }
                }

                CalIconButton {
                    visible: root.writable && !root.isNew
                    icon: "delete"
                    danger: true
                    size: 28
                    enabled: !CalendarState.busyAction
                    onClicked: root.fIsTask ? CalendarState.deleteTask(root.ev) : CalendarState.deleteEvent(root.ev)
                }

                CalIconButton {
                    icon: "close"
                    size: 28
                    onClicked: CalendarState.editorOpen = false
                }
            }

            // Title input with animated underline
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(28 * root.d)
                spacing: Math.round(4 * root.d)

                TextInput {
                    id: titleInput
                    Layout.fillWidth: true
                    readOnly: !root.writable
                    selectByMouse: true
                    text: root.fTitle
                    color: CalendarStyle.text
                    selectionColor: CalendarStyle.accentFill
                    selectedTextColor: CalendarStyle.inkOnAccentFill
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: Math.round(CalendarStyle.typeHeadline * 1.2)
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                    clip: true
                    Component.onCompleted: if (root.isNew && root.writable) forceActiveFocus()
                    onTextChanged: root.fTitle = text
                    onAccepted: if (root.writable) root.submitSave()

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: titleInput.text.length === 0
                        text: Translation.tr("Add title")
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontTitle
                        font.pixelSize: Math.round(CalendarStyle.typeHeadline * 1.2)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: titleInput.activeFocus ? Math.round(2 * root.d) : 1
                    color: titleInput.activeFocus ? root.activeColor : CalendarStyle.hairline
                    Behavior on color {
                        enabled: CalendarStyle.motionEnabled
                        ColorAnimation { duration: CalendarStyle.feedbackDuration }
                    }
                }
            }

            // Google Calendar 3-mode chips: Event · All day · Task
            RowLayout {
                visible: root.writable
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(28 * root.d)
                spacing: Math.round(6 * root.d)

                CalButton {
                    compact: true
                    active: !root.fIsTask && !root.fAllDay
                    enabled: root.isNew || !root.fIsTask
                    text: Translation.tr("Event")
                    onClicked: { root.fIsTask = false; root.fAllDay = false }
                }

                CalButton {
                    compact: true
                    active: !root.fIsTask && root.fAllDay
                    enabled: root.isNew || !root.fIsTask
                    text: Translation.tr("All day")
                    onClicked: { root.fIsTask = false; root.fAllDay = true }
                }

                CalButton {
                    compact: true
                    active: root.fIsTask
                    enabled: root.isNew || root.fIsTask
                    icon: "task_alt"
                    text: Translation.tr("Task")
                    onClicked: { root.fIsTask = true; root.fAllDay = true }
                }
            }

            CalPlate {
                visible: !root.writable
                Layout.fillWidth: true
                implicitHeight: Math.round(32 * root.d)
                radius: CalendarStyle.radiusRow
                color: CalendarStyle.fill
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * root.d)
                    anchors.rightMargin: Math.round(10 * root.d)
                    spacing: Math.round(8 * root.d)
                    MaterialSymbol { text: "lock"; iconSize: Math.round(15 * root.d); color: CalendarStyle.subtext }
                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Read-only event from %1").arg(String(root.ev.calendarName || root.ev.provider || "ICS"))
                        color: CalendarStyle.subtext
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeCaption
                    }
                }
            }

            // Smart meeting link CTA (Google Meet, Zoom, Teams, Jitsi)
            CalButton {
                visible: root.meetingLink.length > 0
                Layout.fillWidth: true
                primary: true
                compact: true
                icon: "videocam"
                text: Translation.tr("Join meeting")
                onClicked: Qt.openUrlExternally(root.meetingLink)
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumHeight: Math.round(370 * root.d)
                implicitHeight: Math.min(Math.round(370 * root.d), fieldsCol.implicitHeight)
                clip: true
                contentWidth: width
                contentHeight: fieldsCol.implicitHeight + Math.round(6 * root.d)
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: fieldsCol
                    width: parent.width
                    spacing: Math.round(10 * root.d)

                    EventTimeRow {
                        Layout.fillWidth: true
                        writable: root.writable
                        allDay: root.fAllDay
                        expanded: root.timeExpanded
                        dateSummary: root.dateSummary
                        startDate: root.fStartDate
                        startTime: root.fStartTime
                        endDate: root.fEndDate
                        endTime: root.fEndTime
                        onToggleExpanded: root.timeExpanded = !root.timeExpanded
                        onStartDateEdited: v => { root.fStartDate = v }
                        onStartTimeEdited: v => { root.fStartTime = v }
                        onEndDateEdited: v => { root.fEndDate = v }
                        onEndTimeEdited: v => { root.fEndTime = v }
                        onQuickDuration: mins => root.applyDuration(mins)
                    }

                    // Priority row (Task mode)
                    RowLayout {
                        visible: root.fIsTask && root.writable
                        Layout.fillWidth: true
                        spacing: Math.round(10 * root.d)
                        MaterialSymbol { text: "flag"; iconSize: Math.round(18 * root.d); color: CalendarStyle.subtext }
                        Flow {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * root.d)
                            Repeater {
                                model: [
                                    { id: "low", label: Translation.tr("Low") },
                                    { id: "normal", label: Translation.tr("Normal") },
                                    { id: "high", label: Translation.tr("High") }
                                ]
                                delegate: CalButton {
                                    required property var modelData
                                    compact: true
                                    active: root.fPriority === modelData.id
                                    text: modelData.label
                                    onClicked: root.fPriority = modelData.id
                                }
                            }
                            CalButton {
                                visible: !root.isNew
                                compact: true
                                active: root.fCompleted
                                icon: root.fCompleted ? "check_circle" : "radio_button_unchecked"
                                text: Translation.tr("Completed")
                                onClicked: root.fCompleted = !root.fCompleted
                            }
                        }
                    }

                    // Repeat + Reminder (Event mode)
                    RowLayout {
                        visible: !root.fIsTask && root.writable
                        Layout.fillWidth: true
                        spacing: Math.round(10 * root.d)
                        MaterialSymbol { Layout.alignment: Qt.AlignTop; Layout.topMargin: Math.round(5 * root.d); text: "repeat"; iconSize: Math.round(18 * root.d); color: CalendarStyle.subtext }
                        Flow {
                            Layout.fillWidth: true
                            spacing: Math.round(5 * root.d)
                            Repeater {
                                model: [
                                    { id: "none", label: Translation.tr("Does not repeat") },
                                    { id: "daily", label: Translation.tr("Daily") },
                                    { id: "weekly", label: Translation.tr("Weekly") },
                                    { id: "monthly", label: Translation.tr("Monthly") },
                                    { id: "yearly", label: Translation.tr("Yearly") }
                                ]
                                delegate: CalButton {
                                    required property var modelData
                                    compact: true
                                    active: root.fRecurrence === modelData.id
                                    text: modelData.label
                                    onClicked: root.fRecurrence = modelData.id
                                }
                            }
                        }
                    }

                    RowLayout {
                        visible: !root.fIsTask && !root.fAllDay && root.writable
                        Layout.fillWidth: true
                        spacing: Math.round(10 * root.d)
                        MaterialSymbol { text: "notifications"; iconSize: Math.round(18 * root.d); color: CalendarStyle.subtext }
                        Flow {
                            Layout.fillWidth: true
                            spacing: Math.round(5 * root.d)
                            Repeater {
                                model: [
                                    { m: 0, label: Translation.tr("No alert") },
                                    { m: 5, label: "5m" },
                                    { m: 15, label: "15m" },
                                    { m: 30, label: "30m" },
                                    { m: 60, label: "1h" }
                                ]
                                delegate: CalButton {
                                    required property var modelData
                                    compact: true
                                    active: root.fReminder === modelData.m
                                    text: modelData.label
                                    onClicked: root.fReminder = modelData.m
                                }
                            }
                        }
                    }

                    // Location (Event mode)
                    EventTextRow {
                        visible: !root.fIsTask
                        Layout.fillWidth: true
                        icon: "location_on"
                        placeholder: Translation.tr("Add location")
                        value: root.fLocation
                        readOnly: !root.writable
                        onEdited: t => { root.fLocation = t }
                    }

                    // Description / notes
                    EventTextRow {
                        Layout.fillWidth: true
                        icon: "notes"
                        multiline: true
                        placeholder: Translation.tr("Add description")
                        value: root.fDescription
                        readOnly: !root.writable
                        onEdited: t => { root.fDescription = t }
                    }

                    // Guests + time zone (Google Calendar and Microsoft Outlook)
                    EventGuestsRows {
                        id: guestsRows
                        Layout.fillWidth: true
                        writable: root.writable
                        showGuests: !root.fIsTask && root.cloudCalendar
                        showTimeZone: !root.fIsTask && !root.fAllDay && root.cloudCalendar
                        guests: root.fGuests
                        timeZone: root.fTimeZone
                        onGuestsEdited: list => { root.fGuests = list; root.guestsTouched = true }
                        onTimeZoneEdited: name => { root.fTimeZone = name }
                    }

                    EventMetaRows {
                        Layout.fillWidth: true
                        writable: root.writable
                        isNew: root.isNew
                        isTask: root.fIsTask
                        eventProvider: String(root.ev.provider || "local")
                        selectedColor: root.fColor
                        selectedCalendarId: root.fCalendarId
                        selectedListId: root.fListId
                        onColorPicked: hex => { root.fColor = hex }
                        onCalendarPicked: id => { root.fCalendarId = id }
                        onListPicked: id => { root.fListId = id }
                    }

                    StyledText {
                        visible: root.formError.length > 0
                        Layout.fillWidth: true
                        Layout.leftMargin: Math.round(28 * root.d)
                        text: root.formError
                        color: CalendarStyle.danger
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeCaption
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)
                Item { Layout.fillWidth: true }
                CalButton {
                    text: root.writable ? Translation.tr("Cancel") : Translation.tr("Close")
                    onClicked: CalendarState.editorOpen = false
                }
                CalButton {
                    visible: root.writable
                    primary: true
                    icon: "check"
                    text: CalendarState.busyAction ? Translation.tr("Saving...") : Translation.tr("Save")
                    enabled: !CalendarState.busyAction
                    onClicked: root.submitSave()
                }
            }
        }
    }
}
