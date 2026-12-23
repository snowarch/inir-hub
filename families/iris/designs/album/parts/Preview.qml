import QtQuick
import qs.modules.iris.style

// Album's picture in Settings: a cover melting down into a page of its own colour, the song's name on it, the line that
// plays and one solid key. In its own pigments whatever Design is on.
Rectangle {
    id: root
    readonly property real u: height / 100
    readonly property color page: "#5b2f45" // iris-literal: the drawn cover's page
    readonly property color ink: "#fdf1f4" // iris-literal: its ink
    color: root.page
    clip: true
    Rectangle {
        width: parent.width
        height: 66 * root.u
        gradient: Gradient {
            GradientStop { position: 0; color: "#f3a26b" }    // iris-literal: a dusk, the drawn cover's own
            GradientStop { position: 0.45; color: "#d9607c" } // iris-literal: a dusk, the drawn cover's own
            GradientStop { position: 1; color: root.page }
        }
        Rectangle {
            x: parent.width * 0.62; y: 15 * root.u
            width: 24 * root.u; height: width; radius: width / 2
            color: "#ffe2b8" // iris-literal: the cover's sun
        }
    }
    Text {
        x: 9 * root.u; y: 55 * root.u
        text: "Album"; color: root.ink; font.family: IrisStyle.fontTitle; font.weight: Font.Bold; font.pixelSize: 14 * root.u
    }
    Rectangle {
        x: 9 * root.u; y: 78 * root.u
        width: root.width - 60 * root.u; height: 2.4 * root.u; radius: height / 2
        color: Qt.alpha(root.ink, 0.22)
        Rectangle { width: parent.width * 0.4; height: parent.height; radius: height / 2; color: root.ink }
    }
    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 9 * root.u
        y: 71 * root.u; width: 34 * root.u; height: 15 * root.u; radius: 4.5 * root.u
        color: root.ink
        Rectangle { anchors.centerIn: parent; width: 14 * root.u; height: 2.6 * root.u; radius: height / 2; color: root.page }
    }
}
