pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: bdWindow
        required property ShellScreen modelData

        readonly property string _monitorName: WallpaperListener.getMonitorName(bdWindow.modelData)
        readonly property string configuredBackdropPath: {
            const pBd = Wallpapers.currentWallpaperPathForTarget("backdrop", _monitorName)
            if (pBd && pBd.length > 0) return pBd
            const cfgBd = Config.options?.background?.backdrop?.wallpaperPath ?? ""
            if (cfgBd.length > 0) return cfgBd
            const perMon = WallpaperListener.multiMonitorEnabled
                ? (WallpaperListener.effectivePerMonitor[_monitorName]?.path ?? "")
                : ""
            if (perMon.length > 0) return perMon
            return Wallpapers.currentMainWallpaperPath(_monitorName)
        }
        readonly property string backdropRaw: Wallpapers.internalPreviewFor(_monitorName, configuredBackdropPath)
        readonly property string backdropStill: Wallpapers.stillPathFor(backdropRaw)

        screen: modelData
        visible: CompositorService.niriNative && (ArawatoStyle.cfg?.background?.backdropEnable ?? true)
        color: ArawatoStyle.carbon
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:iiBackdrop"
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors { top: true; bottom: true; left: true; right: true }
        mask: Region {}

        Image {
            anchors.fill: parent
            source: bdWindow.backdropStill
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: status === Image.Ready
        }

        Rectangle {
            anchors.fill: parent
            color: ArawatoStyle.carbon
            opacity: Math.max(0.1, Math.min(0.85, ArawatoStyle.cfg?.background?.backdropDim ?? 0.45))
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 10
            color: "transparent"
            border.width: 1
            border.color: ArawatoStyle.dim
        }
    }
}
