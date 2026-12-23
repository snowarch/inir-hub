import QtQuick
import QtQuick.Shapes
import qs.modules.iris.style

// The sky over the day: the arch the sun walks from its rise to its set, walked so far in full light, the sun on it. After
// dark the arch is the night's and the moon walks it.
Item {
    id: root
    required property var leaf
    property real share: 0
    property bool day: true
    readonly property real stroke: leaf.face.dp(7)
    readonly property real rx: root.width / 2 - root.stroke - leaf.face.dp(3)
    readonly property real ry: Math.min(root.rx, root.height - root.stroke - leaf.face.dp(4))
    readonly property real cy: root.height - root.stroke / 2 - 1
    readonly property real at: Math.PI * (1 - Math.max(0, Math.min(1, root.share)))
    readonly property color tint: root.day ? leaf.spark : leaf.ink2
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.leaf.key; strokeWidth: root.stroke; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.cy; radiusX: root.rx; radiusY: root.ry; startAngle: 180; sweepAngle: 180 }
        }
        ShapePath {
            strokeColor: root.tint; strokeWidth: root.stroke; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.cy; radiusX: root.rx; radiusY: root.ry; startAngle: 180; sweepAngle: Math.max(0.1, 180 * root.share) }
        }
    }
    Rectangle {
        width: Math.round(root.stroke * 2.3)
        height: width
        radius: width / 2
        x: Math.round(root.width / 2 + Math.cos(root.at) * root.rx - width / 2)
        y: Math.round(root.cy - Math.sin(root.at) * root.ry - height / 2)
        color: root.leaf.ink
    }
}
