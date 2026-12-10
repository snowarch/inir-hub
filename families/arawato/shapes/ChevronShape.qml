pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.modules.arawato.style
import "ShapeGeometry.js" as Geom
Item {
    id: root
    property string shapeMode: ArawatoStyle.shapeMode
    property string pointSide: "left"
    property bool flatStart: false
    property bool flatEnd: false
    property bool active: false
    property bool hovered: false
    readonly property bool isPolyShape: shapeMode === "chevron" || shapeMode === "round" || shapeMode === "puzzle" || shapeMode === "step"
    readonly property color strokeCol: (active || hovered) ? ArawatoStyle.crimson : ArawatoStyle.dim
    readonly property color fillCol: active ? ArawatoStyle.graphiteActive : (hovered ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
    Rectangle {
        visible: !root.isPolyShape && ArawatoStyle.glowEnabled && (root.active || root.hovered)
        anchors.fill: parent; anchors.margins: -2
        radius: root.shapeMode === "round" ? height * 0.5 : (ArawatoStyle.corners > 0 ? ArawatoStyle.corners + 2 : 0)
        color: "transparent"; border.width: 2; border.color: ArawatoStyle.neonGlow
    }
    Rectangle {
        visible: !root.isPolyShape
        anchors.fill: parent
        radius: root.shapeMode === "round" ? height * 0.5 : ArawatoStyle.corners
        color: root.fillCol; border.width: ArawatoStyle.borderWidth; border.color: root.strokeCol
        Rectangle { visible: ArawatoStyle.doubleBorder; anchors.fill: parent; anchors.margins: ArawatoStyle.borderWidth + 1; radius: Math.max(0, parent.radius - ArawatoStyle.borderWidth - 1); color: "transparent"; border.width: 1; border.color: ArawatoStyle.dim }
    }
    Shape {
        id: polyShape
        preferredRendererType: Shape.CurveRenderer
        visible: root.isPolyShape && width > 4 && height > 4
        anchors.fill: parent; antialiasing: true
        function toQtPoints(raw): var { return raw.map(p => Qt.point(p.x, p.y)) }
        readonly property var outerPts: toQtPoints(Geom.shapePoints(root.shapeMode, width, height, ArawatoStyle.notch, root.pointSide, root.flatStart, root.flatEnd, 0.5))
        readonly property var innerPts: toQtPoints(Geom.shapePoints(root.shapeMode, width, height, ArawatoStyle.notch, root.pointSide, root.flatStart, root.flatEnd, 2.0))
        ShapePath {
            strokeWidth: (ArawatoStyle.glowEnabled && (root.active || root.hovered)) ? (ArawatoStyle.borderWidth + 5) : 0
            strokeColor: root.active ? ArawatoStyle.neonGlowStrong : ArawatoStyle.neonGlow
            fillColor: "transparent"; joinStyle: (root.shapeMode === "puzzle" || root.shapeMode === "round") ? ShapePath.RoundJoin : ShapePath.MiterJoin
            PathPolyline { path: polyShape.outerPts.concat([polyShape.outerPts[0]]) }
        }
        ShapePath {
            strokeWidth: ArawatoStyle.borderWidth; strokeColor: root.strokeCol; fillColor: root.fillCol; joinStyle: (root.shapeMode === "puzzle" || root.shapeMode === "round") ? ShapePath.RoundJoin : ShapePath.MiterJoin
            PathPolyline { path: polyShape.outerPts.concat([polyShape.outerPts[0]]) }
        }
        ShapePath {
            strokeWidth: (ArawatoStyle.doubleBorder && (root.shapeMode === "chevron" || root.shapeMode === "round")) ? 1 : 0; strokeColor: ArawatoStyle.dim; fillColor: "transparent"; joinStyle: (root.shapeMode === "puzzle" || root.shapeMode === "round") ? ShapePath.RoundJoin : ShapePath.MiterJoin
            PathPolyline { path: polyShape.innerPts.concat([polyShape.innerPts[0]]) }
        }
    }
}

