pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.silknir.core

// Silksong crest vector ornament (140x18 logical viewBox), loaded only while visible.
Item {
    id: root

    property color strokeColor: SilkStyle.colorSilk

    implicitWidth: 140
    implicitHeight: 18

    Loader {
        anchors.fill: parent
        active: root.visible
        sourceComponent: Shape {
            width: 140
            height: 18
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                xScale: root.width / 140.0
                yScale: root.height / 18.0
            }

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    path: "M70 1 L74 8 L70 15 L66 8 Z"
                }
            }

            ShapePath {
                strokeWidth: 1.35
                strokeColor: root.strokeColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg {
                    path: "M66 8 C54 2, 38 2, 22 8 C36 6, 48 9, 57 12 M22 8 C13 10, 6 13, 2 16 "
                        + "M74 8 C86 2, 102 2, 118 8 C104 6, 92 9, 83 12 M118 8 C127 10, 134 13, 138 16"
                }
            }
        }
    }
}
