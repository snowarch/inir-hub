import QtQuick
import QtQuick.Shapes

// A single winding-independent silhouette, not overlapping translucent
// rectangles. All four dock orientations share the same edge profile.
Shape {
    id: root

    required property color fill
    required property real corner
    required property real topDepth
    required property real rightDepth
    required property real bottomDepth
    required property real leftDepth
    required property string dockEdge
    required property real dockDepth
    required property real dockSpan

    readonly property real r: Math.max(0, Math.min(corner,
        (width - leftDepth - rightDepth) / 2, (height - topDepth - bottomDepth) / 2))
    preferredRendererType: Shape.CurveRenderer

    component EdgeProfile: QtObject {
        required property string edge
        required property real baseDepth
        required property real length
        required property real start
        required property real end
        readonly property real bump: edge === root.dockEdge
            ? Math.max(0, root.dockDepth - baseDepth) : 0
        readonly property real center: length / 2
        readonly property real span: bump > 0 ? Math.max(0, Math.min(root.dockSpan, end - start)) : 0
        readonly property real lo: Math.max(start, center - span / 2)
        readonly property real hi: Math.min(end, center + span / 2)
        readonly property real fuse: Math.max(0, Math.min(root.corner, bump / 2, lo - start, end - hi))
        readonly property real cap: Math.max(0, Math.min(root.corner, bump - fuse, (hi - lo) / 2))
        readonly property real tip: baseDepth + bump
    }

    EdgeProfile { id: north; edge: "top"; baseDepth: root.topDepth; length: root.width; start: root.leftDepth + root.r; end: root.width - root.rightDepth - root.r }
    EdgeProfile { id: east; edge: "right"; baseDepth: root.rightDepth; length: root.height; start: root.topDepth + root.r; end: root.height - root.bottomDepth - root.r }
    EdgeProfile { id: south; edge: "bottom"; baseDepth: root.bottomDepth; length: root.width; start: root.rightDepth + root.r; end: root.width - root.leftDepth - root.r }
    EdgeProfile { id: west; edge: "left"; baseDepth: root.leftDepth; length: root.height; start: root.bottomDepth + root.r; end: root.height - root.topDepth - root.r }

    ShapePath {
        strokeWidth: -1
        fillColor: root.fill
        fillRule: ShapePath.OddEvenFill
        startX: 0
        startY: 0
        PathLine { x: root.width; y: 0 }
        PathLine { x: root.width; y: root.height }
        PathLine { x: 0; y: root.height }
        PathLine { x: 0; y: 0 }

        PathMove { x: root.leftDepth + root.r; y: root.topDepth }

        // top edge: the dock rises from the inner wall and retracts back into it.
        PathLine { x: north.lo - north.fuse; y: north.baseDepth }
        PathQuad { controlX: north.lo; controlY: north.baseDepth; x: north.lo; y: north.baseDepth + north.fuse }
        PathLine { x: north.lo; y: north.tip - north.cap }
        PathQuad { controlX: north.lo; controlY: north.tip; x: north.lo + north.cap; y: north.tip }
        PathLine { x: north.hi - north.cap; y: north.tip }
        PathQuad { controlX: north.hi; controlY: north.tip; x: north.hi; y: north.tip - north.cap }
        PathLine { x: north.hi; y: north.baseDepth + north.fuse }
        PathQuad { controlX: north.hi; controlY: north.baseDepth; x: north.hi + north.fuse; y: north.baseDepth }
        PathLine { x: north.end; y: north.baseDepth }
        PathQuad { controlX: root.width - root.rightDepth; controlY: root.topDepth; x: root.width - root.rightDepth; y: root.topDepth + root.r }

        // right edge: the dock rises from the inner wall and retracts back into it.
        PathLine { x: root.width - (east.baseDepth); y: east.lo - east.fuse }
        PathQuad { controlX: root.width - (east.baseDepth); controlY: east.lo; x: root.width - (east.baseDepth + east.fuse); y: east.lo }
        PathLine { x: root.width - (east.tip - east.cap); y: east.lo }
        PathQuad { controlX: root.width - (east.tip); controlY: east.lo; x: root.width - (east.tip); y: east.lo + east.cap }
        PathLine { x: root.width - (east.tip); y: east.hi - east.cap }
        PathQuad { controlX: root.width - (east.tip); controlY: east.hi; x: root.width - (east.tip - east.cap); y: east.hi }
        PathLine { x: root.width - (east.baseDepth + east.fuse); y: east.hi }
        PathQuad { controlX: root.width - (east.baseDepth); controlY: east.hi; x: root.width - (east.baseDepth); y: east.hi + east.fuse }
        PathLine { x: root.width - (east.baseDepth); y: east.end }
        PathQuad { controlX: root.width - root.rightDepth; controlY: root.height - root.bottomDepth; x: root.width - root.rightDepth - root.r; y: root.height - root.bottomDepth }

        // bottom edge: the dock rises from the inner wall and retracts back into it.
        PathLine { x: root.width - (south.lo - south.fuse); y: root.height - (south.baseDepth) }
        PathQuad { controlX: root.width - (south.lo); controlY: root.height - (south.baseDepth); x: root.width - (south.lo); y: root.height - (south.baseDepth + south.fuse) }
        PathLine { x: root.width - (south.lo); y: root.height - (south.tip - south.cap) }
        PathQuad { controlX: root.width - (south.lo); controlY: root.height - (south.tip); x: root.width - (south.lo + south.cap); y: root.height - (south.tip) }
        PathLine { x: root.width - (south.hi - south.cap); y: root.height - (south.tip) }
        PathQuad { controlX: root.width - (south.hi); controlY: root.height - (south.tip); x: root.width - (south.hi); y: root.height - (south.tip - south.cap) }
        PathLine { x: root.width - (south.hi); y: root.height - (south.baseDepth + south.fuse) }
        PathQuad { controlX: root.width - (south.hi); controlY: root.height - (south.baseDepth); x: root.width - (south.hi + south.fuse); y: root.height - (south.baseDepth) }
        PathLine { x: root.width - (south.end); y: root.height - (south.baseDepth) }
        PathQuad { controlX: root.leftDepth; controlY: root.height - root.bottomDepth; x: root.leftDepth; y: root.height - root.bottomDepth - root.r }

        // left edge: the dock rises from the inner wall and retracts back into it.
        PathLine { x: west.baseDepth; y: root.height - (west.lo - west.fuse) }
        PathQuad { controlX: west.baseDepth; controlY: root.height - (west.lo); x: west.baseDepth + west.fuse; y: root.height - (west.lo) }
        PathLine { x: west.tip - west.cap; y: root.height - (west.lo) }
        PathQuad { controlX: west.tip; controlY: root.height - (west.lo); x: west.tip; y: root.height - (west.lo + west.cap) }
        PathLine { x: west.tip; y: root.height - (west.hi - west.cap) }
        PathQuad { controlX: west.tip; controlY: root.height - (west.hi); x: west.tip - west.cap; y: root.height - (west.hi) }
        PathLine { x: west.baseDepth + west.fuse; y: root.height - (west.hi) }
        PathQuad { controlX: west.baseDepth; controlY: root.height - (west.hi); x: west.baseDepth; y: root.height - (west.hi + west.fuse) }
        PathLine { x: west.baseDepth; y: root.height - (west.end) }
        PathQuad { controlX: root.leftDepth; controlY: root.topDepth; x: root.leftDepth + root.r; y: root.topDepth }
    }
}
