pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.prism.core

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
    property point pointer: Qt.point(0.5, 0.5)
    property bool responding: false
    property real chroma: 1
    objectName: "prism-editorial-artwork"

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

    ImageDust {
        anchors.fill: parent
        source: root.textureSource ?? picture
        active: root.active
        motion: PrismTheme.motion
        pointer: root.pointer
        responding: root.responding
        chroma: root.chroma
        reach: Math.min(PrismTheme.dp(140), Math.max(PrismTheme.dp(42), Math.min(root.width, root.height) * 0.42))
    }
}
