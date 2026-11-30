import QtQuick
import QtQuick.Shapes
import qs.modules.common
import "Contour.js" as Contour

// One silhouette, including the concave joints, for both paint and blur.
Shape {
    id: root
    required property color fill
    required property real corner
    required property real topDepth
    required property real rightDepth
    required property real bottomDepth
    required property real leftDepth
    property bool glassEdge: false
    antialiasing: true
    property string dockEdge: "bottom"
    property real dockDepth: 0
    property real dockSpan: 0
    property real joinRadius: corner
    property real capRadius: corner
    property var barBodies: []
    readonly property var bodies: {
        const list=Array.from(root.barBodies ?? [])
        if (root.dockSpan>0 && root.dockDepth>0)
            list.push({edge: root.dockEdge, center: (root.dockEdge==="left" || root.dockEdge==="right" ? height : width)/2,
                span: root.dockSpan, depth: root.dockDepth})
        return list
    }
    readonly property var outline: Contour.opening(width,height,[topDepth,rightDepth,bottomDepth,leftDepth],corner,joinRadius,capRadius,bodies)
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        // The compositor has a binary mask. A thin antialiased material rim
        // covers its quantized boundary, without rasterizing any foreground.
        strokeWidth: root.glassEdge ? 1 : -1
        strokeColor: Appearance.colors.colLayer0Border
        fillColor: root.fill
        fillRule: ShapePath.OddEvenFill
        PathSvg { path: Contour.path(root.width,root.height,root.outline) }
    }
}
