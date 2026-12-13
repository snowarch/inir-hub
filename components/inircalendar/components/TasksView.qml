pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

RowLayout {
    id: root

    readonly property real d: CalendarStyle.density
    property string activeFilter: "pending"
    property string activeListId: ""
    property string sortBy: "date"
    property string quickTitle: ""
    property string quickDue: CalendarState.todayKey
    property string quickTime: ""
    property string quickPriority: "normal"
    property bool addingList: false
    property string newListName: ""
    property string newListColor: CalendarState.presetColors.length > 6 ? String(CalendarState.presetColors[6].hex) : ""

    readonly property string targetListId: {
        if (root.activeListId.length > 0) return root.activeListId
        const lists = CalendarState.taskLists ?? []
        return lists.length > 0 ? lists[0].id : "tlist_local"
    }

    readonly property var filteredTasks: {
        const all = CalendarState.tasks ?? []
        const today = CalendarState.todayKey
        const q = String(CalendarState.activeSearchQuery || "").trim().toLowerCase()
        const filtered = all.filter(t => {
            if (root.activeListId.length > 0 && t.listId !== root.activeListId) return false
            if (q.length > 0 && String(t.title || "").toLowerCase().indexOf(q) === -1 && String(t.notes || "").toLowerCase().indexOf(q) === -1) return false
            if (root.activeFilter === "pending") return !t.completed
            if (root.activeFilter === "today") return !t.completed && String(t.dueDate || "") === today
            if (root.activeFilter === "overdue") return !t.completed && String(t.dueDate || "").length === 10 && String(t.dueDate) < today
            if (root.activeFilter === "completed") return Boolean(t.completed)
            return true
        })
        const pRank = { high: 0, normal: 1, low: 2 }
        return filtered.slice().sort((a, b) => {
            const ca = a.completed ? 1 : 0
            const cb = b.completed ? 1 : 0
            if (ca !== cb) return ca - cb
            if (root.sortBy === "priority") {
                const pa = pRank[String(a.priority || "normal")] ?? 1
                const pb = pRank[String(b.priority || "normal")] ?? 1
                if (pa !== pb) return pa - pb
            }
            if (root.sortBy === "title") {
                return String(a.title || "").localeCompare(String(b.title || ""))
            }
            const da = String(a.dueDate || "9999-99-99") + " " + String(a.dueTime || "99:99")
            const db = String(b.dueDate || "9999-99-99") + " " + String(b.dueTime || "99:99")
            if (da !== db) return da < db ? -1 : 1
            return String(a.title || "").localeCompare(String(b.title || ""))
        })
    }

    function submitQuickTask(): void {
        const clean = root.quickTitle.trim()
        if (clean.length === 0) return
        CalendarState.saveTask({
            id: "",
            remoteTaskId: "",
            listId: root.targetListId,
            title: clean,
            notes: "",
            dueDate: root.quickDue,
            dueTime: root.quickDue.length >= 10 ? root.quickTime.trim() : "",
            completed: false,
            priority: root.quickPriority,
            color: ""
        })
        root.quickTitle = ""
        root.quickTime = ""
    }

    spacing: Math.round(12 * root.d)

    // Left panel: Smart filters + Task Lists (Local, Google Tasks, Microsoft To Do)
    CalPlate {
        Layout.fillHeight: true
        Layout.preferredWidth: Math.round(216 * root.d)
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.fill

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * root.d)
            spacing: Math.round(6 * root.d)

            StyledText {
                text: Translation.tr("Smart lists")
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
                font.weight: CalendarStyle.weight(Font.DemiBold)
            }

            Repeater {
                model: [
                    { id: "pending", icon: "inbox", label: Translation.tr("All pending") },
                    { id: "today", icon: "today", label: Translation.tr("Due today") },
                    { id: "overdue", icon: "warning", label: Translation.tr("Overdue") },
                    { id: "completed", icon: "task_alt", label: Translation.tr("Completed") }
                ]
                delegate: MouseArea {
                    id: fltRow
                    required property var modelData
                    readonly property bool selected: root.activeListId.length === 0 && root.activeFilter === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.activeListId = ""
                        root.activeFilter = modelData.id
                    }

                    CalSquircle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusRow
                        color: fltRow.selected ? CalendarStyle.accentFill : (fltRow.containsMouse ? CalendarStyle.fillHover : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(9 * root.d)
                            anchors.rightMargin: Math.round(9 * root.d)
                            spacing: Math.round(8 * root.d)

                            MaterialSymbol {
                                text: fltRow.modelData.icon
                                iconSize: Math.round(16 * root.d)
                                color: fltRow.selected ? CalendarStyle.inkOnAccentFill : CalendarStyle.subtext
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: fltRow.modelData.label
                                color: fltRow.selected ? CalendarStyle.inkOnAccentFill : CalendarStyle.text
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeMeta
                                font.weight: CalendarStyle.weight(fltRow.selected ? Font.DemiBold : Font.Medium)
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: CalendarStyle.hairline; opacity: 0.5 }

            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Task lists")
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontLabel
                    font.pixelSize: CalendarStyle.typeCaption
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                }
                CalIconButton {
                    icon: root.addingList ? "close" : "add"
                    size: 24
                    onClicked: root.addingList = !root.addingList
                }
            }

            RowLayout {
                visible: root.addingList
                Layout.fillWidth: true
                spacing: Math.round(4 * root.d)

                CalPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * root.d)
                    radius: CalendarStyle.radiusRow
                    color: CalendarStyle.formPlate
                    TextInput {
                        id: nlIn
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(8 * root.d)
                        anchors.rightMargin: Math.round(8 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        text: root.newListName
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeCaption
                        onTextChanged: root.newListName = text
                        onAccepted: {
                            if (root.newListName.trim().length > 0) {
                                CalendarState.saveLocalTaskList(root.newListName.trim(), root.newListColor)
                                root.newListName = ""
                                root.addingList = false
                            }
                        }
                        StyledText {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: nlIn.text.length === 0
                            text: Translation.tr("New list...")
                            color: CalendarStyle.muted
                            font.pixelSize: CalendarStyle.typeCaption
                        }
                    }
                }

                CalIconButton {
                    icon: "check"
                    size: 28
                    active: root.newListName.trim().length > 0
                    onClicked: {
                        if (root.newListName.trim().length > 0) {
                            CalendarState.saveLocalTaskList(root.newListName.trim(), root.newListColor)
                            root.newListName = ""
                            root.addingList = false
                        }
                    }
                }
            }

            AccountTaskGroups {
                Layout.fillWidth: true
                Layout.fillHeight: true
                activeListId: root.activeListId
                onListSelected: listId => {
                    root.activeListId = listId
                    root.activeFilter = "all"
                }
                onLocalListDeleted: listId => {
                    if (root.activeListId === listId) root.activeListId = ""
                    CalendarState.deleteLocalTaskList(listId)
                }
            }
        }
    }

    // Right main pane: Quick-add bar + interactive tasks list
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Math.round(10 * root.d)

        // Quick-Add task bar (Google Tasks / Microsoft To Do style)
        CalPlate {
            Layout.fillWidth: true
            implicitHeight: quickCol.implicitHeight + Math.round(18 * root.d)
            radius: CalendarStyle.radiusCard
            color: CalendarStyle.fill

            ColumnLayout {
                id: quickCol
                anchors.fill: parent
                anchors.margins: Math.round(9 * root.d)
                spacing: Math.round(8 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        text: "add_task"
                        iconSize: Math.round(20 * root.d)
                        color: CalendarStyle.accent
                    }

                    TextInput {
                        id: quickInput
                        Layout.fillWidth: true
                        selectByMouse: true
                        text: root.quickTitle
                        color: CalendarStyle.text
                        selectionColor: CalendarStyle.accentFill
                        selectedTextColor: CalendarStyle.inkOnAccentFill
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeBody
                        clip: true
                        onTextChanged: root.quickTitle = text
                        onAccepted: root.submitQuickTask()

                        StyledText {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: quickInput.text.length === 0
                            text: Translation.tr("Add a task (press Enter to save)...")
                            color: CalendarStyle.muted
                            font.family: CalendarStyle.fontMain
                            font.pixelSize: CalendarStyle.typeBody
                        }
                    }

                    CalButton {
                        primary: true
                        compact: true
                        icon: "add"
                        text: Translation.tr("Add")
                        enabled: root.quickTitle.trim().length > 0 && !CalendarState.busyAction
                        onClicked: root.submitQuickTask()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    CalButton {
                        compact: true
                        active: root.quickDue === CalendarState.todayKey
                        text: Translation.tr("Today")
                        onClicked: root.quickDue = CalendarState.todayKey
                    }

                    CalButton {
                        compact: true
                        active: root.quickDue === DateUtils.dateKey(DateUtils.addDays(DateUtils.parseDateKey(CalendarState.todayKey), 1))
                        text: Translation.tr("Tomorrow")
                        onClicked: root.quickDue = DateUtils.dateKey(DateUtils.addDays(DateUtils.parseDateKey(CalendarState.todayKey), 1))
                    }

                    CalButton {
                        compact: true
                        active: root.quickDue.length === 0
                        text: Translation.tr("No date")
                        onClicked: {
                            root.quickDue = ""
                            root.quickTime = ""
                        }
                    }

                    CalPlate {
                        visible: root.quickDue.length >= 10
                        implicitWidth: Math.round(74 * root.d)
                        implicitHeight: Math.round(28 * root.d)
                        radius: CalendarStyle.radiusButton
                        color: CalendarStyle.formPlate
                        TextInput {
                            id: qtIn
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(8 * root.d)
                            anchors.rightMargin: Math.round(8 * root.d)
                            verticalAlignment: TextInput.AlignVCenter
                            text: root.quickTime
                            color: CalendarStyle.text
                            font.family: CalendarStyle.fontNumbers
                            font.pixelSize: CalendarStyle.typeCaption
                            onTextChanged: root.quickTime = text
                            StyledText {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: qtIn.text.length === 0
                                text: "HH:MM"
                                color: CalendarStyle.muted
                                font.family: CalendarStyle.fontNumbers
                                font.pixelSize: CalendarStyle.typeCaption
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: [
                            { id: "normal", icon: "flag", label: Translation.tr("Normal") },
                            { id: "high", icon: "priority_high", label: Translation.tr("High") }
                        ]
                        delegate: CalButton {
                            required property var modelData
                            compact: true
                            active: root.quickPriority === modelData.id
                            icon: modelData.icon
                            text: modelData.label
                            onClicked: root.quickPriority = modelData.id
                        }
                    }
                }
            }
        }

        // Empty state
        Item {
            visible: root.filteredTasks.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "task_alt"
                    iconSize: Math.round(42 * root.d)
                    color: CalendarStyle.muted
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translation.tr("All caught up — no tasks here")
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeHeadline
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translation.tr("Tasks with a due date also appear directly on your calendar")
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                }
            }
        }

        // Sort bar
        RowLayout {
            visible: root.filteredTasks.length > 0
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            StyledText {
                text: Translation.tr("Sort by")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
            }

            Repeater {
                model: [
                    { id: "date", label: Translation.tr("Due date") },
                    { id: "priority", label: Translation.tr("Priority") },
                    { id: "title", label: Translation.tr("Name") }
                ]
                delegate: CalButton {
                    required property var modelData
                    compact: true
                    active: root.sortBy === modelData.id
                    text: modelData.label
                    onClicked: root.sortBy = modelData.id
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Tasks list
        ListView {
            id: tasksList
            visible: root.filteredTasks.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Math.round(6 * root.d)
            model: root.filteredTasks

            delegate: CalPlate {
                id: tCard
                required property var modelData
                readonly property color c: CalendarStyle.resolveEventColor(modelData.color)
                readonly property bool isOverdue: !modelData.completed && String(modelData.dueDate || "").length === 10 && String(modelData.dueDate) < CalendarState.todayKey

                width: tasksList.width
                implicitHeight: tRow.implicitHeight + Math.round(16 * root.d)
                radius: CalendarStyle.radiusTile
                color: rowHover.hovered ? CalendarStyle.fillHover : CalendarStyle.fill
                opacity: modelData.completed ? 0.65 : 1.0

                HoverHandler {
                    id: rowHover
                }

                Behavior on opacity {
                    enabled: CalendarStyle.motionEnabled
                    NumberAnimation { duration: CalendarStyle.feedbackDuration }
                }

                MouseArea {
                    id: cardHover
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            const pt = cardHover.mapToItem(null, mouse.x, mouse.y)
                            const tk = tCard.modelData
                            CalendarState.openContextMenu({
                                id: "task:" + String(tk.id || ""),
                                isTask: true,
                                taskObj: tk,
                                completed: Boolean(tk.completed),
                                writable: tk.writable !== false,
                                title: String(tk.title || ""),
                                description: String(tk.notes || ""),
                                location: "",
                                start: String(tk.dueDate || ""),
                                end: String(tk.dueDate || ""),
                                allDay: !tk.dueTime,
                                color: String(tk.color || ""),
                                calendarName: String(tk.listName || Translation.tr("Tasks")),
                                accountEmail: String(tk.accountEmail || "")
                            }, pt.x, pt.y)
                        } else {
                            CalendarState.openEditTask(tCard.modelData)
                        }
                    }
                }

                RowLayout {
                    id: tRow
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * root.d)
                    spacing: Math.round(10 * root.d)

                    // Interactive check toggle
                    MouseArea {
                        implicitWidth: Math.round(26 * root.d)
                        implicitHeight: implicitWidth
                        cursorShape: Qt.PointingHandCursor
                        onClicked: CalendarState.toggleTask(tCard.modelData)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: tCard.modelData.completed ? "check_circle" : "radio_button_unchecked"
                            iconSize: Math.round(21 * root.d)
                            color: tCard.modelData.completed ? CalendarStyle.success : tCard.c
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(2 * root.d)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * root.d)

                            StyledText {
                                Layout.fillWidth: true
                                text: String(tCard.modelData.title || "")
                                color: CalendarStyle.text
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeBody
                                font.weight: CalendarStyle.weight(Font.Medium)
                                font.strikeout: Boolean(tCard.modelData.completed)
                                elide: Text.ElideRight
                            }

                            MaterialSymbol {
                                visible: String(tCard.modelData.priority || "") === "high" && !tCard.modelData.completed
                                text: "priority_high"
                                iconSize: Math.round(15 * root.d)
                                color: CalendarStyle.danger
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(8 * root.d)

                            StyledText {
                                visible: String(tCard.modelData.dueDate || "").length >= 10
                                text: String(tCard.modelData.dueDate || "") + (String(tCard.modelData.dueTime || "").length > 0 ? (" · " + tCard.modelData.dueTime) : "")
                                color: tCard.isOverdue ? CalendarStyle.danger : (String(tCard.modelData.dueDate) === CalendarState.todayKey ? CalendarStyle.accent : CalendarStyle.subtext)
                                font.family: CalendarStyle.fontNumbers
                                font.pixelSize: CalendarStyle.typeCaption
                                font.weight: CalendarStyle.weight(tCard.isOverdue ? Font.DemiBold : Font.Normal)
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: String(tCard.modelData.listName || "") + (String(tCard.modelData.notes || "").length > 0 ? (" · " + String(tCard.modelData.notes)) : "")
                                color: CalendarStyle.muted
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeCaption
                                elide: Text.ElideRight
                            }
                        }
                    }

                    CalIconButton {
                        visible: rowHover.hovered
                        icon: "delete"
                        danger: true
                        size: 26
                        onClicked: CalendarState.deleteTask(tCard.modelData)
                    }
                }
            }
        }
    }
}
