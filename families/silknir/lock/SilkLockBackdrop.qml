pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core

// Dedicated lockscreen backdrop renderer for SiLKNiR ("desktop" | "custom" | "colour").
// Single scene container for static image / GIF / MP4 + optional single-pass MultiEffect blur
// (only active while locked, blur > 0.01, !ecoEffective && !memoryOver) + scrim.
// Releases all image/video/blur resources cleanly when unmounted or !active (cache: false).
Item {
    id: root

    property string screenName: ""
    property bool active: true

    readonly property string homePath: String(Directories.homePath || Quickshell.env("HOME") || "").replace(/\/+$/, "")
    readonly property string mode: SilkConfig.lockBackgroundMode

    function _expandPath(raw: string): string {
        const s = String(raw ?? "").trim()
        if (s.length === 0) return ""
        if (s.startsWith("file://")) return s.slice(7)
        if (s === "~") return root.homePath
        if (s.startsWith("~/") && root.homePath.length > 0)
            return root.homePath + s.slice(1)
        return s
    }

    readonly property string desktopPath: {
        const mainPath = Wallpapers.currentMainWallpaperPath(root.screenName)
        if (mainPath && mainPath.length > 0) return String(mainPath)
        return String(Config.options?.background?.wallpaperPath ?? "")
    }

    readonly property string customPath: root._expandPath(SilkConfig.lockBackgroundPath)
    readonly property string effectivePath: root.mode === "custom"
        ? (root.customPath.length > 0 ? root.customPath : root.desktopPath)
        : (root.mode === "desktop" ? root.desktopPath : "")

    readonly property bool painted: root.active && root.mode !== "colour" && root.effectivePath.length > 0
    readonly property string stillUrl: {
        if (!root.painted) return ""
        const u = String(Wallpapers.stillUrlFor(root.effectivePath) ?? "").trim()
        if (u.length > 0) return u
        return root.effectivePath.includes("://") ? root.effectivePath : ("file://" + root.effectivePath)
    }
    readonly property bool isVideo: root.painted && Wallpapers.isVideoFile(root.effectivePath.toLowerCase())
    readonly property bool isGif: root.painted && root.effectivePath.toLowerCase().endsWith(".gif")
    readonly property bool animates: root.painted
        && root.visible
        && Boolean(Config.options?.lock?.enableAnimation ?? false)
        && !SilkConfig.ecoEffective
        && !Wallpapers.batteryPauseActive
    readonly property bool playsVideo: root.animates && root.isVideo
    readonly property bool playsGif: root.animates && root.isGif

    readonly property real blurFraction: Math.max(0.0, Math.min(1.0, SilkConfig.lockBlur / 100.0))
    readonly property bool blurActive: root.painted
        && root.visible
        && root.blurFraction > 0.01
        && !SilkConfig.ecoEffective
        && !SilkConfig.memoryOver
    readonly property real scrimOpacity: Math.max(0.0, Math.min(1.0, SilkConfig.lockScrim / 100.0))

    // Base dark silk void (always visible in "colour" mode and while loading)
    Rectangle {
        anchors.fill: parent
        color: SilkStyle.colorVoid
    }

    // Single scene container: static Image + optional GIF/MP4 (0 QPixmapCache retention)
    Item {
        id: scenery
        anchors.fill: parent
        visible: root.painted && !root.blurActive

        Image {
            anchors.fill: parent
            source: root.stillUrl
            sourceSize.width: 1280
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
        }

        Loader {
            anchors.fill: parent
            active: root.playsGif
            sourceComponent: AnimatedImage {
                anchors.fill: parent
                source: root.stillUrl
                fillMode: Image.PreserveAspectCrop
                cache: false
                playing: root.playsGif
            }
        }

        Loader {
            anchors.fill: parent
            active: root.playsVideo
            sourceComponent: VideoCrossfader {
                anchors.fill: parent
                source: root.effectivePath
                fillMode: VideoOutput.PreserveAspectCrop
                enableTransitions: false
            }
        }
    }

    // Single-pass blur layer, direct sibling (no Loader/double-offscreen conflict)
    MultiEffect {
        anchors.fill: parent
        visible: root.blurActive
        source: scenery
        blurEnabled: root.blurActive
        blur: 1.0
        blurMax: Math.max(4, Math.round(48 * root.blurFraction))
    }

    // Legibility dark-glass scrim
    Rectangle {
        anchors.fill: parent
        visible: root.scrimOpacity > 0.005
        color: ColorUtils.applyAlpha(SilkStyle.colorVoid, root.scrimOpacity)
    }
}
