pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// What a live activity is, in one mark: its glyph, inside the ring of how far it is when it knows. A recording is its
// red dot. The row and the upright column draw the same one.
Item {
    id: mark

    required property Item island
    property string mode: ""
    readonly property real d: IrisStyle.density
    readonly property bool paused: mark.mode === "timer" && mark.island.timerPaused
    readonly property color tint: mark.island.nothingLook ? IrisStyle.text : mark.island.activityTint(mark.mode)
    // A stopwatch, a job of unknown length and a call have no end to draw.
    readonly property real progress: mark.mode === "timer" && mark.island.timerKind !== "stopwatch" ? Math.max(0, 1 - mark.island.timerProgress)
        : mark.mode === "task" ? Number(mark.island.task?.progress ?? -1) : -1
    readonly property bool ringed: mark.progress >= 0 && !mark.island.nothingLook

    implicitWidth: Math.round((mark.mode === "record" ? 10 : mark.ringed ? 24 : 18) * mark.d)
    implicitHeight: implicitWidth

    ProgressRing {
        anchors.fill: parent
        visible: mark.ringed
        stroke: Math.max(2, 2.25 * mark.d)
        tint: mark.paused ? IrisStyle.textSecondary : mark.tint
        progress: Math.max(0, mark.progress)
        Behavior on progress { NumberAnimation { duration: IrisStyle.duration(mark.mode === "timer" ? 900 : 320); easing.type: mark.mode === "timer" ? Easing.Linear : Easing.OutCubic } }
    }
    RecordDot {
        anchors.fill: parent
        visible: mark.mode === "record"
        color: mark.island.nothingLook ? IrisStyle.signal : IrisStyle.danger
    }
    Glyph {
        anchors.centerIn: parent
        visible: mark.mode !== "record"
        text: mark.paused ? "pause" : mark.island.activityGlyph(mark.mode)
        iconSize: Math.round((mark.ringed ? 13 : 18) * mark.d)
        color: mark.paused ? IrisStyle.textSecondary : mark.tint
    }
}
