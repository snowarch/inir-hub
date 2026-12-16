pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.functions
import qs.modules.silknir.core

// Everbloom vector ornament (24x24 logical viewBox), loaded only while visible.
Item {
    id: root

    property real size: 22
    property color strokeColor: SilkStyle.colorSilk

    implicitWidth: root.size
    implicitHeight: root.size

    Loader {
        anchors.fill: parent
        active: root.visible
        sourceComponent: Shape {
            width: 24
            height: 24
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                xScale: root.width / 24.0
                yScale: root.height / 24.0
            }

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    path: "M12 2 C13.6 6, 13.6 8.5, 12 10.5 C10.4 8.5, 10.4 6, 12 2 Z "
                        + "M12 22 C13.6 18, 13.6 15.5, 12 13.5 C10.4 15.5, 10.4 18, 12 22 Z "
                        + "M2 12 C6 10.4, 8.5 10.4, 10.5 12 C8.5 13.6, 6 13.6, 2 12 Z "
                        + "M22 12 C18 10.4, 15.5 10.4, 13.5 12 C15.5 13.6, 18 13.6, 22 12 Z"
                }
            }

            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: ColorUtils.applyAlpha(root.strokeColor, 0.8)
                PathSvg {
                    path: "M5 5 C8.5 7, 10 8.5, 11 11 C8.5 10, 7 8.5, 5 5 Z "
                        + "M19 5 C15.5 7, 14 8.5, 13 11 C15.5 10, 17 8.5, 19 5 Z "
                        + "M5 19 C8.5 17, 10 15.5, 11 13 C8.5 14, 7 15.5, 5 19 Z "
                        + "M19 19 C15.5 17, 14 15.5, 13 13 C15.5 14, 17 15.5, 19 19 Z"
                }
            }
        }
    }
}
