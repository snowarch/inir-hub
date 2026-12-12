pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.services
import qs.modules.iris.components
import qs.modules.iris.prism.core

Item {
    id: root
    property string wallpaperPath: ""
    property url source: ""
    property real decodeWidth: Math.max(1, width * 1.5)
    property point pointer: Qt.point(0.5, 0.5)
    property bool responding: false
    readonly property bool allowed: visible && PrismTheme.motion && Appearance.effectsEnabled
        && (Config.options?.appearance?.imageDust ?? true) && sourceImage.painted
    property real presence: allowed && responding ? 1 : 0
    readonly property bool engaged: allowed && presence > 0.001
    objectName: "prism-editorial-artwork"

    Behavior on presence {
        enabled: root.allowed
        NumberAnimation {
            duration: PrismTheme.ms(root.responding ? 170 : 350)
            easing.type: Easing.OutCubic
        }
    }

    IrisImage {
        id: sourceImage
        anchors.fill: parent
        source: root.wallpaperPath.length > 0 ? Wallpapers.stillUrlFor(root.wallpaperPath) : root.source
        decodeWidth: root.decodeWidth
        decodeHeight: Math.max(1, root.height * 1.5)
        onStatusChanged: {
            if (status === Image.Error && root.wallpaperPath.length > 0)
                Wallpapers.pictureUnreadable(Wallpapers.stillPathFor(root.wallpaperPath))
        }
    }

    Loader {
        anchors.fill: parent
        active: root.engaged
        sourceComponent: Item {
            ShaderEffectSource {
                id: sampled
                anchors.fill: parent
                visible: false
                sourceItem: sourceImage
                mipmap: true
                live: true
            }

            ShaderEffect {
                anchors.fill: parent
                objectName: "prism-editorial-dissolve"
                supportsAtlasTextures: false
                readonly property Item picture: sampled
                readonly property vector4d geometry: Qt.vector4d(width, height, 1, 1)
                readonly property vector4d interaction: Qt.vector4d(root.pointer.x, root.pointer.y, root.presence,
                    Math.min(PrismTheme.dp(155), Math.max(PrismTheme.dp(46), Math.min(width, height) * 0.46)))
                fragmentShader: Qt.resolvedUrl("PrismEditorialImage.frag.qsb")
            }
        }
    }
}
