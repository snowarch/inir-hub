import QtQuick
import Quickshell.Widgets
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// A small square sleeve: a widget's picture whole on a plate of the page's colour, a picture from edge to edge
// (`bleeds`), or a glyph while there is neither.
ClippingRectangle {
    id: root

    property string source: ""
    property string glyph: "widgets"
    property bool bleeds: false
    readonly property real inset: root.bleeds ? 0 : Math.round(root.width * 0.1)

    radius: IrisStyle.radiusChip
    color: IrisTone.key

    IrisImage {
        id: shot
        anchors.fill: parent
        anchors.margins: root.inset
        source: root.source
        fillMode: root.bleeds ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        decodeWidth: Math.round(root.width * (root.bleeds ? 3 : 2))
        decodeHeight: root.bleeds ? 0 : Math.round(root.height * 2)
        visible: root.source.length > 0 && shot.painted
    }
    MaterialSymbol {
        anchors.centerIn: parent
        visible: !shot.visible
        text: root.glyph
        fill: 1
        iconSize: Math.round(root.width * 0.5)
        color: IrisTone.ink
    }
}
