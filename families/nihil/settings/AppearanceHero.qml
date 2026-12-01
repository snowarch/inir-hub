pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.nihil.style

// The head of Appearance: the wallpaper the glass stands on, and the accents to choose from over it.
ClippingRectangle {
    id: root

    required property var host

    height: NihilStyle.s(220)
    radius: NihilStyle.r(26)
    color: NihilStyle.inset

    Image {
        anchors.fill: parent
        source: Wallpapers.effectiveWallpaperUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
        sourceSize.width: Math.max(1, Math.ceil(root.width * 1.5))
    }
    // The words stay readable over any picture.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(NihilStyle.pictureShade, 0.8) }
            GradientStop { position: 0.62; color: Qt.alpha(NihilStyle.pictureShade, 0) }
        }
    }

    Column {
        x: NihilStyle.s(24)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: NihilStyle.s(20)
        spacing: NihilStyle.s(12)

        NText {
            text: Translation.tr("Accent")
            font.pixelSize: NihilStyle.textBody
            font.weight: Font.Medium
            color: NihilStyle.pictureInk
        }
        AccentSwatches {
            host: root.host
        }
    }
}
