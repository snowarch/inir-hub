pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.common
import qs.services
import qs.modules.nihil.style

// Focus: the work at hand. A timer you start in one press (Pomodoro or a countdown), the tasks and a note that saves as
// you write. Everything lives in the shell's own Todo, timers and notepad, so it is the same list and the same note in
// every family. A panel of its own stacks them; the dashboard sets the tasks beside the timer and the note.
FocusScope {
    id: root

    property var screen: null
    property bool open: false
    property bool slim: false

    readonly property bool narrow: root.slim || root.width < NihilStyle.s(600)
    readonly property real side: NihilStyle.s(16)
    readonly property real idealWidth: NihilStyle.s(348)
    readonly property real idealHeight: Math.min(NihilStyle.s(640), (layout.item?.implicitHeight ?? 0) + root.side * 2)

    property string mode: TimerService.countdownRunning && !TimerService.pomodoroRunning ? "countdown" : "pomodoro"
    readonly property bool pomodoro: root.mode === "pomodoro"
    readonly property bool running: root.pomodoro ? TimerService.pomodoroRunning && !TimerService.pomodoroPaused
        : TimerService.countdownRunning && !TimerService.countdownPaused
    readonly property bool started: root.pomodoro ? TimerService.pomodoroRunning : TimerService.countdownRunning
    readonly property int remaining: root.pomodoro ? TimerService.pomodoroSecondsLeft : TimerService.countdownSecondsLeft
    readonly property int lap: root.pomodoro ? TimerService.pomodoroLapDuration : TimerService.countdownDuration
    readonly property real share: root.lap > 0 ? 1 - root.remaining / root.lap : 0
    readonly property string phase: !root.pomodoro ? Translation.tr("Countdown")
        : TimerService.pomodoroLongBreak ? Translation.tr("Long break")
        : TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus")
    readonly property var tasks: Todo.list.map((item, index) => ({ content: item.content, done: item.done, index }))
        .sort((a, b) => Number(a.done) - Number(b.done))
    readonly property int pending: Todo.list.filter(item => !item.done).length

    function clock(seconds: int): string {
        const s = Math.max(0, seconds)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    // Pomodoro or countdown.
    component Modes: NSegmented {
        height: NihilStyle.s(30)
        options: [
            { value: "pomodoro", label: Translation.tr("Pomodoro") },
            { value: "countdown", label: Translation.tr("Countdown") }
        ]
        current: root.mode
        onPicked: value => root.mode = value
    }

    // What the timer does: a minute less or more before a countdown starts, start or pause, and start again.
    component TimerKeys: Row {
        spacing: NihilStyle.s(4)
        NButton {
            visible: !root.pomodoro && !TimerService.countdownRunning
            width: NihilStyle.s(32)
            height: width
            tone: "transparent"
            icon: "remove"
            iconSize: NihilStyle.s(16)
            Accessible.name: Translation.tr("A minute less")
            onClicked: TimerService.adjustCountdownDuration(-60)
        }
        NButton {
            visible: !root.pomodoro && !TimerService.countdownRunning
            width: NihilStyle.s(32)
            height: width
            tone: "transparent"
            icon: "add"
            iconSize: NihilStyle.s(16)
            Accessible.name: Translation.tr("A minute more")
            onClicked: TimerService.adjustCountdownDuration(60)
        }
        NButton {
            visible: root.started
            width: NihilStyle.s(32)
            height: width
            tone: "transparent"
            icon: "restart"
            iconSize: NihilStyle.s(16)
            Accessible.name: Translation.tr("Reset")
            onClicked: root.pomodoro ? TimerService.resetPomodoro() : TimerService.resetCountdown()
        }
        NButton {
            width: NihilStyle.s(40)
            height: width
            highlighted: true
            icon: root.running ? "pause" : "play"
            iconSize: NihilStyle.s(18)
            Accessible.name: root.running ? Translation.tr("Pause") : Translation.tr("Start")
            onClicked: root.pomodoro ? TimerService.togglePomodoro() : TimerService.toggleCountdown()
        }
    }

    // The tasks: their head, the field that adds one and the list.
    component Tasks: Column {
        id: tasks

        readonly property alias field: newTask
        function go(at: int): void {
            if (at < 0) return newTask.take()
            rows.itemAt(Math.min(at, rows.count - 1))?.forceActiveFocus()
        }

        spacing: NihilStyle.s(6)

        NHead {
            width: parent.width
            title: Translation.tr("Tasks")
            note: root.pending > 0 ? Translation.tr("%1 to do").arg(root.pending) : Todo.list.length > 0 ? Translation.tr("All done") : ""
            NButton {
                visible: Todo.list.some(item => item.done)
                height: NihilStyle.s(28)
                tone: "transparent"
                label: Translation.tr("Clear done")
                onClicked: Todo.clearCompleted()
            }
        }
        NField {
            id: newTask
            width: parent.width
            height: NihilStyle.s(40)
            glyph: "add"
            placeholder: Translation.tr("Add a task and press Enter")
            focus: true
            onStepped: by => { if (by > 0) tasks.go(0) }
            onEntered: {
                const task = newTask.text.trim()
                if (task.length === 0) return
                Todo.addTask(task)
                newTask.clear()
            }
        }
        Item {
            width: parent.width
            height: NihilStyle.s(64)
            visible: rows.count === 0
            NText {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("Nothing to do yet")
                font.pixelSize: NihilStyle.textSmall
                color: NihilStyle.textTertiary
            }
        }
        Repeater {
            id: rows
            // A tick or a removal draws the list anew: the keys stay at the same place in it.
            property int held: -1
            model: root.tasks
            onModelChanged: if (rows.held >= 0) Qt.callLater(() => {
                tasks.go(Math.min(rows.held, rows.count - 1))
                rows.held = -1
            })

            delegate: MouseArea {
                id: task
                required property var modelData
                required property int index
                width: tasks.width
                height: NihilStyle.s(38)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // Space or Enter ticks it, Delete takes it away, the arrows walk the list and Up from the first goes back
                // to the field.
                activeFocusOnTab: true
                Keys.onSpacePressed: { rows.held = task.index; task.clicked(null) }
                Keys.onReturnPressed: { rows.held = task.index; task.clicked(null) }
                Keys.onDeletePressed: { rows.held = task.index; Todo.deleteItem(task.modelData.index) }
                Keys.onUpPressed: tasks.go(task.index - 1)
                Keys.onDownPressed: tasks.go(task.index + 1)
                Accessible.role: Accessible.CheckBox
                Accessible.name: task.modelData.content
                Accessible.checked: task.modelData.done
                onClicked: task.modelData.done ? Todo.markUnfinished(task.modelData.index) : Todo.markDone(task.modelData.index)
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: task.containsMouse || task.activeFocus ? NihilStyle.fill : "transparent"
                    Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                }
                NFocusRing { round: height / 2 }
                // The check: a ring, solid in the light once done.
                Rectangle {
                    id: check
                    x: NihilStyle.s(10)
                    anchors.verticalCenter: parent.verticalCenter
                    width: NihilStyle.s(20)
                    height: width
                    radius: width / 2
                    color: task.modelData.done ? NihilStyle.accent : "transparent"
                    border.width: task.modelData.done ? 0 : Math.max(1, NihilStyle.s(2))
                    border.color: NihilStyle.textTertiary
                    Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    NIcon {
                        anchors.centerIn: parent
                        visible: task.modelData.done
                        text: "check"
                        size: NihilStyle.s(13)
                        weight: 2.6
                        color: NihilStyle.accentText
                    }
                }
                NText {
                    anchors.left: check.right
                    anchors.leftMargin: NihilStyle.s(10)
                    anchors.right: remove.left
                    anchors.rightMargin: NihilStyle.s(6)
                    anchors.verticalCenter: parent.verticalCenter
                    text: task.modelData.content
                    color: task.modelData.done ? NihilStyle.textTertiary : NihilStyle.text
                    font.strikeout: task.modelData.done
                }
                NButton {
                    id: remove
                    anchors.right: parent.right
                    anchors.rightMargin: NihilStyle.s(5)
                    anchors.verticalCenter: parent.verticalCenter
                    width: NihilStyle.s(28)
                    height: width
                    icon: "close"
                    iconSize: NihilStyle.s(13)
                    tone: "transparent"
                    opacity: task.containsMouse || remove.containsMouse || task.activeFocus ? 1 : 0
                    activeFocusOnTab: false
                    Accessible.name: Translation.tr("Remove")
                    onClicked: Todo.deleteItem(task.modelData.index)
                }
            }
        }
    }

    // The note, on its plate.
    component Note: Rectangle {
        id: plate
        property real least: NihilStyle.s(64)
        radius: NihilStyle.radiusCard
        color: NihilStyle.fill
        implicitHeight: NihilStyle.s(44) + NihilStyle.clamp(note.implicitHeight, plate.least, NihilStyle.s(180))

        NText {
            x: NihilStyle.s(14)
            y: NihilStyle.s(12)
            width: parent.width - NihilStyle.s(28)
            text: Notepad.tabs[Notepad.currentTab]?.title ?? Translation.tr("Note")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }
        Flickable {
            id: noteFlick
            anchors.fill: parent
            anchors.topMargin: NihilStyle.s(36)
            anchors.leftMargin: NihilStyle.s(14)
            anchors.rightMargin: NihilStyle.s(14)
            anchors.bottomMargin: NihilStyle.s(10)
            clip: true
            contentHeight: note.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: note
                width: noteFlick.width
                text: Notepad.text
                wrapMode: TextEdit.Wrap
                color: NihilStyle.text
                selectionColor: Qt.alpha(NihilStyle.accent, 0.4)
                selectedTextColor: NihilStyle.text
                font.family: NihilStyle.fontFamily
                font.pixelSize: NihilStyle.textSmall
                onTextChanged: if (note.activeFocus && note.text !== Notepad.text) saveNote.restart()
                Timer { id: saveNote; interval: 400; onTriggered: Notepad.setTextValue(note.text) }
                NText {
                    visible: note.text.length === 0 && !note.activeFocus
                    text: Translation.tr("Write something down")
                    font.pixelSize: NihilStyle.textSmall
                    color: NihilStyle.textTertiary
                }
            }
        }
    }

    Loader {
        id: layout
        anchors.fill: parent
        focus: true
        sourceComponent: root.narrow ? stacked : beside
    }

    // A panel of its own: the timer on a strip, then the tasks and the note.
    Component {
        id: stacked
        NScroller {
            implicitHeight: column.implicitHeight
            sidePad: root.side
            topPad: root.side
            bottomPad: root.side
            Column {
                id: column
                width: parent.width
                spacing: NihilStyle.s(14)

                Rectangle {
                    width: parent.width
                    height: NihilStyle.s(132)
                    radius: NihilStyle.radiusCard
                    color: NihilStyle.fill

                    NRing {
                        id: smallRing
                        x: NihilStyle.s(12)
                        y: NihilStyle.s(12)
                        width: NihilStyle.s(68)
                        height: width
                        ticks: 30
                        level: root.share
                        trackColor: "transparent"
                        Behavior on level { NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic } }
                    }
                    NIcon {
                        anchors.centerIn: smallRing
                        text: root.pomodoro ? "timer" : "hourglass"
                        size: NihilStyle.s(20)
                        color: root.running ? NihilStyle.accent : NihilStyle.textSecondary
                    }
                    Column {
                        anchors.left: smallRing.right
                        anchors.leftMargin: NihilStyle.s(14)
                        anchors.right: smallKeys.left
                        anchors.rightMargin: NihilStyle.s(8)
                        anchors.verticalCenter: smallRing.verticalCenter
                        NDisplay {
                            width: parent.width
                            size: NihilStyle.s(30)
                            text: root.clock(root.remaining)
                        }
                        NText {
                            width: parent.width
                            text: root.phase
                            font.pixelSize: NihilStyle.textSmall
                            color: NihilStyle.textSecondary
                        }
                    }
                    TimerKeys {
                        id: smallKeys
                        anchors.right: parent.right
                        anchors.rightMargin: NihilStyle.s(12)
                        anchors.verticalCenter: smallRing.verticalCenter
                    }
                    Modes {
                        x: NihilStyle.s(10)
                        y: parent.height - height - NihilStyle.s(10)
                        width: parent.width - NihilStyle.s(20)
                    }
                }

                Tasks {
                    width: parent.width
                    focus: true
                }

                Note { width: parent.width }
            }
        }
    }

    // The dashboard: the tasks on one side; the timer in its ring and the note on the other.
    Component {
        id: beside
        Item {
            implicitHeight: NihilStyle.s(560)
            NScroller {
                id: left
                width: Math.round((parent.width - root.side) * 0.52)
                height: parent.height
                sidePad: root.side
                topPad: root.side
                bottomPad: root.side
                Tasks {
                    width: parent.width
                    focus: true
                }
            }

            Rectangle {
                id: timerCard
                x: left.width
                y: root.side
                width: parent.width - x - root.side
                height: Math.round((parent.height - root.side * 3) * 0.58)
                radius: NihilStyle.radiusCard
                color: NihilStyle.fill

                Modes {
                    x: NihilStyle.s(12)
                    y: NihilStyle.s(12)
                    width: parent.width - NihilStyle.s(24)
                }
                // The time left, inside a ring of what has gone.
                NRing {
                    id: bigRing
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: NihilStyle.s(-2)
                    width: Math.round(Math.min(parent.width * 0.62, parent.height - NihilStyle.s(124)))
                    height: width
                    ticks: 60
                    level: root.share
                    trackColor: "transparent"
                    Behavior on level { NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic } }
                }
                Column {
                    anchors.centerIn: bigRing
                    NDisplay {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: Math.round(Math.max(NihilStyle.s(22), bigRing.width * 0.2))
                        text: root.clock(root.remaining)
                    }
                    NText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.phase
                        font.pixelSize: NihilStyle.textSmall
                        color: NihilStyle.textSecondary
                    }
                }
                TimerKeys {
                    x: Math.round((parent.width - width) / 2)
                    y: parent.height - height - NihilStyle.s(12)
                }
            }

            Note {
                x: timerCard.x
                y: timerCard.y + timerCard.height + root.side
                width: timerCard.width
                height: parent.height - y - root.side
            }
        }
    }
}
