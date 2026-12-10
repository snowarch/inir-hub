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
    readonly property var ev: CalendarState.previewEvent || ({})
    readonly property bool isTask: Boolean(root.ev.isTask)
    readonly property bool writable: Boolean(root.ev.writable)
    readonly property color evColor: CalendarStyle.resolveEventColor(root.ev.color)
    readonly property string meetLink: DateUtils.extractMeetingLink(root.ev.location, root.ev.description)
    readonly property string dateLabel: {
        const sKey = String(root.ev.start || "").substring(0, 10)
        if (sKey.length < 10) return ""
        const full = DateUtils.formatFullDate(DateUtils.parseDateKey(sKey), CalendarState.uiLocale) || sKey
        if (root.ev.allDay) return full + " · " + Translation.tr("All day")
        const t1 = DateUtils.formatTime(root.ev.start, CalendarState.use24Hour)
        const t2 = DateUtils.formatTime(root.ev.end, CalendarState.use24Hour)
        const tz = String(root.ev.originTimeZone || "")
        return full + " · " + t1 + (t2 && t2 !== t1 ? (" – " + t2) : "") + (tz.length > 0 ? (" (" + tz + ")") : "")
    }
    property bool entered: false

    Component.onCompleted: root.entered = true

    Rectangle {
        anchors.fill: parent
        color: CalendarStyle.surface
        opacity: root.entered ? 0.55 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: CalendarState.previewOpen = false
    }

        CalPlate {
        anchors.centerIn: parent
        width: Math.min(root.width - Math.round(48 * root.d), Math.round(440 * root.d))
        height: Math.min(root.height - Math.round(64 * root.d), cardHeader.implicitHeight + bodyScroll.contentHeight + Math.round(38 * root.d))
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.94

        transform: Translate {
            y: root.entered ? 0 : Math.round(10 * root.d)
            Behavior on y {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
            }
        }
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
            anchors.fill: parent
            anchors.margins: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            // Action toolbar (Google Calendar style)
            RowLayout {
                id: cardHeader
                Layout.fillWidth: true
                spacing: Math.round(4 * root.d)

                Rectangle {
                    width: Math.round(12 * root.d)
                    height: width
                    radius: Math.round(4 * root.d)
                    color: root.evColor
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.isTask ? Translation.tr("Task") : String(root.ev.calendarName || "")
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontLabel
                    font.pixelSize: CalendarStyle.typeCaption
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                    elide: Text.ElideRight
                }

                CalIconButton {
                    visible: root.isTask && root.writable && Boolean(root.ev.taskObj)
                    icon: root.ev.completed ? "undo" : "check_circle"
                    tooltip: root.ev.completed ? Translation.tr("Mark pending") : Translation.tr("Mark completed")
                    size: 28
                    onClicked: {
                        CalendarState.toggleTask(root.ev.taskObj)
                        CalendarState.previewOpen = false
                    }
                }

                CalIconButton {
                    visible: root.writable
                    icon: "edit"
                    tooltip: Translation.tr("Edit")
                    size: 28
                    onClicked: {
                        const target = root.ev
                        CalendarState.previewOpen = false
                        CalendarState.openEditEvent(target)
                    }
                }

                CalIconButton {
                    visible: root.writable && !root.isTask
                    icon: "content_copy"
                    tooltip: Translation.tr("Duplicate")
                    size: 28
                    onClicked: {
                        CalendarState.duplicateEvent(root.ev)
                        CalendarState.previewOpen = false
                    }
                }

                CalIconButton {
                    visible: root.writable
                    icon: "delete"
                    tooltip: Translation.tr("Delete")
                    danger: true
                    size: 28
                    onClicked: {
                        if (root.isTask && root.ev.taskObj) CalendarState.deleteTask(root.ev.taskObj)
                        else CalendarState.deleteEvent(root.ev)
                        CalendarState.previewOpen = false
                    }
                }

                CalIconButton {
                    icon: "close"
                    tooltip: Translation.tr("Close")
                    size: 28
                    onClicked: CalendarState.previewOpen = false
                }
            }

            Flickable {
                id: bodyScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: cardCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: cardCol
                    width: bodyScroll.width
                    spacing: Math.round(10 * root.d)

            // Event / Task title
            StyledText {
                Layout.fillWidth: true
                text: String(root.ev.title || Translation.tr("(No title)"))
                color: CalendarStyle.text
                font.family: CalendarStyle.fontTitle
                font.pixelSize: Math.round(CalendarStyle.typeHeadline * 1.15)
                font.weight: CalendarStyle.weight(Font.Bold)
                font.strikeout: Boolean(root.isTask && root.ev.completed)
                wrapMode: Text.Wrap
            }

            // Date & time row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: "schedule"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.subtext
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.dateLabel
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                    wrapMode: Text.Wrap
                }
            }

            // Smart Meeting Link button
            RowLayout {
                visible: root.meetLink.length > 0
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                CalButton {
                    primary: true
                    compact: true
                    icon: "videocam"
                    text: Translation.tr("Join meeting")
                    onClicked: Qt.openUrlExternally(root.meetLink)
                }

                CalIconButton {
                    icon: "content_copy"
                    tooltip: Translation.tr("Copy meeting link")
                    size: 28
                    onClicked: CalendarState.copyText(root.meetLink)
                }
            }

            // Location
            RowLayout {
                visible: String(root.ev.location || "").length > 0
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: "location_on"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.subtext
                }
                StyledText {
                    Layout.fillWidth: true
                    text: String(root.ev.location || "")
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                    wrapMode: Text.Wrap
                }
            }

            // Reminder
            RowLayout {
                visible: Number(root.ev.reminderMinutes || 0) > 0
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: "notifications_active"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.subtext
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("%1 min before").arg(Number(root.ev.reminderMinutes || 0))
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                }
            }

            // Attendees (Google Calendar & Microsoft Outlook)
            RowLayout {
                readonly property var guests: root.ev.attendees ?? []
                visible: guests.length > 0
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: Math.round(2 * root.d)
                    text: "group"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.subtext
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(3 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("%1 guests").arg((root.ev.attendees ?? []).length)
                        color: CalendarStyle.subtext
                        font.family: CalendarStyle.fontLabel
                        font.pixelSize: CalendarStyle.typeCaption
                        font.weight: CalendarStyle.weight(Font.DemiBold)
                    }

                    Repeater {
                        model: (root.ev.attendees ?? []).slice(0, 6)
                        delegate: RowLayout {
                            id: gRow
                            required property var modelData
                            readonly property string st: String(modelData.status || "needsAction")
                            Layout.fillWidth: true
                            spacing: Math.round(6 * root.d)

                            MaterialSymbol {
                                text: gRow.st === "accepted" ? "check_circle"
                                    : (gRow.st === "declined" ? "cancel"
                                    : (gRow.st === "tentative" ? "help" : "schedule"))
                                iconSize: Math.round(13 * root.d)
                                color: gRow.st === "accepted" ? CalendarStyle.success
                                    : (gRow.st === "declined" ? CalendarStyle.danger
                                    : (gRow.st === "tentative" ? CalendarStyle.warning : CalendarStyle.muted))
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: String(gRow.modelData.name || gRow.modelData.email || "")
                                color: CalendarStyle.text
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeCaption
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // Description / Notes
            RowLayout {
                visible: String(root.ev.description || "").trim().length > 0
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: Math.round(2 * root.d)
                    text: "notes"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.subtext
                }
                StyledText {
                    Layout.fillWidth: true
                    text: String(root.ev.description || "").trim()
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                    wrapMode: Text.Wrap
                    maximumLineCount: 8
                    elide: Text.ElideRight
                }
            }

            // Calendar & Account attribution
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: root.isTask ? "checklist" : "calendar_month"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.muted
                }
                StyledText {
                    Layout.fillWidth: true
                    text: {
                        const cal = String(root.ev.calendarName || "")
                        const em = CalendarState.hideEmails ? "" : String(root.ev.accountEmail || "")
                        return em.length > 0 ? (cal + " · " + em) : cal
                    }
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeCaption
                    elide: Text.ElideRight
                }
            }
                }
            }
        }
    }
}
