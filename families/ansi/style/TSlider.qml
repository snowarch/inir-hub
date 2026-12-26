import QtQuick

// A gauge a hand moves: drag, wheel, or the arrows once the keys are on it.
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property bool wheelEnabled: true
    property bool focusable: true
    property string name: ""
    property color fillColor: Tui.gaugeTone
    property bool lit: root.activeFocus
    property bool knob: false       // asked for by shared sheets; a gauge has none
    signal moved(real value)
    signal seekRequested(real value)

    readonly property real span: Math.max(0.0001, root.to - root.from)
    property real _held: 0
    readonly property real share: Tui.clamp((root.value - root.from) / root.span, 0, 1)

    implicitWidth: Tui.cw * 16
    implicitHeight: Tui.ch
    activeFocusOnTab: activeFocus || root.enabled && root.focusable
    opacity: root.enabled ? 1 : 0.5
    Accessible.role: Accessible.Slider
    Accessible.name: root.name

    function snap(share: real): real {
        const raw = root.from + Tui.clamp(share, 0, 1) * root.span
        const next = root.stepSize > 0 ? root.from + Math.round((raw - root.from) / root.stepSize) * root.stepSize : raw
        return Math.min(root.to, Math.max(root.from, Number(next.toFixed(6))))
    }
    function nudge(by: int): void {
        const next = root.snap(root.share + by * (root.stepSize > 0 ? root.stepSize : root.span / 20) / root.span)
        root.moved(next)
        root.seekRequested(next)
    }
    Keys.onLeftPressed: root.nudge(-1)
    Keys.onRightPressed: root.nudge(1)

    TGauge {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        value: hand.pressed ? (root._held - root.from) / root.span : root.share
        tone: hand.containsMouse || hand.pressed || root.lit ? Qt.lighter(root.fillColor, Tui.dark ? 1.12 : 0.9) : root.fillColor
    }
    MouseArea {
        id: hand
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function take(x: real): void {
            root._held = root.snap(x / Math.max(1, root.width))
            root.moved(root._held)
        }
        onPressed: mouse => take(mouse.x)
        onPositionChanged: mouse => { if (pressed) take(mouse.x) }
        onReleased: root.seekRequested(root._held)
        onWheel: wheel => {
            if (!root.wheelEnabled) { wheel.accepted = false; return }
            root.nudge(wheel.angleDelta.y > 0 ? 1 : -1)
        }
    }
}
