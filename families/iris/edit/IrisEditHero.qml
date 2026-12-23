import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// The picture that opens a page of controls: the part of the desktop the subject lives on, drawn close, with the subject
// itself on it as it looks now (a widget's picture), or its glyph lit on the wallpaper.
Item {
    id: root

    property var widget: null
    property string picture: ""
    property string glyph: "widgets"
    // Where on the desktop it looks, 0..1 (a widget's own place wins).
    property point at: Qt.point(0.5, 0.5)
    property real screenWidth: 1920
    property real screenHeight: 1080
    readonly property real d: IrisStyle.density

    // The scale that seats the widget between the page's two corner keys, never larger than it is.
    readonly property real ww: Math.max(1, root.widget?.width ?? 1)
    readonly property real wh: Math.max(1, root.widget?.height ?? 1)
    readonly property real k: root.widget ? Math.min(1, (root.width - 104 * root.d) / root.ww, root.height * 0.62 / root.wh) : 0.5
    readonly property real middle: Math.round(root.height * 0.44)
    readonly property real backScale: Math.max(root.k, root.width / root.screenWidth, root.height / root.screenHeight)
    readonly property point eye: root.widget
        ? Qt.point((root.widget.x + root.ww / 2) * root.backScale, (root.widget.y + root.wh / 2) * root.backScale)
        : Qt.point(root.at.x * back.width, root.at.y * back.height)
    clip: true

    IrisImage {
        id: back
        width: Math.round(root.screenWidth * root.backScale)
        height: Math.round(root.screenHeight * root.backScale)
        x: Math.round(Math.max(root.width - width, Math.min(0, root.width / 2 - root.eye.x)))
        y: Math.round(Math.max(root.height - height, Math.min(0, root.middle - root.eye.y)))
        source: Wallpapers.stillUrlFor(String(Wallpapers.internalPreviewPath || Wallpapers.effectiveWallpaperPath || ""))
        decodeWidth: 1280 // iris-literal: one decode for every page
        decodeHeight: 0
    }
    IrisImage {
        id: shot
        visible: root.widget !== null && root.picture.length > 0 && shot.painted
        width: Math.round(root.ww * root.k)
        height: Math.round(root.wh * root.k)
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.middle - height / 2)
        source: root.picture
        fillMode: Image.PreserveAspectFit
        decodeWidth: root.ww
        decodeHeight: root.wh
    }
    Rectangle {
        anchors.fill: parent
        visible: !shot.visible
        color: ColorUtils.applyAlpha(IrisStyle.posterGround, 0.28) // iris-literal: a glyph's shade over a picture
    }
    MaterialSymbol {
        visible: !shot.visible
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.middle - height / 2)
        text: root.glyph
        fill: 1
        iconSize: Math.round(64 * root.d)
        color: IrisStyle.onMedia
    }
}
