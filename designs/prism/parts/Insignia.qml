import QtQuick
import QtQuick.Shapes
import qs.modules.iris.style

// Four optical tiles: a recognisable app grid, cut from Prism's one spectrum.
// The narrow lit facet gives each tile depth at Dock size, without a surrounding badge or a moving effect.
Item {
    id: root
    property Item host: null
    readonly property bool mono: !!root.host && !Qt.colorEqual(root.host.color, IrisStyle.accent)
    property color ink: !root.host || Qt.colorEqual(root.host.color, IrisStyle.accent) ? IrisStyle.text : root.host.color
    readonly property var stops: IrisStyle.prismStops
    readonly property var bands: [1, 3, 0, 5]
    readonly property real side: Math.round(Math.min(width, height) * 0.84)
    readonly property real gap: Math.max(2, Math.round(root.side * 0.12))
    function tone(index: int): color { return root.mono ? root.ink : root.stops[root.bands[index]] }
    Accessible.ignored: true

    Grid {
        anchors.centerIn: parent
        columns: 2
        spacing: root.gap
        Repeater {
            model: 4
            delegate: Rectangle {
                id: tile
                required property int index
                width: Math.floor((root.side - root.gap) / 2)
                height: width
                radius: Math.max(1, Math.round(width * 0.24))
                readonly property color tone: root.tone(index)
                gradient: Gradient {
                    GradientStop { position: 0; color: root.mono ? tile.tone : Qt.lighter(tile.tone, 1.28) }
                    GradientStop { position: 0.46; color: tile.tone }
                    GradientStop { position: 1; color: root.mono ? tile.tone : Qt.darker(tile.tone, 1.28) }
                }
                Shape {
                    anchors.fill: parent
                    visible: !root.mono
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: Qt.lighter(tile.tone, 1.5)
                        startX: tile.radius; startY: 1
                        PathLine { x: tile.width - tile.radius; y: 1 }
                        PathQuad { x: tile.width - 1; y: tile.radius; controlX: tile.width - 1; controlY: 1 }
                        PathLine { x: tile.radius; y: tile.height * 0.52 }
                        PathLine { x: 1; y: tile.height * 0.52 }
                        PathLine { x: 1; y: tile.radius }
                        PathQuad { x: tile.radius; y: 1; controlX: 1; controlY: 1 }
                    }
                }
            }
        }
    }
}
