import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property real size: Lattice.s(24)
    property bool lit: false
    property bool held: false
    property color tone: Lattice.accent
    readonly property real gap: Math.max(1, Math.round(root.size * 0.09))
    readonly property real cell: (root.size - root.gap) / 2
    readonly property real round: Math.max(1, Math.round(root.cell * 0.28))

    implicitWidth: root.size
    implicitHeight: root.size
    scale: root.held ? 0.88 : 1
    Behavior on scale { NumberAnimation { duration: Lattice.quick; easing.type: Easing.OutCubic } }

    readonly property bool sail: Lattice.bar.startIcon !== "waffle"

    // Scalable two-tone sail. Geometry is expressed in a single 24-unit viewbox.
    Shape {
        visible: root.sail
        width: 24
        height: 24
        transform: Scale { xScale: root.size / 24; yScale: root.size / 24 }
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: root.tone
            PathSvg { path: "M 13 0 L 23 17 H 13 Z M 0 19 H 24 L 20 23 H 4 Z" }
        }
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.tint(root.tone, Lattice.ink(root.lit ? 0.34 : 0.2))
            PathSvg { path: "M 11 5 V 17 H 3 Z" }
        }
    }

    Repeater {
        model: root.sail ? 0 : 4
        Rectangle {
            required property int index
            readonly property bool key: index === 1
            x: (index % 2) * (root.cell + root.gap)
            y: Math.floor(index / 2) * (root.cell + root.gap)
            width: root.cell
            height: root.cell
            radius: root.round
            topRightRadius: key ? root.cell / 2 : root.round
            color: key ? root.tone : Lattice.veil(root.tone, root.lit ? 0.92 : 0.62)
            Behavior on color { ColorAnimation { duration: Lattice.brisk } }
        }
    }
}
