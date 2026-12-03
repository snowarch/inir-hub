import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.modules.ii.frame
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
    property real smoothing: MaterialFrame.smoothing
    property var barBodies: []
    property var sidebarBodies: []
    readonly property var bodies: {
        const list=Array.from(root.barBodies ?? []).concat(root.sidebarBodies ?? [])
        if (root.dockSpan>0 && root.dockDepth>0)
            list.push({edge: root.dockEdge, center: (root.dockEdge==="left" || root.dockEdge==="right" ? height : width)/2,
                span: root.dockSpan, depth: root.dockDepth})
        return list
    }
    readonly property var bands: [topDepth,rightDepth,bottomDepth,leftDepth]
    readonly property var outline: Contour.opening(width,height,bands,corner,joinRadius,capRadius,bodies,smoothing)
    readonly property bool banded: root.bands.some(depth => depth > 0)
    // The rim's own line: the silhouette half a pixel in, so the whole stroke stands on the fill.
    readonly property real rimInset: 0.5
    readonly property var rim: root.glassEdge ? Contour.opening(width,height,bands.map(depth => Math.max(0,depth-rimInset)),
        corner > 0 ? corner+rimInset : 0,joinRadius+rimInset,Math.max(0,capRadius-rimInset),
        bodies.map(b => Object.assign({},b,{span:b.span-2*rimInset,depth:b.depth-rimInset})),smoothing) : []
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: root.fill
        fillRule: ShapePath.OddEvenFill
        PathSvg { path: Contour.path(root.width,root.height,root.outline,root.banded) }
    }

    // The compositor has a binary mask. A thin antialiased rim covers its
    // quantized boundary, on the drawn edges only: never along the screen's.
    ShapePath {
        strokeWidth: root.glassEdge ? 1 : -1
        strokeColor: Appearance.glassRim
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.FlatCap
        PathSvg { path: root.glassEdge ? Contour.strokePath(root.rim) : "" }
    }
}
