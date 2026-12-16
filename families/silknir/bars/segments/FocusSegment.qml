pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Focus (Pomodoro + Todo) capsule segment backed by TimerService and Todo.
SilkCapsule {
    id: root

    property var barSurface: null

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

    surfaceId: "focus"
    closedWidth: TimerService.pomodoroRunning ? 104 : 84
    openWidth: 340
    openHeight: 390
    bodySource: Qt.resolvedUrl("../../capsules/FocusBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: TimerService.pomodoroRunning ? "hourglass_top" : "timer"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: TimerService.pomodoroRunning
            ? (TimerService.pomodoroBreak ? SilkStyle.colorMoss : SilkStyle.colorAmber)
            : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: TimerService.pomodoroRunning
            ? root.fmtSec(TimerService.pomodoroSecondsLeft)
            : String(root.pendingTodos)
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        font.weight: TimerService.pomodoroRunning ? Font.DemiBold : Font.Normal
        color: TimerService.pomodoroRunning ? SilkStyle.colorSilk : SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }
}
