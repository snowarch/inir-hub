pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.iris.components
import qs.modules.iris.prism.core

// Keep the original image visible throughout the interaction. The shader
// paints only a local, translucent change over its existing texture.
Item {
    id: root
    property string wallpaperPath: ""
    property url source: ""
    property Item textureSource: null
    property bool active: true
    property bool overlayOnly: false
    property bool mipmap: true
    property int fillMode: Image.PreserveAspectCrop
    property real decodeWidth: Math.max(1, width * 1.5)
    property real decodeHeight: Math.max(1, height * 1.5)
    readonly property var sampledTexture: textureSource ?? picture
    readonly property bool ready: textureSource ? Boolean(textureSource.painted ?? true) : picture.painted
    readonly property bool allowed: active && visible && PrismTheme.motion && Appearance.effectsEnabled && ready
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

    IrisImage {
        id: picture
        anchors.fill: parent
        source: root.textureSource ? "" : root.wallpaperPath.length > 0 ? Wallpapers.stillUrlFor(root.wallpaperPath) : root.source
        decodeWidth: root.decodeWidth
        decodeHeight: root.decodeHeight
        fillMode: root.fillMode
        mipmap: root.mipmap
        visible: !root.overlayOnly && root.textureSource === null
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
            readonly property var picture: root.sampledTexture
            readonly property vector4d geometry: Qt.vector4d(width, height,
                width / Math.max(width, root.sampledTexture.paintedWidth ?? width, 1),
                height / Math.max(height, root.sampledTexture.paintedHeight ?? height, 1))
            readonly property vector4d interaction: Qt.vector4d(root.pointer.x, root.pointer.y,
                root.presence, Math.min(PrismTheme.dp(140), Math.max(PrismTheme.dp(42), Math.min(width, height) * .42)))
            fragmentShader: Qt.resolvedUrl("PrismEditorialImage.frag.qsb")
        }
    }
    readonly property alias imageTexture: picture
}
