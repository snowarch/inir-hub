import qs.modules.common.widgets

// A glyph as a drawing of the widget: ink, thin, never on a disc.
MaterialSymbol {
    required property var leaf
    property real size: 24
    iconSize: leaf.face.px(size)
    fill: 0
    font.weight: 300
    color: leaf.ink
}
