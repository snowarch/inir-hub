import QtQuick
import qs.modules.iris.style

// Where the desktop's picture runs out into the page: the page's own colour rising from an edge and thinning to nothing,
// on a curve so no line shows where it ends. What stands on it needs no box of its own.
Item {
    id: root
    property color page: IrisStyle.surfaceOpaque
    property string edge: "bottom"
    // How solid it is at the edge itself.
    property real depth: 1
    readonly property bool upright: root.edge === "left" || root.edge === "right"
    readonly property bool back: root.edge === "top" || root.edge === "left"
    readonly property var curve: [0, 0.03, 0.11, 0.26, 0.46, 0.67, 0.84, 0.95, 1]
    function veil(at: int): color { return Qt.alpha(root.page, root.depth * root.curve[root.back ? 8 - at : at]) }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: root.upright ? Gradient.Horizontal : Gradient.Vertical
            GradientStop { position: 0; color: root.veil(0) }
            GradientStop { position: 0.125; color: root.veil(1) }
            GradientStop { position: 0.25; color: root.veil(2) }
            GradientStop { position: 0.375; color: root.veil(3) }
            GradientStop { position: 0.5; color: root.veil(4) }
            GradientStop { position: 0.625; color: root.veil(5) }
            GradientStop { position: 0.75; color: root.veil(6) }
            GradientStop { position: 0.875; color: root.veil(7) }
            GradientStop { position: 1; color: root.veil(8) }
        }
    }
}
