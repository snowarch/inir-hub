import QtQuick
import Quickshell.Widgets
import qs.modules.common.functions
import qs.modules.iris.style
import qs.modules.iris.album.kit
import qs.modules.iris.prism.core

// The page's air: the picture it takes its colour from, folded into light across its top and gone into the page before the
// rows begin. No shape of the picture is left to read words over. It leaves with the scroll, so a long page is read on its
// own ground.
ClippingRectangle {
    id: root
    property real scrolled: 0
    // How much of the panel the air reaches down.
    property real reach: PrismTheme.dp(300)
    // A page with a cover of its own only takes the picture's light.
    property bool quiet: false
    color: IrisTone.ground
    contentInsideBorder: true

    readonly property real shown: Math.max(0, 1 - root.scrolled / Math.max(1, root.reach * 0.8))
    Item {
        width: root.width
        height: root.reach
        visible: root.shown > 0 && root.reach > 0
        opacity: root.shown * (root.quiet ? 0.7 : 1)
        y: -Math.min(root.reach, root.scrolled) * 0.4
        AlbumMesh {
            anchors.fill: parent
            source: IrisTone.art
            page: IrisTone.ground
            strength: 0.9
        }
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: -1
            gradient: Gradient {
                GradientStop { position: 0; color: ColorUtils.applyAlpha(IrisTone.ground, 0.3) } // iris-literal: the air melts into the page
                GradientStop { position: 0.5; color: ColorUtils.applyAlpha(IrisTone.ground, 0.66) } // iris-literal: the air melts into the page
                GradientStop { position: 1; color: IrisTone.ground }
            }
        }
    }
}
