import QtQuick

// How far a surface has come out (`value`, 0 to 1) and how far its words have (`content`), after iRiS's tuned motion:
// the body rolls out on NihilStyle's fold curve in durationEmerge and whips away in the shorter durationRecede; the words
// arrive a beat after the body and leave before it. Turned half-way, it goes back from where it stands, in the share of
// the time the rest of the way takes. With NihilStyle.motion at 0 it jumps.
Item {
    id: root

    property bool open: false
    property real value: 0
    property real content: 0
    // Still on screen: open, or on its way out.
    readonly property bool shown: root.open || root.value > 0

    visible: false
    width: 0
    height: 0

    function go(): void {
        const to = root.open ? 1 : 0
        run.stop()
        const left = Math.abs(to - root.value)
        if (NihilStyle.motion <= 0 || left <= 0) {
            root.value = to
            root.content = to
            return
        }
        const time = Math.max(1, Math.round((root.open ? NihilStyle.durationEmerge : NihilStyle.durationRecede) * left))
        body.to = to
        body.duration = time
        words.to = to
        wait.duration = root.open ? Math.round(time * 0.18) : 0
        words.duration = Math.max(1, Math.round(time * (root.open ? 0.4 : 0.35)))
        run.start()
    }
    onOpenChanged: root.go()
    Component.onCompleted: root.go()

    ParallelAnimation {
        id: run
        NumberAnimation {
            id: body
            target: root
            property: "value"
            easing.type: Easing.BezierSpline
            easing.bezierCurve: NihilStyle.curveFold
        }
        SequentialAnimation {
            PauseAnimation { id: wait }
            NumberAnimation { id: words; target: root; property: "content"; easing.type: Easing.OutCubic }
        }
    }
}
