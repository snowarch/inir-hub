import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// A widget's picture as a cover: whole, on a calm cut of the wallpaper it lives on; its glyph while it has no picture.
ClippingRectangle {
    id: root

    property string source: ""
    property string glyph: "widgets"
    // The picture's room inside the cover.
    property real inset: Math.round(root.width * 0.1)

    radius: IrisStyle.radiusChip
    color: IrisStyle.posterGround

    IrisImage {
        width: Math.max(root.width, Math.round(root.width * 3))
        height: Math.max(root.height, Math.round(root.height * 3))
        x: -Math.round(root.width * 0.3)
        y: -Math.round(root.height * 0.3)
        source: Wallpapers.stillUrlFor(String(Wallpapers.effectiveWallpaperPath || ""))
        decodeWidth: 480 // iris-literal: the decode the gallery's tiles share
        decodeHeight: 0
    }
    IrisImage {
        id: shot
        anchors.fill: parent
        anchors.margins: root.inset
        source: root.source
        fillMode: Image.PreserveAspectFit
        decodeWidth: root.width * 2
        decodeHeight: root.height * 2
        visible: root.source.length > 0 && shot.painted
    }
    MaterialSymbol {
        anchors.centerIn: parent
        visible: !shot.visible
        text: root.glyph
        fill: 1
        iconSize: Math.round(root.width * 0.5)
        color: IrisStyle.onMedia
    }
}
