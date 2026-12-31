import QtQuick
import qs.services

// The veil under the lock's white words: a soft one everywhere, and as much more as this wallpaper asks where it is pale.
Rectangle {
    id: root
    required property string wallpaper
    function wash(from: real, to: real): real {
        const seen = Lume.readFrom(WallpaperLuma.imagePath(root.wallpaper), root.Screen.name,
            root.width * 0.2, root.height * from, root.width * 0.6, root.height * (to - from))
        return seen ? Lume.veil(seen.level, seen.spread, 0.5, "black", "white", 5, 0, 0.75, undefined) : 0
    }
    readonly property real head: Math.max(0.24, root.wash(0, 0.33))
    readonly property real middle: Math.max(0.14, root.wash(0.33, 0.66))
    readonly property real foot: Math.max(0.34, root.wash(0.66, 1))
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(0, 0, 0, root.head) }
        GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, Math.max(0.173, root.head > 0.24 ? root.head : 0)) }
        GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, root.middle) }
        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, root.foot) }
    }
}
