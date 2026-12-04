import QtQuick
import Quickshell
import qs.modules.nihil.style

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.02
    property bool handled: true
    property string name: ""
    property color fillColor: NihilStyle.accent
    property real pitch: NihilStyle.s(12)
    signal moved(real value)
    signal seekRequested(real value)

    readonly property real span: Math.max(0.0001, root.to - root.from)
    property real _held: 0
    readonly property real share: NihilStyle.clamp((root.value - root.from) / root.span, 0, 1)
    readonly property real shown: hand.pressed ? root._held : root.share
    readonly property real lead: Math.min(root.width / 2, NihilStyle.s(7))
    readonly property real lane: root.width - root.lead * 2
    readonly property int ticks: Math.max(1, Math.round(root.lane / (Math.max(1, root.pitch) * 4))) * 4

    implicitWidth: NihilStyle.s(220)
    implicitHeight: NihilStyle.s(20)
    activeFocusOnTab: root.handled && root.enabled
    Accessible.role: root.handled ? Accessible.Slider : Accessible.ProgressBar
    Accessible.name: root.name

    function snap(next: real): real {
        const stepped = root.stepSize > 0 ? Math.round((next - root.from) / root.stepSize) * root.stepSize + root.from : next
        return NihilStyle.clamp(Number(stepped.toFixed(4)), root.from, root.to)
    }
    function held(px: real): real {
        const next = root.snap(root.from + NihilStyle.clamp((px - root.lead) / Math.max(1, root.lane), 0, 1) * root.span)
        root._held = (next - root.from) / root.span
        root.moved(next)
        return next
    }
    function nudge(steps: int): void {
        const next = root.snap(root.value + steps * (root.stepSize > 0 ? root.stepSize : root.span / 20))
        root.moved(next)
        root.seekRequested(next)
    }
    Keys.onLeftPressed: if (root.handled) root.nudge(-1)
    Keys.onDownPressed: if (root.handled) root.nudge(-1)
    Keys.onRightPressed: if (root.handled) root.nudge(1)
    Keys.onUpPressed: if (root.handled) root.nudge(1)

    ShaderEffect {
        anchors.fill: parent
        visible: root.lane > 0
        readonly property size box: Qt.size(width, height)
        readonly property real level: root.shown
        readonly property real ticks: root.ticks
        readonly property real lead: root.lead
        property real lift: root.enabled && root.handled && (hand.containsMouse || hand.pressed || root.activeFocus) ? 1 : 0
        readonly property real needle: root.handled ? 1 : 0
        readonly property real unit: Math.min(NihilStyle.scale, height / 12, root.lead / 6)
        readonly property real px: 1 / Math.max(1, root.QsWindow.window?.devicePixelRatio ?? 1)
        readonly property color trackColor: NihilStyle.fillPressed
        readonly property color tickColor: root.enabled ? NihilStyle.textTertiary : NihilStyle.fillHover
        readonly property color fillColor: Qt.alpha(root.fillColor, root.enabled ? 1 : 0.5)
        readonly property color thumbColor: root.enabled ? NihilStyle.text : NihilStyle.textTertiary
        fragmentShader: Qt.resolvedUrl("ruler.frag.qsb")
        Behavior on lift { NumberAnimation { duration: NihilStyle.durationShort; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: hand
        anchors.fill: parent
        anchors.topMargin: -NihilStyle.s(6)
        anchors.bottomMargin: -NihilStyle.s(6)
        enabled: root.handled
        hoverEnabled: root.handled && root.enabled
        cursorShape: Qt.PointingHandCursor
        property real last: 0
        onPressed: event => hand.last = root.held(event.x)
        onPositionChanged: event => { if (hand.pressed) hand.last = root.held(event.x) }
        onReleased: root.seekRequested(hand.last)
        onWheel: event => root.nudge((event.angleDelta.y > 0 ? 1 : -1) * 2)
    }
    NFocusRing { round: NihilStyle.r(6); gap: NihilStyle.s(4) }
}
