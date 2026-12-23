import QtQuick
import Quickshell.Widgets
import qs.modules.common.functions
import qs.modules.iris.style
import qs.modules.iris.prism.core

// The panel's cover: the picture the page takes its colour from, across its top, gone into the page before the words
// begin. It leaves with the scroll, so a long page is read on its own ground.
ClippingRectangle {
    id: root
    property real scrolled: 0
    // How much of the panel the picture reaches down.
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
        Behavior on height { NumberAnimation { duration: PrismTheme.ms(360); easing.type: Easing.OutCubic } }
        y: -Math.min(root.reach, root.scrolled) * 0.4
        Image {
            id: art
            anchors.fill: parent
            source: IrisTone.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
            sourceSize: Qt.size(1200, 0)
            opacity: status === Image.Ready ? root.shown * (root.quiet ? 0.5 : 1) : 0
            Behavior on opacity { enabled: root.shown === 1; NumberAnimation { duration: PrismTheme.ms(420); easing.type: Easing.OutCubic } }
        }
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: -1
            gradient: Gradient {
                GradientStop { position: 0; color: ColorUtils.applyAlpha(IrisTone.ground, 0.28) } // iris-literal: the cover melts into the page
                GradientStop { position: 0.45; color: ColorUtils.applyAlpha(IrisTone.ground, 0.66) } // iris-literal: the cover melts into the page
                GradientStop { position: 0.8; color: ColorUtils.applyAlpha(IrisTone.ground, 0.95) } // iris-literal: the cover melts into the page
                GradientStop { position: 1; color: IrisTone.ground }
            }
        }
    }
}
