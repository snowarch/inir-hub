import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: root

    property string level: "flyout"
    property color color: root.level === "canvas" ? Lattice.canvas
        : root.level === "sheet" ? Lattice.sheet
        : root.level === "layer" ? Lattice.layer
        : Lattice.flyout
    property real radius: root.level === "layer" ? Lattice.radiusCard : Lattice.radiusPanel
    property real topLeftRadius: root.radius
    property real topRightRadius: root.radius
    property real bottomLeftRadius: root.radius
    property real bottomRightRadius: root.radius
    property int elevation: root.level === "flyout" ? 28 : root.level === "canvas" ? 18 : root.level === "sheet" ? 40 : 0
    property bool outlined: true
    property color outline: root.level === "layer" ? Lattice.strokeCard : Lattice.strokeSurface
    property bool blurred: Lattice.blurs && (root.level === "canvas" || root.level === "flyout")
    readonly property real fit: Math.max(0, Math.min(root.radius, root.width / 2, root.height / 2))

    readonly property Region region: Region {
        item: root.blurred && root.visible && root.width > 2 && root.height > 2 ? zone : null
        radius: Math.max(0, Math.floor(root.fit - 1))
        topLeftRadius: Math.max(0, Math.floor(Math.min(root.topLeftRadius, root.fit) - 1))
        topRightRadius: Math.max(0, Math.floor(Math.min(root.topRightRadius, root.fit) - 1))
        bottomLeftRadius: Math.max(0, Math.floor(Math.min(root.bottomLeftRadius, root.fit) - 1))
        bottomRightRadius: Math.max(0, Math.floor(Math.min(root.bottomRightRadius, root.fit) - 1))
    }

    Item {
        id: zone
        anchors.fill: parent
        anchors.margins: root.fit > 0 ? 1 : 0
    }

    RectangularShadow {
        anchors.fill: plate
        visible: root.elevation > 0 && root.width > 0
        radius: root.fit
        blur: root.elevation
        spread: -root.elevation / 8
        offset: Qt.vector2d(0, root.elevation / 3)
        color: Lattice.shadow
        cached: true
    }

    Rectangle {
        id: plate
        anchors.fill: parent
        color: root.color
        radius: root.fit
        topLeftRadius: Math.min(root.topLeftRadius, root.fit)
        topRightRadius: Math.min(root.topRightRadius, root.fit)
        bottomLeftRadius: Math.min(root.bottomLeftRadius, root.fit)
        bottomRightRadius: Math.min(root.bottomRightRadius, root.fit)
        border.width: root.outlined ? 1 : 0
        border.color: root.outline
    }
}
