pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded Focus capsule body: Pomodoro timer (TimerService) + Task checklist (Todo).
Item {
    id: root
    property var targetScreen: null

    readonly property var todoItems: Array.isArray(Todo.list) ? Todo.list : []
    readonly property bool hasDone: root.todoItems.some(t => Boolean(t?.done))

    function fmtSec(sec: int): string {
        const s = Math.max(0, sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return String(m).padStart(2, "0") + ":" + String(r).padStart(2, "0")
    }

    function addTask(): void {
        const txt = taskInput.text.trim()
        if (txt.length === 0) return
        Todo.addTask(txt)
        taskInput.text = ""
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Pomodoro card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: pomCol.implicitHeight + 14
            radius: SilkStyle.radiusRow
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: TimerService.pomodoroRunning ? SilkStyle.colorAmber : SilkStyle.colorThread

            ColumnLayout {
                id: pomCol
                anchors.fill: parent
                anchors.margins: 7
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: (TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Pomodoro"))
                            + " · #" + (TimerService.pomodoroCycle + 1)
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeMeta
                        color: TimerService.pomodoroBreak ? SilkStyle.colorMoss : SilkStyle.colorAmber
                    }

                    Text {
                        text: root.fmtSec(TimerService.pomodoroSecondsLeft)
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeTitle
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 26
                        radius: SilkStyle.radiusChip
                        color: TimerService.pomodoroRunning ? SilkStyle.fillActive : SilkStyle.fillHover
                        border.width: 1
                        border.color: SilkStyle.colorAmber

                        Text {
                            anchors.centerIn: parent
                            text: TimerService.pomodoroRunning ? Translation.tr("Pause") : Translation.tr("Start")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            font.weight: Font.DemiBold
                            color: SilkStyle.colorSilk
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: TimerService.togglePomodoro()
                        }
                    }

                    Repeater {
                        model: [
                            { label: "-5m", act: "minus" },
                            { label: "+5m", act: "plus" },
                            { label: "↺", act: "reset" }
                        ]
                        delegate: Rectangle {
                            id: pAct
                            required property var modelData
                            implicitWidth: 38
                            implicitHeight: 26
                            radius: SilkStyle.radiusChip
                            color: pActMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                            border.width: 1
                            border.color: SilkStyle.colorThread

                            Text {
                                anchors.centerIn: parent
                                text: pAct.modelData.label
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                color: SilkStyle.colorBone
                            }

                            MouseArea {
                                id: pActMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (pAct.modelData.act === "minus") TimerService.adjustPomodoroLap(-300)
                                    else if (pAct.modelData.act === "plus") TimerService.adjustPomodoroLap(300)
                                    else TimerService.resetPomodoro()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Todo header + input
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: Translation.tr("Tasks") + " (" + root.todoItems.length + ")"
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorAmber
            }

            Rectangle {
                visible: root.hasDone
                implicitWidth: clearTxt.implicitWidth + 12
                implicitHeight: 22
                radius: SilkStyle.radiusChip
                color: clrMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                Text {
                    id: clearTxt
                    anchors.centerIn: parent
                    text: Translation.tr("Clear done")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorBone
                }

                MouseArea {
                    id: clrMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Todo.clearCompleted()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: SilkStyle.radiusChip
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: taskInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: taskInput.text.length === 0
                        text: Translation.tr("Add task + Enter...")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }

                    TextInput {
                        id: taskInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: SilkStyle.colorSilk
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        clip: true
                        selectByMouse: true
                        Keys.onReturnPressed: root.addTask()
                        Keys.onEnterPressed: root.addTask()
                    }
                }

                Text {
                    text: "add"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeMeta
                    color: SilkStyle.colorAmber
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.addTask()
                    }
                }
            }
        }

        // Scrollable Todo list
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            Text {
                visible: root.todoItems.length === 0
                anchors.centerIn: parent
                text: Translation.tr("No pending tasks")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            ListView {
                id: todoList
                anchors.fill: parent
                clip: true
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds
                model: root.todoItems

                delegate: Rectangle {
                    id: tRow
                    required property var modelData
                    required property int index
                    readonly property bool isDone: Boolean(tRow.modelData?.done)

                    width: todoList.width
                    height: 30
                    radius: SilkStyle.radiusChip
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: tRow.isDone ? SilkStyle.colorThread : ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.45)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: tRow.isDone ? "check_circle" : "radio_button_unchecked"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: tRow.isDone ? SilkStyle.colorMoss : SilkStyle.colorAmber
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -3
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tRow.isDone ? Todo.markUnfinished(tRow.index) : Todo.markDone(tRow.index)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: String(tRow.modelData?.content ?? "")
                            elide: Text.ElideRight
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            font.strikeout: tRow.isDone
                            color: tRow.isDone ? SilkStyle.colorMute : SilkStyle.colorSilk
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tRow.isDone ? Todo.markUnfinished(tRow.index) : Todo.markDone(tRow.index)
                            }
                        }

                        Text {
                            text: "close"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: delMa.containsMouse ? SilkStyle.colorCrimson : SilkStyle.colorMute
                            MouseArea {
                                id: delMa
                                anchors.fill: parent
                                anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Todo.deleteItem(tRow.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
