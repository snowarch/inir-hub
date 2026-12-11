pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.iris.prism.core

// Keep the original image visible throughout the interaction. The shader
// paints only a local, translucent change over its existing texture.
Item {
    id: root
    property string wallpaperPath: ""
    property int decodeWidth: Math.max(1, Math.round(width * 1.5))
    readonly property bool ready: picture.status === Image.Ready
    readonly property bool allowed: visible && PrismTheme.motion && Appearance.effectsEnabled && ready
    property point pointer: Qt.point(.5, .5)
    property bool responding: false
    property real presence: allowed && responding ? 1 : 0
    readonly property bool engaged: allowed && presence > .001
    objectName: "prism-editorial-artwork"

    Behavior on presence {
        enabled: root.allowed
        NumberAnimation {
            duration: PrismTheme.ms(root.responding ? 170 : 350)
            easing.type: Easing.OutCubic
        }
    }

    Image {
        id: picture
        anchors.fill: parent
        source: Wallpapers.stillUrlFor(root.wallpaperPath)
        sourceSize.width: root.decodeWidth
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        mipmap: true
        onStatusChanged: {
            if (status === Image.Error && root.wallpaperPath.length > 0)
                Wallpapers.pictureUnreadable(Wallpapers.stillPathFor(root.wallpaperPath))
        }
    }

    Loader {
        anchors.fill: parent
        active: root.engaged
        sourceComponent: ShaderEffect {
            objectName: "prism-editorial-dissolve"
            // Use the same standalone texture sampling convention as LiquidGlass.
            supportsAtlasTextures: false
            readonly property var picture: root.imageTexture
            readonly property vector4d geometry: Qt.vector4d(width, height,
                width / Math.max(width, root.imageTexture.paintedWidth, 1),
                height / Math.max(height, root.imageTexture.paintedHeight, 1))
            readonly property vector4d interaction: Qt.vector4d(root.pointer.x, root.pointer.y,
                root.presence, Math.min(PrismTheme.dp(180), Math.max(PrismTheme.dp(42), Math.min(width, height) * .68)))
            fragmentShader: Qt.resolvedUrl("PrismEditorialImage.frag.qsb")
        }
    }
    readonly property alias imageTexture: picture
}
