pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.widgets

// A device's glyph inside a ring that fills with its battery. Each face passes its family's inks, so the ring reads
// on any plate; with no battery reading only the glyph shows.
Item {
    id: root

    property string glyph: "bluetooth"
    property int level: -1
    property color ink
    property color track
    property real stroke: 2
    // The arc runs from empty to the level when the ring first shows, and glides when the level changes.
    property bool animate: false
    property real shown: 0
    Behavior on shown { enabled: root.animate; NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
    Component.onCompleted: root.shown = Qt.binding(() => Math.max(0, root.level))

    implicitWidth: 32
    implicitHeight: 32

    Shape {
        id: ring
        readonly property real r: width / 2 - root.stroke / 2
        anchors.fill: parent
        visible: root.level >= 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.track
            strokeWidth: root.stroke
            fillColor: "transparent"
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: root.ink
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * root.shown / 100 }
        }
    }
    MaterialSymbol {
        anchors.centerIn: parent
        text: root.glyph
        iconSize: Math.round(Math.min(root.width, root.height) * 0.52)
        color: root.ink
    }
}
