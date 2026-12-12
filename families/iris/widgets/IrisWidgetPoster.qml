import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

IrisPosterCard {
    id: card

    property string glyph: "widgets"
    property color tint: IrisStyle.identityOf("gray")
    property string picture: ""

    calm: 0.42
    restGlyph: card.chosen ? "check" : "add"
    Accessible.name: card.title

    IrisImage {
        id: shot
        readonly property real ratio: shot.implicitHeight > 0 ? shot.implicitWidth / shot.implicitHeight : 1
        width: Math.round(Math.min(card.artWidth - 2.4 * card.pad, (card.artHeight - 1.2 * card.pad) * shot.ratio))
        height: Math.round(width / shot.ratio)
        x: Math.round((card.artWidth - width) / 2)
        y: Math.round((card.artHeight - 1.2 * card.pad - height) / 2)
        decodeWidth: card.artWidth
        decodeHeight: card.artWidth
        source: card.picture
        fillMode: Image.PreserveAspectFit
        visible: shot.painted
    }
    Loader {
        anchors.fill: parent
        active: !shot.painted
        sourceComponent: LitGlyph {
            glyph: card.glyph
            ground: "transparent"
            tint: IrisStyle.accent
            warmth: IrisStyle.secondaryAccent
            centre: Qt.point(0.5, 0.46)
            reach: 0.92
            awake: card.hot || card.chosen
            motion: IrisStyle.motionEnabled
        }
    }
}
