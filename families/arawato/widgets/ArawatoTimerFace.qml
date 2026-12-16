pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ArawatoWidgetFace {
    id: root
    headerTitle: TimerService.pomodoroBreak ? Translation.tr("BREAK") : Translation.tr("FOCUS")
    headerTrailing: "C" + (TimerService.pomodoroCycle + 1)

    function fmtSec(sec: int): string {
        const s = Math.max(0, sec)
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
    }

    Item { Layout.fillHeight: true }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.fmtSec(TimerService.pomodoroSecondsLeft)
        color: TimerService.pomodoroRunning ? ArawatoStyle.crimson : ArawatoStyle.bone
        font.family: ArawatoStyle.fontDisplay
        font.pixelSize: Math.max(24, Math.min(root.height * 0.42, root.width * 0.24))
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 5
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 22
            color: TimerService.pomodoroRunning ? ArawatoStyle.crimson : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.crimson
            Text {
                anchors.centerIn: parent
                text: TimerService.pomodoroRunning ? Translation.tr("[PAUSE]") : Translation.tr("[START]")
                color: TimerService.pomodoroRunning ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: TimerService.togglePomodoro() }
        }
        Rectangle {
            implicitWidth: 44; implicitHeight: 22
            color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
            Text { anchors.centerIn: parent; text: "[RST]"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: TimerService.resetPomodoro() }
        }
    }

    Item { Layout.fillHeight: true }
}
