import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.modules.iris.style

// What a widget of Album stands on: one flat sheet, black by night and white by day, with a hair of light at its edge and
// a close shadow. Its colour is only in what is drawn on it.
Item {
    id: root

    property var tone: IrisTone.now
    property real radius: 24
    default property alias content: sheet.data

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: Math.round(24 * IrisStyle.density)
        offset: Qt.vector2d(0, Math.round(6 * IrisStyle.density))
        color: Qt.alpha(root.tone.shadow, root.tone.light ? 0.14 : 0.36) // iris-literal: a card's lift, lighter by day
    }
    ClippingRectangle {
        id: sheet
        anchors.fill: parent
        radius: root.radius
        color: root.tone.light ? root.tone.card : root.tone.ground
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(420); easing.type: Easing.InOutQuad } }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(root.tone.ink, root.tone.light ? 0.07 : 0.1) // iris-literal: where a black card ends on a black picture
    }
}
