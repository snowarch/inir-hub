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

        QtObject {
            id: desktopProxy
            readonly property var screen: bgWindow.modelData
            readonly property string screenName: bgWindow._monitorName
            readonly property var desktopFreeWorkArea: ShellLayoutController.desktopWorkArea(
                bgWindow._monitorName, bgWindow.width, bgWindow.height)
            readonly property var desktopItemsWorkArea: ShellLayoutController.desktopZoneWorkArea(
                bgWindow._monitorName, bgWindow.width, bgWindow.height)
            readonly property var wallpaperLayer: null
            readonly property int wallpaperLayerRevision: 0
            readonly property int wallpaperLayerFrame: 0
            readonly property bool wallpaperLayerAnimating: false
            readonly property bool covered: false
            readonly property var ownOptions: null
            readonly property var deskOptions: Config.options?.background ?? ({})
        }

        Item {
            id: desktopHitArea
            anchors.fill: parent

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        if (!(ArawatoStyle.cfg?.background?.desktopMenu ?? true)) return
                        desktopMenu.menuX = mouse.x
                        desktopMenu.menuY = mouse.y
                        desktopMenu.open = true
                    } else if (desktopMenu.open) {
                        desktopMenu.open = false
                    }
                }
            }
        }

        mask: Region { item: desktopHitArea }

        Image {
            id: staticWallpaperImg
            anchors.fill: parent
            source: bgWindow.wallpaperStill
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: status === Image.Ready && (!bgWindow.isVideo || videoPlayer.opacity < 0.99)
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

        // Efecto opcional 1: Atenuado extra de enfoque al abrir Overview o Selector (cero shaders GPU)
        Rectangle {
            anchors.fill: parent
            visible: ArawatoStyle.backdropBlurEnabled && (GlobalStates.overviewOpen || GlobalStates.wallpaperSelectorOpen)
            color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.32)
        }

        // Efecto opcional 2: Scanlines TUI (se pinta una vez por cambio de tamaño)
        Canvas {
            id: scanlineCanvas
            anchors.fill: parent
            visible: ArawatoStyle.scanlinesEnabled
            opacity: 0.14
            onWidthChanged: if (visible) requestPaint()
            onHeightChanged: if (visible) requestPaint()
            onVisibleChanged: if (visible) requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.fillStyle = "#000000" // literal: arawato background token
                for (let y = 0; y < height; y += 3) {
                    ctx.fillRect(0, y, width, 1)
                }
            }
        }

        // Efecto opcional 3: Viñeta HUD perimetral sin shaders
        Rectangle {
            anchors.fill: parent
            visible: ArawatoStyle.vignetteEnabled
            color: "transparent"
            border.width: 24
            border.color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.52) // literal: arawato background token
            Rectangle {
                anchors.fill: parent
                anchors.margins: 10
                color: "transparent"
                border.width: 1
                border.color: ArawatoStyle.crimsonDim
            }
        }

        // Atenuado plano sin shaders para legibilidad TUI
        Rectangle {
            anchors.fill: parent
            visible: ArawatoStyle.cfg?.background?.dimWallpaper ?? true
            color: ArawatoStyle.carbon
            opacity: Math.max(0.0, Math.min(0.95, ArawatoStyle.cfg?.background?.dimOpacity ?? 0.45))
        }

        ArawatoWidgetsLayer {
            id: widgetsLayer
            desktopHost: desktopProxy
        }

        ArawatoWidgetManager {
            screenName: bgWindow._monitorName
        }

        Canvas {
            id: wallSamplerCanvas
            visible: false
            width: 32
            height: 32
            renderTarget: Canvas.Image

            property string loadedUrl: ""
            readonly property bool isPrimarySampler: {
                const targetMon = Wallpapers.internalPreviewMonitor || ""
                if (targetMon.length > 0) return bgWindow._monitorName === targetMon
                return bgWindow.modelData === (GlobalStates.focusedScreen ?? Quickshell.screens[0])
            }
            readonly property string targetUrl: (isPrimarySampler
                && (ArawatoStyle.themeMode === "wallpaperSoft" || ArawatoStyle.themeMode === "wallpaperVivid"))
                ? Wallpapers.stillUrlFor(bgWindow.wallpaperSourceRaw)
                : ""

            onTargetUrlChanged: {
                if (!targetUrl) {
                    if (loadedUrl.length > 0) unloadImage(loadedUrl)
                    loadedUrl = ""
                    return
                }
                if (targetUrl === loadedUrl) {
                    if (isImageLoaded(loadedUrl)) requestPaint()
                    return
                }
                if (loadedUrl.length > 0) unloadImage(loadedUrl)
                loadedUrl = targetUrl
                loadImage(targetUrl)
            }

            onImageLoaded: requestPaint()

            onPaint: {
                if (!loadedUrl || !isImageLoaded(loadedUrl)) return
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, 32, 32)
                ctx.drawImage(loadedUrl, 0, 0, 32, 32)
                const data = ctx.getImageData(0, 0, 32, 32).data

                // Agrupar en 12 cubetas de matiz para extraer el color dominante real
                const buckets = []
                for (let b = 0; b < 12; b++) buckets.push({ weight: 0, r: 0, g: 0, b: 0 })
                let sumR = 0, sumG = 0, sumB = 0, count = 0

                for (let i = 0; i < data.length; i += 4) {
                    if (data[i + 3] < 200) continue
                    const r = data[i], g = data[i + 1], b = data[i + 2]
                    sumR += r; sumG += g; sumB += b; count++

                    const rn = r / 255.0, gn = g / 255.0, bn = b / 255.0
                    const maxC = Math.max(rn, gn, bn), minC = Math.min(rn, gn, bn)
                    const d = maxC - minC
                    const luma = 0.299 * rn + 0.587 * gn + 0.114 * bn
                    if (luma < 0.12 || luma > 0.90) continue

                    const sat = maxC > 0 ? d / maxC : 0
                    if (sat < 0.14) continue

                    let hue = 0
                    if (d > 0) {
                        if (maxC === rn) hue = ((gn - bn) / d + (gn < bn ? 6 : 0)) / 6
                        else if (maxC === gn) hue = ((bn - rn) / d + 2) / 6
                        else hue = ((rn - gn) / d + 4) / 6
                    }
                    const idx = Math.min(11, Math.floor(hue * 12))
                    const w = (sat * sat) * (1.0 - Math.abs(luma - 0.50) * 0.8)
                    buckets[idx].weight += w
                    buckets[idx].r += r * w
                    buckets[idx].g += g * w
                    buckets[idx].b += b * w
                }

                if (count === 0) return

                let best = buckets[0]
                for (let b = 1; b < 12; b++) {
                    if (buckets[b].weight > best.weight) best = buckets[b]
                }

                let finalR, finalG, finalB
                if (best.weight > 0.05) {
                    finalR = best.r / best.weight
                    finalG = best.g / best.weight
                    finalB = best.b / best.weight
                } else {
                    finalR = sumR / count
                    finalG = sumG / count
                    finalB = sumB / count
                }

                let c = Qt.rgba(finalR / 255.0, finalG / 255.0, finalB / 255.0, 1.0)
                const boostedSat = Math.min(0.92, Math.max(0.52, c.hslSaturation * 1.22))
                const balancedLight = Math.max(0.48, Math.min(0.64, c.hslLightness))
                c = Qt.hsla(c.hslHue, boostedSat, balancedLight, 1.0)

                ArawatoStyle._liveWallAccent = c
                ArawatoStyle._liveWallSampledUrl = loadedUrl
                if (!Wallpapers.internalPreviewActive && String(ArawatoStyle.look?.sampledAccent ?? "") !== String(c)) {
                    ArawatoStyle.setConfigValue("look.sampledAccent", String(c))
                }
            }
        }

        ArawatoDesktopMenu {
            id: desktopMenu
            onCloseRequested: desktopMenu.open = false
        }
    }
}
