import QtQuick
import Quickshell.Widgets
import qs.modules.common.widgets
import qs.modules.iris.style

// A field of the picture's own colour to print on, as a record sleeve: its two hues turned a little one way or the other,
// deep enough at the foot for white words in any scheme, and one mark as large as the sleeve run off its corner.
ClippingRectangle {
    id: root
    // Degrees round the wheel from the picture's hue, and whether it starts from its second one.
    property real turn: 0
    property bool second: false
    // A hue of its own, in degrees: what must be red (a recording) is red on any picture.
    property real own: -1
    property string glyph: ""
    property string from: "top"
    property bool lit: true
    readonly property real voice: {
        if (root.own >= 0) return 1.5
        const c = IrisStyle.oklchOf(IrisTone.voice)
        return Math.min(1, c[1] / 0.09)
    }
    readonly property real hue: root.own >= 0 ? root.own : IrisStyle.oklchHue(root.second ? IrisTone.spark2 : IrisTone.voice) + root.turn
    readonly property color high: IrisStyle.oklch(0.64, 0.115 * root.voice, root.hue) // iris-literal: a sleeve's own light
    readonly property color low: IrisStyle.oklch(0.43, 0.105 * root.voice, root.hue + 22) // iris-literal: its foot, for white words
    readonly property color gleam: IrisStyle.oklch(0.8, 0.09 * root.voice, root.hue - 26) // iris-literal: the lamp over it
    readonly property color ink: "white" // iris-literal: print on a sleeve, whatever the page
    readonly property color faint: Qt.alpha("white", 0.78) // iris-literal: its small print
    color: root.low
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: root.high }
            GradientStop { position: 1; color: root.low }
        }
    }
    AlbumGlow { anchors.fill: parent; visible: root.lit; lead: root.gleam; second: root.high; strength: 0.45; from: root.from }
    MaterialSymbol {
        visible: root.glyph.length > 0
        x: Math.round(root.width - width * 0.78)
        y: Math.round((root.height - height) * 0.62)
        text: root.glyph
        fill: 1
        iconSize: Math.max(1, Math.round(root.height * 1.25))
        color: root.ink
        opacity: 0.16 // iris-literal: a print in the sleeve's own stock
    }
}
