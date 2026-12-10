pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.arawato.style

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bgWindow
        required property ShellScreen modelData

        readonly property string _monitorName: WallpaperListener.getMonitorName(bgWindow.modelData)
        readonly property var _perMonitorData: WallpaperListener.multiMonitorEnabled
            ? (WallpaperListener.effectivePerMonitor[_monitorName] ?? { path: "" })
            : ({ path: "" })
        readonly property string configuredPath: WallpaperListener.multiMonitorEnabled && _perMonitorData.path
            ? _perMonitorData.path
            : Wallpapers.currentMainWallpaperPath(_monitorName)
        readonly property string wallpaperSourceRaw: Wallpapers.internalPreviewFor(_monitorName, configuredPath)
        readonly property string wallpaperStill: Wallpapers.stillPathFor(wallpaperSourceRaw)
        readonly property bool isVideo: Wallpapers.isVideoFile(wallpaperSourceRaw)
        readonly property bool isGif: wallpaperSourceRaw.toLowerCase().endsWith(".gif")
        readonly property bool motion: (Config.options?.background?.enableAnimation ?? true)
            && !GlobalStates.screenLocked
            && !Appearance._gameModeActive
            && !Wallpapers.batteryPauseActive
            && Wallpapers.videoMotionAllowedOn(_monitorName)
        readonly property bool transitions: Config.options?.background?.transition?.enable ?? true

        screen: modelData
        color: ArawatoStyle.carbon
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:arawato-background"
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Item { id: emptyMask; width: 0; height: 0 }
        mask: Region { item: widgetsLayer.visible ? widgetsLayer : emptyMask }

        Image {
            anchors.fill: parent
            source: bgWindow.wallpaperStill
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: status === Image.Ready && !(bgWindow.isVideo && videoPlayer.opacity === 1)
        }

        AnimatedImage {
            anchors.fill: parent
            visible: bgWindow.isGif && status === AnimatedImage.Ready
            source: bgWindow.isGif ? Wallpapers.stillUrlFor(bgWindow.wallpaperSourceRaw) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            playing: visible && bgWindow.motion
        }

        VideoCrossfader {
            id: videoPlayer
            anchors.fill: parent
            visible: opacity > 0
            opacity: videoPlayer.presents ? 1 : 0
            Behavior on opacity {
                enabled: ArawatoStyle.animationsEnabled
                NumberAnimation { duration: ArawatoStyle.fastDuration; easing.type: Easing.OutCubic }
            }
            source: bgWindow.isVideo ? bgWindow.wallpaperSourceRaw : ""
            linger: (bgWindow.transitions ? (Config.options?.background?.transition?.duration ?? 800) : 0) + 450
            fillMode: Wallpapers.videoFillFor(Wallpapers.fillMode)
            enableTransitions: bgWindow.transitions
            transitionBaseDuration: Config.options?.background?.transition?.duration ?? 800
            shouldPlay: bgWindow.motion
        }

        // Atenuado plano sin shaders para legibilidad TUI
        Rectangle {
            anchors.fill: parent
            visible: ArawatoStyle.cfg?.background?.dimWallpaper ?? true
            color: ArawatoStyle.carbon
            opacity: Math.max(0.0, Math.min(0.95, ArawatoStyle.cfg?.background?.dimOpacity ?? 0.45))
        }

        // C3: Widgets opcionales de escritorio (reloj, clima, vinilo y espectro)
        ArawatoWidgetsLayer {
            id: widgetsLayer
        }
    }
}
