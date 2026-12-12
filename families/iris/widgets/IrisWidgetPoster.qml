import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

IrisPosterCard {
    id: card

    property string glyph: "widgets"
    property color tint: IrisStyle.identityOf("gray")
    property string picture: ""

    calm: 0.6
    restGlyph: card.chosen ? "check" : "add"
    Accessible.name: card.title

    IrisImage {
        id: shot
        readonly property real ratio: shot.implicitHeight > 0 ? shot.implicitWidth / shot.implicitHeight : 1
        width: Math.round(Math.min(card.artWidth - 2 * card.pad, card.artHeight * 1.2 * shot.ratio))
        height: Math.round(width / shot.ratio)
        x: Math.round((card.artWidth - width) / 2)
        y: Math.max(card.pad, Math.round((card.artHeight - height) / 2))
        decodeWidth: card.artWidth
        decodeHeight: card.artWidth
        source: card.picture
        fillMode: Image.PreserveAspectFit
        visible: shot.painted
    }
    MaterialSymbol {
        visible: !shot.painted
        x: Math.round(card.artWidth - width * 0.86)
        y: Math.round(card.artHeight - height * 0.84)
        text: card.glyph
        fill: 1
        iconSize: Math.round(84 * card.d)
        color: card.tint
    }
}
