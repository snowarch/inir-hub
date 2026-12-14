pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.modules.iris.style
import qs.modules.iris.components

// The Applications constellation wears the same eclipse light as Settings,
// with the compact relief of an optical mark rather than an editorial illustration.
Item {
    id: root
    property Item host: null
    readonly property bool mono: !root.host || !Qt.colorEqual(root.host.color, IrisStyle.accent)
    property color ink: root.host ? root.host.color : IrisStyle.text
    readonly property real side: Math.min(width, height)
    readonly property bool lit: root.visible && !root.mono && root.side >= 20
    Accessible.ignored: true

    component Constellation: Item {
        id: face
        Shape {
            width: 100
            height: 100
            anchors.centerIn: parent
            scale: Math.min(face.width, face.height) / 100
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: root.ink
                PathSvg {
                    path: "M 38 50 A 12 12 0 1 0 62 50 A 12 12 0 1 0 38 50 Z"
                        + " M 40 21 A 10 10 0 1 0 60 21 A 10 10 0 1 0 40 21 Z"
                        + " M 65.11 35.5 A 10 10 0 1 0 85.11 35.5 A 10 10 0 1 0 65.11 35.5 Z"
                        + " M 65.11 64.5 A 10 10 0 1 0 85.11 64.5 A 10 10 0 1 0 65.11 64.5 Z"
                        + " M 40 79 A 10 10 0 1 0 60 79 A 10 10 0 1 0 40 79 Z"
                        + " M 14.89 64.5 A 10 10 0 1 0 34.89 64.5 A 10 10 0 1 0 14.89 64.5 Z"
                        + " M 14.89 35.5 A 10 10 0 1 0 34.89 35.5 A 10 10 0 1 0 14.89 35.5 Z"
                }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.lit
        sourceComponent: IrisLight {
            id: light
            // A Hub update may reach an older shell before its glyph renderer.
            Component.onCompleted: if ("compact" in light) light.compact = true
            surface: "lights"
            centre: Qt.point(0.5, 0.5)
            reach: 1.08
            apart: 0.82
            way: -38
            seed: 0.27
            // Follow the icon's pointer with the native IrisLight wake; the dock owns clicks.
            // GlyphField gates the effect and releases its texture when the hand settles.
            tracker: root.host ?? root
            art: Component { Constellation {} }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.visible && !root.lit
        sourceComponent: Constellation {}
    }
}
