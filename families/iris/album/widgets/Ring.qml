import QtQuick
import QtQuick.Shapes
import qs.modules.iris.style

// A share of something as a round stroke closing on itself, its empty part the same hue, faint.
Item {
    id: root
    property real value: 0
    property color tint: IrisTone.spark
    property real stroke: 10
    property real shown: Math.max(0, Math.min(1, root.value))
    Behavior on shown { enabled: IrisStyle.motionEnabled; NumberAnimation { duration: IrisStyle.duration(620); easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(root.tint, 0.2) // iris-literal: the ring's empty part
            strokeWidth: root.stroke
            fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.stroke) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: root.tint
            strokeWidth: root.stroke
            capStyle: ShapePath.RoundCap
            fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.stroke) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(0.1, 359.9 * root.shown) }
        }
    }
}
