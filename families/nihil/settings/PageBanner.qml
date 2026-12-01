pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.nihil.style

ClippingRectangle {
    id: root

    property string glyph: "tune"
    property string title: ""
    property string summary: ""
    property string pageId: ""
    property real reserve: 0

    radius: NihilStyle.r(26)
    color: NihilStyle.surface
    readonly property bool detailed: width >= NihilStyle.s(540)
    readonly property real artWidth: detailed ? Math.min(width * 0.37, NihilStyle.s(260)) : 0

    Image {
        anchors.fill: parent
        source: Wallpapers.effectiveWallpaperUrl
        asynchronous: true
        retainWhileLoading: true
        sourceSize.width: Math.max(1, Math.ceil(root.width * 1.5))
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(NihilStyle.pictureShade, 0.96) }
            GradientStop { position: 0.55; color: Qt.alpha(NihilStyle.pictureShade, 0.84) }
            GradientStop { position: 1; color: Qt.alpha(NihilStyle.pictureShade, 0.46) }
        }
    }

    BannerScene {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: NihilStyle.s(16)
        anchors.bottomMargin: NihilStyle.s(12)
        width: root.artWidth
        height: Math.max(0, Math.min(root.height - NihilStyle.s(60), NihilStyle.s(104)))
        visible: root.detailed
        pageId: root.pageId
        glyph: root.glyph
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: NihilStyle.s(24)
        anchors.right: parent.right
        anchors.rightMargin: Math.max(root.reserve + NihilStyle.s(12), root.artWidth + NihilStyle.s(28))
        anchors.verticalCenter: parent.verticalCenter
        spacing: NihilStyle.s(5)

        NIcon {
            text: root.glyph
            size: NihilStyle.s(21)
            color: NihilStyle.highlightTint
        }
        NDisplay {
            width: parent.width
            text: root.title
            size: NihilStyle.s(31)
            color: NihilStyle.pictureInk
            font.weight: Font.DemiBold
        }
        NText {
            width: parent.width
            text: root.summary
            wrapMode: Text.Wrap
            maximumLineCount: 2
            font.pixelSize: NihilStyle.textSmall
            color: Qt.alpha(NihilStyle.pictureInk, 0.75)
        }
    }
}
