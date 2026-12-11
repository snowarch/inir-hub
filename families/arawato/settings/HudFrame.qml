pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.modules.arawato.style
Item {
    id: root
    property int cut: 7
    property color fillColor: "transparent"
    property color borderColor: ArawatoStyle.hudSand
    property int borderWidth: 1
    property bool doubleLine: false
    property color innerBorderColor: ArawatoStyle.hudLine
    function octPoints(w: real, h: real, c: real, pad: real): var {
        const l = pad
        const r = Math.max(l + 2, w - pad)
        const t = pad
        const b = Math.max(t + 2, h - pad)
        const k = Math.max(0, Math.min(c, Math.min((r - l) * 0.35, (b - t) * 0.35)))
        return [Qt.point(l + k, t), Qt.point(r - k, t), Qt.point(r, t + k), Qt.point(r, b - k), Qt.point(r - k, b), Qt.point(l + k, b), Qt.point(l, b - k), Qt.point(l, t + k), Qt.point(l + k, t)]
    }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        anchors.fill: parent
        visible: width > 6 && height > 6
        antialiasing: true
        ShapePath {
            strokeWidth: root.borderWidth
            strokeColor: root.borderColor
            fillColor: root.fillColor
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.octPoints(root.width, root.height, root.cut, 0.5) }
        }
        ShapePath {
            strokeWidth: root.doubleLine ? 1 : 0
            strokeColor: root.innerBorderColor
            fillColor: "transparent"
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.octPoints(root.width, root.height, Math.max(2, root.cut - 2), 3.5) }
        }
    }
}

