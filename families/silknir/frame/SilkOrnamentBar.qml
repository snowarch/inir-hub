pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common.functions
import qs.modules.silknir.core

// 1:1 Silksong horizontal ornamental divider bar (matches refs/silksong/overview_idea.png):
// - variant: "top"    -> Hornet stylized mask emblem + interlaced silk arms + tapered needles
// - variant: "bottom" -> Carved weaver oval medallion + interlaced silk arms + tapered needles
// Adapts cleanly to any container width without distorting the central emblem (0 raster, 0 blur, 0 timers).
Item {
    id: root

    property string variant: "top" // "top" | "bottom"
    property color strokeColor: SilkStyle.colorSilk
    property color carveColor: SilkStyle.colorVoid
    property real ornamentOpacity: SilkStyle.ornamentOpacity

    readonly property bool isTop: root.variant !== "bottom"
    readonly property real coreBaseWidth: root.isTop ? 240.0 : 220.0
    readonly property real coreBaseHeight: root.isTop ? 24.0 : 18.0
    readonly property real fitScale: root.width > 0 ? Math.min(1.0, root.width / root.coreBaseWidth) : 1.0
    readonly property real renderedCoreWidth: root.coreBaseWidth * root.fitScale
    readonly property real sideExtensionWidth: Math.max(0, (root.width - root.renderedCoreWidth) / 2.0 + 4.0)
    readonly property real needleCenterY: root.isTop ? (root.height * 0.56) : (root.height * 0.52)

    implicitWidth: root.coreBaseWidth
    implicitHeight: root.coreBaseHeight
    opacity: root.ornamentOpacity

    // Left tapered silk needle extension (only visible when container is wider than core ornament)
    Rectangle {
        visible: root.visible && root.sideExtensionWidth > 6
        anchors.left: parent.left
        y: Math.round(root.needleCenterY)
        width: root.sideExtensionWidth
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: ColorUtils.applyAlpha(root.strokeColor, 0.0) }
            GradientStop { position: 0.55; color: ColorUtils.applyAlpha(root.strokeColor, 0.52) }
            GradientStop { position: 1.0; color: ColorUtils.applyAlpha(root.strokeColor, 0.92) }
        }
    }

    // Right tapered silk needle extension (symmetric)
    Rectangle {
        visible: root.visible && root.sideExtensionWidth > 6
        anchors.right: parent.right
        y: Math.round(root.needleCenterY)
        width: root.sideExtensionWidth
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: ColorUtils.applyAlpha(root.strokeColor, 0.92) }
            GradientStop { position: 0.45; color: ColorUtils.applyAlpha(root.strokeColor, 0.52) }
            GradientStop { position: 1.0; color: ColorUtils.applyAlpha(root.strokeColor, 0.0) }
        }
    }

    // Central 1:1 sculpted vector emblem + interlaced silk arms (lazy-loaded only while visible)
    Loader {
        id: ornamentLoader
        anchors.centerIn: parent
        width: root.renderedCoreWidth
        height: root.coreBaseHeight * root.fitScale
        active: root.visible && root.width > 36
        sourceComponent: root.isTop ? topOrnamentComp : bottomOrnamentComp
    }

    Component {
        id: topOrnamentComp

        Shape {
            width: 240
            height: 24
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: false
            transform: Scale {
                xScale: root.fitScale
                yScale: root.fitScale
            }

            // Hornet stylized mask with cutout almond eyes (OddEvenFill -> crisp transparent eyes)
            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                fillRule: ShapePath.OddEvenFill
                PathSvg {
                    path: "M 113.8 14.8 C 113.0 9.6, 114.2 4.0, 116.5 0.9 "
                        + "C 116.2 5.4, 117.4 9.7, 120.0 10.6 "
                        + "C 122.6 9.7, 123.8 5.4, 123.5 0.9 "
                        + "C 125.8 4.0, 127.0 9.6, 126.2 14.8 "
                        + "C 125.5 18.8, 122.8 21.8, 120.0 23.0 "
                        + "C 117.2 21.8, 114.5 18.8, 113.8 14.8 Z "
                        + "M 116.1 14.7 C 117.4 14.9, 118.4 16.5, 118.1 18.3 "
                        + "C 117.0 18.1, 115.9 16.6, 116.1 14.7 Z "
                        + "M 123.9 14.7 C 122.6 14.9, 121.6 16.5, 121.9 18.3 "
                        + "C 123.0 18.1, 124.1 16.6, 123.9 14.7 Z"
                }
            }

            // Left & right sweeping collar wings flanking Hornet's mask + outer interlaced silk tips
            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    // Left wing-prong & diamond thorn-crest
                    path: "M 113.2 12.6 C 109.2 14.6, 105.6 15.6, 101.6 15.2 "
                        + "C 104.8 17.6, 108.8 20.6, 115.0 22.8 "
                        + "C 111.0 19.6, 109.4 16.8, 112.4 14.4 Z "
                        + "M 58.0 14.0 L 52.0 10.2 L 45.5 13.4 L 4.0 13.6 L 45.5 14.4 L 52.0 16.8 Z "
                        // Right mirror wing-prong & diamond thorn-crest
                        + "M 126.8 12.6 C 130.8 14.6, 134.4 15.6, 138.4 15.2 "
                        + "C 135.2 17.6, 131.2 20.6, 125.0 22.8 "
                        + "C 129.0 19.6, 130.6 16.8, 127.6 14.4 Z "
                        + "M 182.0 14.0 L 188.0 10.2 L 194.5 13.4 L 236.0 13.6 L 194.5 14.4 L 188.0 16.8 Z"
                }
            }

            // Interlaced silk weave ribbons (upper arch + lower counter-arch on both sides)
            ShapePath {
                strokeWidth: 1.55
                strokeColor: root.strokeColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    // Left weave: upper strand arching over, lower strand sweeping under + thorn barb
                    path: "M 111.5 13.4 C 102.0 15.8, 92.0 11.4, 82.0 11.6 C 72.0 11.8, 66.0 16.6, 58.0 14.0 "
                        + "M 105.5 16.2 C 95.5 17.4, 87.5 16.6, 78.5 16.4 C 70.0 16.2, 64.5 13.0, 56.5 13.2 "
                        + "M 65.5 16.0 L 63.2 18.8 L 60.8 15.8 "
                        // Right mirror weave
                        + "M 128.5 13.4 C 138.0 15.8, 148.0 11.4, 158.0 11.6 C 168.0 11.8, 174.0 16.6, 182.0 14.0 "
                        + "M 134.5 16.2 C 144.5 17.4, 152.5 16.6, 161.5 16.4 C 170.0 16.2, 175.5 13.0, 183.5 13.2 "
                        + "M 174.5 16.0 L 176.8 18.8 L 179.2 15.8"
                }
            }
        }
    }

    Component {
        id: bottomOrnamentComp

        Shape {
            width: 220
            height: 18
            preferredRendererType: Shape.CurveRenderer
            layer.enabled: false
            transform: Scale {
                xScale: root.fitScale
                yScale: root.fitScale
            }

            // Central vertical oval Silksong medallion
            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    path: "M 110.0 1.4 C 113.8 1.4, 116.4 4.8, 116.4 9.0 "
                        + "C 116.4 13.2, 113.8 16.6, 110.0 16.6 "
                        + "C 106.2 16.6, 103.6 13.2, 103.6 9.0 "
                        + "C 103.6 4.8, 106.2 1.4, 110.0 1.4 Z"
                }
            }

            // Carved weaver spine & symmetrical leaf-chevron veins inside the oval medallion
            ShapePath {
                strokeWidth: 1.15
                strokeColor: root.carveColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathSvg {
                    path: "M 110.0 2.6 L 110.0 15.4 "
                        + "M 106.4 6.2 L 110.0 4.6 L 113.6 6.2 "
                        + "M 105.6 9.5 L 110.0 7.7 L 114.4 9.5 "
                        + "M 106.4 12.8 L 110.0 11.0 L 113.6 12.8"
                }
            }

            // Symmetric flanking hooks & outer tapered thorn needles
            ShapePath {
                strokeWidth: -1
                strokeColor: "transparent"
                fillColor: root.strokeColor
                PathSvg {
                    // Left flanking wing-hook & outer needle crest
                    path: "M 101.8 13.8 C 97.6 12.4, 96.2 9.4, 99.6 7.0 "
                        + "C 95.8 7.8, 93.4 9.4, 89.2 9.6 "
                        + "C 94.0 11.4, 97.2 13.6, 101.8 13.8 Z "
                        + "M 58.0 9.6 L 52.0 6.4 L 46.0 9.0 L 4.0 9.4 L 46.0 10.2 L 52.0 11.8 Z "
                        // Right mirror flanking wing-hook & outer needle crest
                        + "M 118.2 13.8 C 122.4 12.4, 123.8 9.4, 120.4 7.0 "
                        + "C 124.2 7.8, 126.6 9.4, 130.8 9.6 "
                        + "C 126.0 11.4, 122.8 13.6, 118.2 13.8 Z "
                        + "M 162.0 9.6 L 168.0 6.4 L 174.0 9.0 L 216.0 9.4 L 174.0 10.2 L 168.0 11.8 Z"
                }
            }

            // Interlaced silk weave arms flanking the bottom oval medallion
            ShapePath {
                strokeWidth: 1.45
                strokeColor: root.strokeColor
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    // Left weave
                    path: "M 97.5 10.6 C 89.0 10.2, 81.5 6.4, 73.0 6.8 C 66.0 7.2, 62.5 11.0, 56.5 9.6 "
                        + "M 93.0 9.4 C 84.5 11.6, 76.0 10.8, 67.5 10.2 C 63.0 9.8, 60.5 8.8, 56.5 9.4 "
                        + "M 64.5 10.6 L 62.5 13.2 L 60.2 10.4 "
                        // Right mirror weave
                        + "M 122.5 10.6 C 131.0 10.2, 138.5 6.4, 147.0 6.8 C 154.0 7.2, 157.5 11.0, 163.5 9.6 "
                        + "M 127.0 9.4 C 135.5 11.6, 144.0 10.8, 152.5 10.2 C 157.0 9.8, 159.5 8.8, 163.5 9.4 "
                        + "M 155.5 10.6 L 157.5 13.2 L 159.8 10.4"
                }
            }
        }
    }
}
