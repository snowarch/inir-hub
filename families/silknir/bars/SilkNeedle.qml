pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.silknir.core

// Silksong side needle ornament (18x12 logical viewBox), loaded only while visible.
Item {
    id: root

    property bool mirrored: false
    property color strokeColor: SilkStyle.colorSilk

    implicitWidth: 13
    implicitHeight: 10

    Loader {
        anchors.fill: parent
        active: root.visible
        sourceComponent: Shape {
            width: 18
            height: 12
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                origin.x: root.mirrored ? 9 : 0
                xScale: (root.mirrored ? -1 : 1) * (root.width / 18.0)
                yScale: root.height / 12.0
            }

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    path: "M0 6 L12 1 L10 6 L12 11 Z"
                }
            }

            ShapePath {
                strokeWidth: 1.4
                strokeColor: root.strokeColor
                fillColor: "transparent"
                PathSvg {
                    path: "M10 6 L18 6"
                }
            }
        }
    }
}
