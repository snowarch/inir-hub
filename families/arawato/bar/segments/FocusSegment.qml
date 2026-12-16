pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    readonly property int pendingTodos: {
        const list = Array.isArray(Todo.list) ? Todo.list : []
        let n = 0
        for (let i = 0; i < list.length; i++) if (!list[i]?.done) n++
        return n
    }

    function fmtSec(sec: int): string {
        const s = Math.max(0, sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return String(m).padStart(2, "0") + ":" + String(r).padStart(2, "0")
    }

    Text {
        text: TimerService.pomodoroRunning
            ? ((TimerService.pomodoroBreak ? "BRK " : "POM ") + root.fmtSec(TimerService.pomodoroSecondsLeft))
            : ("TODO·" + root.pendingTodos)
        color: TimerService.pomodoroRunning
            ? (TimerService.pomodoroBreak ? ArawatoStyle.ok : ArawatoStyle.crimson)
            : (root.pendingTodos > 0 ? ArawatoStyle.bone : ArawatoStyle.mute)
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: TimerService.pomodoroRunning
    }
}
