pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.waffle.looks

Item {
    id: root
    property Item contentItem
    property real radius: Lattice.radiusPanel
    property alias border: borderRect
    property alias borderColor: borderRect.border.color
    property alias borderWidth: borderRect.border.width
    property bool followWindow: true
    property real screenX: 0
    property real screenY: 0
    property real screenWidth: Quickshell.screens[0]?.width ?? 1920
    property real screenHeight: Quickshell.screens[0]?.height ?? 1080
    property bool nativeBackdrop: false
    readonly property bool glassActive: Lattice.glass
    readonly property bool nativeBlur: nativeBackdrop && Lattice.blurs
    readonly property SurfaceBlurRegion blurRegion: SurfaceBlurRegion {
        plate: borderRect
        active: root.nativeBlur && root.visible
    }

    implicitWidth: (contentItem?.implicitWidth ?? 0) + 2
    implicitHeight: (contentItem?.implicitHeight ?? 0) + 2

    WRectangularShadow {
        target: borderRect
        visible: root.visible && Looks.effectsEnabled
    }

    Rectangle {
        id: borderRect
        anchors.fill: parent
        radius: Math.min(root.radius, width / 2, height / 2)
        color: root.glassActive ? "transparent" : root.nativeBlur ? Lattice.flyout : Lattice.neutral(Lattice.dark ? 0.16 : 0.975, 1)
        border.width: 1
        border.color: Lattice.strokeSurface

        GlassBackground {
            liquid: Lattice.liquid
            forceNeutralMaterial: !Lattice.inheritedGlass
            anchors.fill: parent
            visible: root.visible && root.glassActive
            radius: parent.radius
            compositorBacked: root.nativeBlur
            forceBackdrop: !root.nativeBlur && Lattice.backdrop !== "off"
            wallpaperBackdropEnabled: Lattice.backdrop !== "off"
            fallbackColor: Lattice.neutral(Lattice.dark ? 0.16 : 0.975, 1)
            overlayColor: Lattice.neutral(Lattice.dark ? 0.14 : 0.96, 1)
            auroraTransparency: Lattice.veilStrength
            followWindow: root.followWindow
            screenX: root.screenX
            screenY: root.screenY
            screenWidth: root.screenWidth
            screenHeight: root.screenHeight
        }
        Item {
            id: body
            anchors.fill: parent
            anchors.margins: borderRect.border.width
            children: root.contentItem ? [root.contentItem] : []
            Binding { target: root.contentItem; property: "width"; value: body.width; when: root.contentItem !== null }
            Binding { target: root.contentItem; property: "height"; value: body.height; when: root.contentItem !== null }
        }
    }
}
