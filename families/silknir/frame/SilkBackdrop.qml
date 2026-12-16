pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// Lightweight Niri overview backdrop for SiLKNiR (zero MultiEffect/blur/shaders for Intel N100).
// Uses the compositor's `quickshell:iiBackdrop` namespace on WlrLayer.Background so Niri's
// `place-within-backdrop` rule paints the active wallpaper behind the overview instead of flat grey.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: bdWindow
        required property ShellScreen modelData

        readonly property string monitorName: WallpaperListener.getMonitorName(bdWindow.modelData)
        readonly property string configuredPath: {
            const pBd = Wallpapers.currentWallpaperPathForTarget("backdrop", bdWindow.monitorName)
            if (pBd && pBd.length > 0) return pBd
            const cfgBd = Config.options?.background?.backdrop?.wallpaperPath ?? ""
            if (cfgBd.length > 0) return cfgBd
            const perMon = WallpaperListener.multiMonitorEnabled
                ? (WallpaperListener.effectivePerMonitor[bdWindow.monitorName]?.path ?? "")
                : ""
            if (perMon.length > 0) return perMon
            return Wallpapers.currentMainWallpaperPath(bdWindow.monitorName)
        }
        readonly property string rawPath: Wallpapers.internalPreviewFor(bdWindow.monitorName, bdWindow.configuredPath)
        readonly property string backdropUrl: bdWindow.rawPath.length > 0 ? Wallpapers.stillUrlFor(bdWindow.rawPath) : ""

        screen: bdWindow.modelData
        visible: SilkState.worn && (CompositorService.niriNative || CompositorService.isUmbriel) && SilkConfig.backdropEnabled
        color: SilkStyle.colorVoid
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:iiBackdrop"
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        mask: Region {}

        Image {
            anchors.fill: parent
            source: bdWindow.backdropUrl
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: status === Image.Ready
        }

        // Subtle dark-glass veil over the overview backdrop (zero blur cost)
        Rectangle {
            anchors.fill: parent
            color: SilkStyle.colorVoid
            opacity: SilkConfig.backdropScrimOpacity / 100.0
        }

        // Full Silk perimeter frame & filigree in Niri overview (matches SilkFrame margins exactly;
        // loaded lazily only while NiriService.inOverview && frameMode !== "hidden" for zero idle cost).
        Loader {
            anchors.fill: parent
            active: bdWindow.visible && NiriService.inOverview && SilkConfig.frameMode !== "hidden"

            sourceComponent: Item {
                id: ovFrame
                anchors.fill: parent
                opacity: ovMotion.cardOpacity

                SilkPanelMotion {
                    id: ovMotion
                    open: NiriService.inOverview
                    direction: "center"
                    distanceScale: 0.45
                    animateOnMount: true
                }

                transform: Scale {
                    origin.x: ovFrame.width / 2
                    origin.y: ovFrame.height / 2
                    xScale: ovMotion.scaleX
                    yScale: ovMotion.scaleY
                }

                SilkFrameBorder {
                    id: ovThreadBorder
                    visible: SilkConfig.frameShowBorder
                    anchors {
                        fill: parent
                        topMargin: SilkStyle.frameMarginVertical
                        bottomMargin: SilkStyle.frameMarginVertical
                        leftMargin: SilkStyle.frameMarginHorizontal
                        rightMargin: SilkStyle.frameMarginHorizontal
                    }
                    strokeColor: SilkStyle.colorPanelBorder
                    haloColor: SilkStyle.colorHaloIdle
                    haloEnabled: ovFrame.visible && SilkConfig.frameShowBorder && SilkConfig.haloEffective
                    showCorners: SilkConfig.frameShowCorners
                    opacity: 0.88
                }

                SilkCrest {
                    anchors.horizontalCenter: ovThreadBorder.horizontalCenter
                    anchors.verticalCenter: ovThreadBorder.top
                    visible: ovFrame.visible && SilkConfig.frameShowCrest
                    opacity: SilkStyle.ornamentOpacity
                    strokeColor: SilkStyle.colorSilk
                }

                SilkCorner {
                    anchors.top: ovThreadBorder.top
                    anchors.topMargin: -16
                    anchors.left: ovThreadBorder.left
                    anchors.leftMargin: -16
                    visible: ovFrame.visible && SilkConfig.frameShowCorners
                    showEndArrows: !SilkConfig.frameShowBorder
                    opacity: SilkStyle.ornamentOpacity
                    strokeColor: SilkStyle.colorSilk
                }

                SilkCorner {
                    anchors.bottom: ovThreadBorder.bottom
                    anchors.bottomMargin: -16
                    anchors.right: ovThreadBorder.right
                    anchors.rightMargin: -16
                    flipped: true
                    visible: ovFrame.visible && SilkConfig.frameShowCorners
                    showEndArrows: !SilkConfig.frameShowBorder
                    opacity: SilkStyle.ornamentOpacity
                    strokeColor: SilkStyle.colorSilk
                }
            }
        }
    }
}
