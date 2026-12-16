pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

Item {
    id: root

    readonly property var todoItems: Array.isArray(Todo.list) ? Todo.list : []
    readonly property bool hasDone: todoItems.some(t => Boolean(t?.done))

    function fmtSec(sec: int): string {
        const s = Math.max(0, sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return String(m).padStart(2, "0") + ":" + String(r).padStart(2, "0")
    }

    function addNewTask(): void {
        const txt = taskInput.text.trim()
        if (txt.length === 0) return
        Todo.addTask(txt)
        taskInput.text = ""
    }

    implicitWidth: 340
    implicitHeight: Math.min(430, col.implicitHeight + 4)

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: pomCol.implicitHeight + 14
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: TimerService.pomodoroRunning ? ArawatoStyle.crimson : ArawatoStyle.dim

            ColumnLayout {
                id: pomCol
                anchors.fill: parent
                anchors.margins: 7
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "┤ " + (TimerService.pomodoroBreak ? Translation.tr("POMODORO BREAK") : Translation.tr("POMODORO FOCUS")) + " · C" + (TimerService.pomodoroCycle + 1) + " ├"
                        color: TimerService.pomodoroBreak ? ArawatoStyle.ok : ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }
                    Text {
                        text: root.fmtSec(TimerService.pomodoroSecondsLeft)
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontDisplay
                        font.pixelSize: Math.round(28 * ArawatoStyle.fontScale)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    MainMenuBtn {
                        Layout.fillWidth: true
                        label: TimerService.pomodoroRunning ? Translation.tr("[PAUSE]") : Translation.tr("[START]")
                        active: TimerService.pomodoroRunning
                        accent: true
                        onClicked: TimerService.togglePomodoro()
                    }
                    MainMenuBtn { label: "[-5M]"; onClicked: TimerService.adjustPomodoroLap(-300) }
                    MainMenuBtn { label: "[+5M]"; onClicked: TimerService.adjustPomodoroLap(300) }
                    MainMenuBtn { label: "[RST]"; onClicked: TimerService.resetPomodoro() }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: todoCol.implicitHeight + 14
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.dim

            ColumnLayout {
                id: todoCol
                anchors.fill: parent
                anchors.margins: 7
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "┤ " + Translation.tr("TASKS") + " (" + root.todoItems.length + ") ├"
                        color: ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }
                    MainMenuBtn { visible: root.hasDone; label: Translation.tr("[PRUNE DONE]"); onClicked: Todo.clearCompleted() }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 26
                    color: ArawatoStyle.graphite
                    border.width: 1
                    border.color: taskInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 4; spacing: 4
                        TextInput {
                            id: taskInput; Layout.fillWidth: true; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; selectByMouse: true
                            Keys.onReturnPressed: root.addNewTask()
                            Keys.onEnterPressed: root.addNewTask()
                            Text { visible: taskInput.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("ADD TASK + ENTER..."); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                        }
                        MainMenuBtn { label: "[+]"; accent: true; onClicked: root.addNewTask() }
                    }
                }

                Text {
                    visible: root.todoItems.length === 0
                    text: Translation.tr("  [NO PENDING TASKS]")
                    color: ArawatoStyle.mute
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                }

                ListView {
                    id: todoList
                    visible: root.todoItems.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(180, contentHeight)
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.todoItems

                    delegate: Rectangle {
                        id: tRow
                        required property var modelData
                        required property int index
                        readonly property bool isDone: Boolean(modelData?.done)

                        width: todoList.width
                        height: 24
                        color: ArawatoStyle.graphite
                        border.width: 1
                        border.color: isDone ? ArawatoStyle.dim : ArawatoStyle.crimsonDim

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 6
                            Text {
                                text: tRow.isDone ? "[✓]" : "[ ]"
                                color: tRow.isDone ? ArawatoStyle.ok : ArawatoStyle.crimson
                                font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: tRow.isDone ? Todo.markUnfinished(tRow.index) : Todo.markDone(tRow.index)
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: String(tRow.modelData?.content ?? "")
                                color: tRow.isDone ? ArawatoStyle.mute : ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall
                                font.strikeout: tRow.isDone
                                elide: Text.ElideRight
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: tRow.isDone ? Todo.markUnfinished(tRow.index) : Todo.markDone(tRow.index)
                                }
                            }
                            Text {
                                text: "×"
                                color: delMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall
                                MouseArea { id: delMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Todo.deleteItem(tRow.index) }
                            }
                        }
                    }
                }
            }
        }
    }
}
