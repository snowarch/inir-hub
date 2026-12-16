pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.functions
import qs.modules.silknir.core

// Silksong spool disc rendered via Shape.CurveRenderer inside Loader { active: visible }.
// RotationAnimation runs strictly while spinning && visible && worn && motionEffective.
Item {
    id: root

    property bool spinning: false
    property real size: 52

    implicitWidth: root.size
    implicitHeight: root.size

    Item {
        id: discRotor
        anchors.fill: parent

        RotationAnimation {
            target: discRotor
            property: "rotation"
            from: 0
            to: 360
            duration: 10000
            loops: Animation.Infinite
            running: root.spinning && root.visible && SilkState.worn && SilkConfig.motionEffective
        }

        Loader {
            anchors.fill: parent
            active: root.visible
            sourceComponent: Shape {
                width: 56
                height: 56
                preferredRendererType: Shape.CurveRenderer
                transform: Scale {
                    xScale: root.width / 56.0
                    yScale: root.height / 56.0
                }

                // Outer dark spool disc
                ShapePath {
                    strokeWidth: 1.5
                    strokeColor: SilkStyle.colorSilk
                    fillColor: SilkStyle.colorVoid
                    PathAngleArc {
                        centerX: 28; centerY: 28
                        radiusX: 26; radiusY: 26
                        startAngle: 0; sweepAngle: 360
                    }
                }

                // Crimson silk groove arc
                ShapePath {
                    strokeWidth: 4
                    strokeColor: ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.78)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 28; centerY: 28
                        radiusX: 19; radiusY: 19
                        startAngle: -35; sweepAngle: 145
                    }
                }

                // Amber silk groove arc
                ShapePath {
                    strokeWidth: 3.5
                    strokeColor: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.72)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 28; centerY: 28
                        radiusX: 19; radiusY: 19
                        startAngle: 155; sweepAngle: 135
                    }
                }

                // Inner silk ring + spindle hub
                ShapePath {
                    strokeWidth: 1.2
                    strokeColor: SilkStyle.colorSilk
                    fillColor: SilkStyle.colorVoid
                    PathAngleArc {
                        centerX: 28; centerY: 28
                        radiusX: 8; radiusY: 8
                        startAngle: 0; sweepAngle: 360
                    }
                }
            }
        }
    }
}
