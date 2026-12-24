import QtQuick
import qs.modules.iris.style
import qs.modules.iris.components

// The way Home, wherever one stands (the Dock, the bar): the desktop's own picture as a small cover, with the light taken
// down so a white glyph reads on any of them.
Item {
    id: root
    property bool lit: false
    readonly property real corner: Math.round(root.width * 0.27) // iris-literal: an app icon's corner
    Rectangle { anchors.fill: parent; radius: root.corner; color: IrisTone.voice }
    IrisArtwork {
        anchors.fill: parent
        visible: root.width > 1 && source.length > 0
        source: IrisTone.wallpaper
        radius: root.corner
        decodeSize: 128
    }
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: Qt.alpha("black", root.lit ? 0.2 : 0.34) // iris-literal: over a picture, whatever the page
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }
}
