import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.modules.iris.style
import qs.modules.iris.album.kit

// What a widget of Album stands on: a card of the page's colour with the picture's light falling from its head, off the
// wallpaper by its own soft shadow. No glass, no line round it.
Item {
    id: root

    property var tone: IrisTone.now
    property real radius: 24
    property real light: 1
    default property alias content: sheet.data

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: Math.round(34 * IrisStyle.density)
        offset: Qt.vector2d(0, Math.round(10 * IrisStyle.density))
        color: Qt.alpha(root.tone.shadow, root.tone.light ? 0.16 : 0.42) // iris-literal: a card's lift, lighter by day
    }
    ClippingRectangle {
        id: sheet
        anchors.fill: parent
        radius: root.radius
        color: root.tone.light ? root.tone.card : Qt.tint(root.tone.ground, Qt.alpha(root.tone.card, 0.5)) // iris-literal: a pane's step off the black
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(420); easing.type: Easing.InOutQuad } }
        AlbumGlow {
            anchors.fill: parent
            lead: root.tone.glow
            second: root.tone.glow2
            reach: 1.35
            strength: (root.tone.light ? 0.2 : 0.26) * root.light // iris-literal: a wash by day, a lamp at night
        }
    }
}
