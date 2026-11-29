pragma ComponentBehavior: Bound

// Big soft lights drifting behind the card's content: radial gradients in the theme's colours, each on its own
// slow loop so together they shimmer and never repeat the same picture; the bass makes them a little brighter.
// Masked to the card's corners. Moves only while the card is on screen.

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.modules.common
import qs.modules.ii.kit

Item {
    id: root

    property real radius: 0
    property real bass: 0
    property bool running: false

    property real t: 0
    // 20 steps a second is plenty for lights this slow, and a third of the cost of redrawing every frame.
    Timer {
        interval: 50
        repeat: true
        running: root.running && root.visible
        onTriggered: root.t += interval / 1000 * 2
    }

    component Blob: Shape {
        id: blob
        property real size: 100
        property color tint: SidebarStyle.accent
        property real strength: 0.25
        property real cx: 0
        property real cy: 0
        x: blob.cx - blob.size / 2
        y: blob.cy - blob.size / 2
        width: blob.size
        height: blob.size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: blob.size / 2; centerY: blob.size / 2; centerRadius: blob.size / 2
                focalX: blob.size / 2; focalY: blob.size / 2
                GradientStop { position: 0; color: Qt.alpha(blob.tint, blob.strength) }
                GradientStop { position: 0.55; color: Qt.alpha(blob.tint, blob.strength * 0.35) }
                GradientStop { position: 1; color: Qt.alpha(blob.tint, 0) }
            }
            PathAngleArc {
                centerX: blob.size / 2; centerY: blob.size / 2
                radiusX: blob.size / 2; radiusY: blob.size / 2
                startAngle: 0; sweepAngle: 360
            }
        }
    }

    Item {
        id: lights
        anchors.fill: parent
        visible: false
        layer.enabled: true

        // Each light circles on its own periods (seconds-scale, prime-ish ratios), so the mix keeps changing.
        Blob {
            size: root.width * (0.95 + 0.08 * root.bass)
            tint: SidebarStyle.accent
            strength: 0.4 + 0.25 * root.bass
            cx: root.width * (0.28 + 0.18 * Math.sin(root.t * 0.21))
            cy: root.height * (0.22 + 0.14 * Math.cos(root.t * 0.17))
        }
        Blob {
            size: root.width * 0.8
            tint: Appearance.colors.colTertiary
            strength: 0.32 + 0.15 * root.bass
            cx: root.width * (0.75 + 0.15 * Math.cos(root.t * 0.13 + 1.3))
            cy: root.height * (0.55 + 0.25 * Math.sin(root.t * 0.11 + 0.4))
        }
        Blob {
            size: root.width * 0.7
            tint: Appearance.colors.colSecondary
            strength: 0.3 + 0.15 * root.bass
            cx: root.width * (0.35 + 0.25 * Math.sin(root.t * 0.09 + 2.1))
            cy: root.height * (0.85 + 0.12 * Math.cos(root.t * 0.19 + 0.8))
        }
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: lights
        maskEnabled: true
        maskSource: mask
    }
}
