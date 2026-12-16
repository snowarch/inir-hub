pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.silknir.core

// Corner L-filigree ornament (180x130), upright for TL and rotated 180 deg for BR.
Item {
    id: root

    property bool flipped: false
    property bool showEndArrows: true
    property color strokeColor: SilkStyle.colorSilk

    implicitWidth: 180
    implicitHeight: 130
    rotation: root.flipped ? 180 : 0

    Loader {
        anchors.fill: parent
        active: root.visible
        sourceComponent: Item {
            anchors.fill: parent

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: 1.8
                    strokeColor: root.strokeColor
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathSvg {
                        path: "M16 122 L16 26 L26 16 L166 16"
                    }
                }

                ShapePath {
                    strokeWidth: -1
                    strokeColor: "transparent"
                    fillColor: root.showEndArrows ? root.strokeColor : "transparent"
                    PathSvg {
                        path: "M16 126 L11 108 L16 112 L21 108 Z M174 16 L156 11 L160 16 L156 21 Z"
                    }
                }

                ShapePath {
                    strokeWidth: 1.35
                    strokeColor: root.strokeColor
                    fillColor: "transparent"
                    PathSvg {
                        path: "M24 60 C36 50, 36 34, 26 24 C38 20, 54 20, 68 30"
                    }
                }

                ShapePath {
                    strokeWidth: 1.2
                    strokeColor: root.strokeColor
                    fillColor: "transparent"
                    PathSvg {
                        path: "M16 84 C26 76, 28 66, 22 56 M90 16 C80 26, 70 28, 60 22"
                    }
                }
            }

            SilkBloom {
                x: 12
                y: 12
                size: 22
                visible: root.visible
                strokeColor: root.strokeColor
            }
        }
    }
}
