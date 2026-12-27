pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

RowLayout {
    id: root

    property bool windowed: true
    readonly property real d: CalendarStyle.density
    readonly property var monthLabels: DateUtils.monthNames(CalendarState.uiLocale)
    readonly property var viewTabs: [
        { id: "year", label: Translation.tr("Year") },
        { id: "month", label: Translation.tr("Month") },
        { id: "week", label: Translation.tr("Week") },
        { id: "day", label: Translation.tr("Day") },
        { id: "agenda", label: Translation.tr("Agenda") },
        { id: "tasks", label: Translation.tr("Tasks") }
    ]

    readonly property string periodLabel: {
        if (CalendarState.activeView === "tasks") {
            return CalendarState.pendingTaskCount > 0
                ? Translation.tr("Tasks (%1)").arg(CalendarState.pendingTaskCount)
                : Translation.tr("Tasks")
        }
        const dt = CalendarState.selectedDate
        const mName = root.monthLabels[dt.getMonth()] ?? ""
        if (CalendarState.activeView === "year") {
            return String(dt.getFullYear())
        }
        if (CalendarState.activeView === "week") {
            const days = DateUtils.buildWeekDays(dt, CalendarState.weekStartsMonday)
            const first = days[0]
            const last = days[6]
            const m1 = (root.monthLabels[first.month] ?? "").substring(0, 3)
            const m2 = (root.monthLabels[last.month] ?? "").substring(0, 3)
            if (first.month === last.month) {
                return m1 + " " + first.day + " – " + last.day + ", " + last.year
            }
            return m1 + " " + first.day + " – " + m2 + " " + last.day + ", " + last.year
        }
        if (CalendarState.activeView === "day") {
            return DateUtils.formatFullDate(dt, CalendarState.uiLocale) || CalendarState.selectedDateKey
        }
        return mName + " " + dt.getFullYear()
    }

    spacing: Math.round(8 * root.d)

    CalIconButton {
        icon: "dock_to_right"
        tooltip: CalendarState.sidebarVisible ? Translation.tr("Hide sidebar") : Translation.tr("Show sidebar")
        active: CalendarState.sidebarVisible
        onClicked: CalendarState.sidebarVisible = !CalendarState.sidebarVisible
    }

    CalButton {
        compact: true
        text: Translation.tr("Today")
        onClicked: CalendarState.goToday()
    }

    RowLayout {
        spacing: Math.round(2 * root.d)

        CalIconButton {
            icon: "chevron_left"
            tooltip: Translation.tr("Previous")
            size: 30
            onClicked: CalendarState.stepPeriod(-1)
        }

        CalIconButton {
            icon: "chevron_right"
            tooltip: Translation.tr("Next")
            size: 30
            onClicked: CalendarState.stepPeriod(1)
        }
    }

    StyledText {
        Layout.fillWidth: true
        Layout.minimumWidth: Math.round(120 * root.d)
        text: CalendarStyle.say(root.periodLabel)
        color: CalendarStyle.text
        font.family: CalendarStyle.fontTitle
        font.pixelSize: CalendarStyle.typeHeadline
        font.weight: CalendarStyle.weight(Font.Bold)
        elide: Text.ElideRight
    }

    // Animated sliding-pill segmented view switcher
    CalPlate {
        id: switcherPlate
        implicitHeight: Math.round(32 * root.d)
        implicitWidth: switcherRow.implicitWidth + Math.round(6 * root.d)
        radius: CalendarStyle.isAnsi ? 0 : (CalendarStyle.isNihil ? Math.round(height / 2) : CalendarStyle.radiusButton)
        color: CalendarStyle.fill

        readonly property int activeIndex: {
            for (let i = 0; i < root.viewTabs.length; i++) {
                if (root.viewTabs[i].id === CalendarState.activeView) return i
            }
            return 1
        }
        readonly property Item activeTabItem: tabRepeater.itemAt(switcherPlate.activeIndex)

        // Sliding accent indicator
        Rectangle {
            visible: switcherPlate.activeTabItem !== null
            x: switcherRow.x + (switcherPlate.activeTabItem ? switcherPlate.activeTabItem.x : 0)
            y: Math.round(3 * root.d)
            width: switcherPlate.activeTabItem ? switcherPlate.activeTabItem.width : 0
            height: Math.round(26 * root.d)
            radius: CalendarStyle.isAnsi ? 0 : (CalendarStyle.isNihil ? Math.round(height / 2) : Math.max(4, CalendarStyle.radiusButton - 2))
            color: CalendarStyle.accentFill

            Behavior on x {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
            }
            Behavior on width {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
            }
        }

        Row {
            id: switcherRow
            anchors.centerIn: parent
            spacing: Math.round(2 * root.d)

            Repeater {
                id: tabRepeater
                model: root.viewTabs
                delegate: MouseArea {
                    id: tabBtn
                    required property var modelData
                    readonly property bool selected: CalendarState.activeView === modelData.id

                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    height: Math.round(26 * root.d)
                    width: Math.round(tabLabel.implicitWidth + 18 * root.d)
                    onClicked: CalendarState.setView(modelData.id)

                    Rectangle {
                        anchors.fill: parent
                        radius: CalendarStyle.isAnsi ? 0 : (CalendarStyle.isNihil ? Math.round(height / 2) : Math.max(4, CalendarStyle.radiusButton - 2))
                        color: !tabBtn.selected && tabBtn.containsMouse ? CalendarStyle.fillHover : "transparent"
                        Behavior on color {
                            enabled: CalendarStyle.motionEnabled
                            ColorAnimation { duration: CalendarStyle.feedbackDuration }
                        }
                    }

                    StyledText {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: CalendarStyle.say(tabBtn.modelData.label)
                        font.family: CalendarStyle.fontLabel
                        font.pixelSize: CalendarStyle.typeMeta
                        font.weight: CalendarStyle.weight(tabBtn.selected ? Font.DemiBold : Font.Medium)
                        color: tabBtn.selected ? CalendarStyle.inkOnAccentFill : CalendarStyle.text
                        Behavior on color {
                            enabled: CalendarStyle.motionEnabled
                            ColorAnimation { duration: CalendarStyle.feedbackDuration }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        spacing: Math.round(4 * root.d)

        CalIconButton {
            icon: "bolt"
            tooltip: Translation.tr("Quick add (Ctrl+K)")
            active: CalendarState.quickAddOpen
            onClicked: CalendarState.quickAddOpen = !CalendarState.quickAddOpen
        }

        CalIconButton {
            icon: "content_copy"
            tooltip: Translation.tr("Copy day agenda")
            onClicked: CalendarState.copyDayAgenda(CalendarState.selectedDateKey)
        }

        CalButton {
            compact: true
            primary: CalendarState.totalCloudAccounts === 0
            icon: CalendarState.totalCloudAccounts > 0 ? "cloud_done" : "login"
            text: CalendarState.totalCloudAccounts > 0
                ? Translation.tr("Accounts")
                : Translation.tr("Sign in")
            onClicked: CalendarState.accountsOpen = !CalendarState.accountsOpen
        }

        CalIconButton {
            icon: "sync"
            tooltip: Translation.tr("Sync all calendars")
            spinIcon: CalendarState.syncing
            onClicked: CalendarState.refreshAll()
        }

        CalIconButton {
            visible: !root.windowed
            icon: "keep"
            tooltip: CalendarState.pinned ? Translation.tr("Unpin overlay") : Translation.tr("Pin overlay")
            active: CalendarState.pinned
            onClicked: CalendarState.pinned = !CalendarState.pinned
        }

        CalIconButton {
            icon: root.windowed ? "pip_exit" : "open_in_new"
            tooltip: root.windowed ? Translation.tr("Switch to overlay") : Translation.tr("Open as standalone window")
            onClicked: CalendarState.windowed = !CalendarState.windowed
        }

        CalIconButton {
            icon: "close"
            tooltip: Translation.tr("Close")
            onClicked: CalendarState.open = false
        }
    }
}
