import QtQuick
import qs.modules.iris.style

// The way Home, wherever one stands (the Dock, the bar): the one solid key among the apps, the page's ink with the glyph
// cut out of it, as a page of Music has one key that plays.
Rectangle {
    id: root
    property bool lit: false
    readonly property color ink: IrisTone.solidInk
    readonly property real corner: Math.round(root.width * 0.27) // iris-literal: an app icon's corner
    radius: root.corner
    color: root.lit ? Qt.tint(IrisTone.solid, Qt.alpha(IrisTone.solidInk, 0.16)) : IrisTone.solid // iris-literal: under the hand
    Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
}
