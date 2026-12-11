pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.prism.core

// The actual LiquidGlass material, using the photograph's existing mipmapped
// texture and exact crop. No capture, separate blur or duplicated lens shader.
Item {
    id: root
    required property PrismEditorialImage artwork
    default property alias content: contentLayer.data
    readonly property real corner: Math.min(height*.5,PrismTheme.cardRadius-PrismTheme.dp(5))
    readonly property bool lensed: visible && artwork.ready && PrismTheme.wantsGlass &&
        (IrisStyle.liquidGlass || IrisStyle.rinLiquid) && Appearance.effectsEnabled

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: PrismTheme.spotScrim
        visible: !root.lensed
    }
    Loader {
        anchors.fill: parent
        active: root.lensed
        sourceComponent: LiquidGlass {
            radius: root.corner
            backdrop: root.artwork.texture
            screenWidth: root.artwork.coverWidth
            screenHeight: root.artwork.coverHeight
            screenX: root.x + (root.artwork.coverWidth-root.artwork.width)*.5
            screenY: root.y + (root.artwork.coverHeight-root.artwork.height)*.5
            tint: PrismTheme.night
            light: false
            readable: true
            // The small rail has its own optical thickness; retain the user's
            // global tint, dispersion and refraction index.
            bevel: Math.min(LiquidStyle.bevel,height*.45)
            depth: Math.min(LiquidStyle.depth,height*.80)
            blur: Math.min(LiquidStyle.blur,PrismTheme.dp(16))
            tintOpacity: Math.max(.44,LiquidStyle.tint)
        }
    }
    Item { id: contentLayer; anchors.fill: parent }
}
