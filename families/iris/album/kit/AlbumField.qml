import QtQuick
import Quickshell.Widgets
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// The plate a page's one figure is printed on: the page's own card, quiet, with one mark as large as the plate run off its
// corner. Only what must be seen across the room (a recording) has a hue, its `own`, and that one deep and muted.
ClippingRectangle {
    id: root
    // A hue of its own, in degrees: what must be red (a recording) is red on any picture.
    property real own: -1
    property string glyph: ""
    readonly property bool tinted: root.own >= 0
    readonly property color low: root.tinted ? IrisStyle.oklch(0.4, 0.13, root.own) : IrisTone.card // iris-literal: a recording's red, deep enough for white words
    readonly property color ink: root.tinted ? "white" : IrisTone.ink // iris-literal: print on that red
    readonly property color faint: root.tinted ? Qt.alpha("white", 0.78) : IrisTone.ink2 // iris-literal: its small print
    // What is drawn on it (a chart's line, a bar): the page's colour, or the print's own on a hue.
    readonly property color mark: root.tinted ? root.ink : IrisTone.spark
    color: root.low
    // On the page's own card the mark is drawn in light, as on the widgets; on a hue it is a print in the plate's stock.
    Loader {
        active: root.glyph.length > 0 && !root.tinted
        width: Math.round(root.height * 1.12)
        height: width
        x: root.width - Math.round(width * 1.12)
        y: Math.round(root.height * 0.12)
        sourceComponent: IrisLight { glyph: root.glyph; paper: IrisTone.light; tint: IrisTone.spark; warmth: IrisTone.spark2; interactive: false; reach: 1 }
    }
    MaterialSymbol {
        visible: root.glyph.length > 0 && root.tinted
        x: Math.round(root.width - width * 0.78)
        y: Math.round((root.height - height) * 0.62)
        text: root.glyph
        fill: 1
        iconSize: Math.max(1, Math.round(root.height * 1.25))
        color: root.ink
        opacity: 0.07 // iris-literal: a print in the plate's own stock
    }
}
