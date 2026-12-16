pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core

// Silksong Silk-Spool OSD (volume, mute, brightness, microphone).
// Translates the Silksong HUD spool medallion and wound-silk gauge to lightweight Qt 6 primitives.
// Zero windows at rest (LazyLoader), Overlay passthrough (WlrKeyboardFocus.None, mask: Region {}).
Scope {
    id: root

    property bool bootReady: false
    property bool _syncingStates: false
    property string activeMode: "volume" // "volume" | "brightness" | "mic"
    property string protectionReason: ""
    property bool _open: false

    readonly property var targetScreen: GlobalStates.focusedScreen
        ?? GlobalStates.primaryScreen
        ?? Quickshell.screens[0]
        ?? null
    readonly property var brightnessMonitor: root.targetScreen
        ? Brightness.getMonitorForScreen(root.targetScreen)
        : null
    readonly property bool shown: SilkState.worn
        && SilkConfig.osdEnabled
        && root._open
        && !GlobalStates.screenLocked
        && root.targetScreen !== null

    readonly property bool isMuted: root.activeMode === "volume"
        ? Boolean(Audio.sink?.audio?.muted ?? false)
        : (root.activeMode === "mic" ? Boolean(Audio.micMuted) : false)
    readonly property real rawValue: {
        if (root.activeMode === "brightness")
            return Math.max(0, Math.min(1, Number(root.brightnessMonitor?.brightness ?? 0)))
        if (root.activeMode === "mic")
            return Math.max(0, Math.min(1.5, Number(Audio.micVolume ?? 0)))
        return Math.max(0, Math.min(Audio.ceiling ?? 1.0, Number(Audio.value ?? 0)))
    }
    readonly property real gaugeFraction: root.isMuted ? 0.0 : Math.max(0, Math.min(1, root.rawValue))
    readonly property int displayPercent: Math.round(root.rawValue * 100)
    readonly property bool boosted: !root.isMuted && root.rawValue > 1.0

    readonly property string modeIcon: {
        if (root.activeMode === "brightness") {
            if (root.rawValue <= 0.30) return "brightness_low"
            if (root.rawValue <= 0.70) return "brightness_medium"
            return "brightness_high"
        }
        if (root.activeMode === "mic")
            return root.isMuted ? "mic_off" : "mic"
        if (root.isMuted || root.rawValue <= 0.001) return "volume_off"
        if (root.rawValue < 0.45) return "volume_down"
        return "volume_up"
    }

    readonly property string modeLabel: {
        if (root.protectionReason.length > 0 && root.activeMode === "volume")
            return root.protectionReason
        if (root.activeMode === "brightness")
            return Translation.tr("Brightness")
        if (root.activeMode === "mic")
            return root.isMuted ? Translation.tr("Mic muted") : Translation.tr("Microphone")
        return root.isMuted ? Translation.tr("Muted") : Translation.tr("Volume")
    }

    readonly property color accentTone: {
        if (root.isMuted || root.protectionReason.length > 0) return SilkStyle.colorCrimson
        if (root.activeMode === "brightness" || root.boosted) return SilkStyle.colorAmber
        return SilkStyle.colorSilk
    }

    function _syncGlobalFlags(mode: string, isOpen: bool): void {
        root._syncingStates = true
        GlobalStates.osdVolumeOpen = isOpen && mode === "volume"
        GlobalStates.osdBrightnessOpen = isOpen && mode === "brightness"
        GlobalStates.osdMicOpen = isOpen && mode === "mic"
        root._syncingStates = false
    }

    function show(mode: string): void {
        if (!SilkState.worn || !SilkConfig.osdEnabled || !root.bootReady || GlobalStates.screenLocked)
            return
        if (mode !== "volume")
            root.protectionReason = ""
        root.activeMode = mode
        root._open = true
        root._syncGlobalFlags(mode, true)
        hideTimer.restart()
    }

    function hide(): void {
        hideTimer.stop()
        root._open = false
        root.protectionReason = ""
        root._syncGlobalFlags("", false)
    }

    Timer {
        id: bootGuard
        interval: 1500
        repeat: false
        running: SilkState.worn && !root.bootReady
        onTriggered: root.bootReady = true
    }

    Timer {
        id: hideTimer
        interval: SilkConfig.osdDurationMs
        repeat: false
        onTriggered: root.hide()
    }

    Connections {
        target: SilkState.worn ? (Audio.sink?.audio ?? null) : null
        function onVolumeChanged(): void {
            if (!Audio.ready || !root.bootReady) return
            root.protectionReason = ""
            root.show("volume")
        }
        function onMutedChanged(): void {
            if (!Audio.ready || !root.bootReady) return
            root.protectionReason = ""
            root.show("volume")
        }
    }

    Connections {
        target: SilkState.worn ? Audio : null
        function onLastUserChangeChanged(): void {
            if (!Audio.ready || !root.bootReady || Audio.lastUserChange <= 0) return
            if (root.activeMode !== "mic")
                root.show("volume")
        }
        function onMicVolumeChanged(): void {
            if (!root.bootReady) return
            root.show("mic")
        }
        function onMicMutedChanged(): void {
            if (!root.bootReady) return
            root.show("mic")
        }
        function onSinkProtectionTriggered(reason: string): void {
            root.protectionReason = String(reason ?? "").trim()
            root.show("volume")
        }
    }

    Connections {
        target: SilkState.worn ? Brightness : null
        function onBrightnessChanged(): void {
            if (!root.bootReady) return
            root.show("brightness")
        }
        function onLastUserChangeChanged(): void {
            if (!root.bootReady || Brightness.lastUserChange <= 0) return
            root.show("brightness")
        }
    }

    Connections {
        target: SilkState.worn ? GlobalStates : null
        function onScreenLockedChanged(): void {
            if (GlobalStates.screenLocked)
                root.hide()
        }
        function onOsdVolumeOpenChanged(): void {
            if (!root._syncingStates && GlobalStates.osdVolumeOpen)
                root.show("volume")
        }
        function onOsdBrightnessOpenChanged(): void {
            if (!root._syncingStates && GlobalStates.osdBrightnessOpen)
                root.show("brightness")
        }
        function onOsdMicOpenChanged(): void {
            if (!root._syncingStates && GlobalStates.osdMicOpen)
                root.show("mic")
        }
    }

    LazyLoader {
        active: root.shown

        PanelWindow {
            id: osdWin
            screen: root.targetScreen
            color: "transparent"

            WlrLayershell.namespace: "quickshell:silknir-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0

            anchors {
                top: true
            }

            margins {
                top: SilkStyle.frameMarginVertical + 24
            }

            implicitWidth: 312
            implicitHeight: 68
            mask: Region {}

            Item {
                id: hudFrame
                anchors.fill: parent

                // Optional 2px exterior silk halo
                Rectangle {
                    visible: SilkConfig.haloEffective
                    anchors.fill: shellPill
                    anchors.margins: -2
                    radius: shellPill.radius + 2
                    color: "transparent"
                    border.width: 2
                    border.color: root.isMuted || root.protectionReason.length > 0
                        ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.36)
                        : SilkStyle.colorHaloIdle
                }

                // Dark-glass capsule body
                Rectangle {
                    id: shellPill
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: SilkStyle.radiusPlate
                    clip: true
                    color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                    border.width: 1
                    border.color: root.isMuted || root.protectionReason.length > 0
                        ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.72)
                        : SilkStyle.colorPanelBorder

                    SilkSurfaceEffect {
                        targetRadius: shellPill.radius
                        alphaPercent: SilkConfig.panelAlpha
                        accentActive: root.isMuted || root.protectionReason.length > 0
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 14
                        spacing: 10

                        // Left Silksong spool medallion + pointed crescent finial
                        Item {
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 42
                            Layout.alignment: Qt.AlignVCenter

                            Loader {
                                anchors.fill: parent
                                active: osdWin.visible
                                sourceComponent: Shape {
                                    width: 46
                                    height: 42
                                    preferredRendererType: Shape.CurveRenderer

                                    // Ornate crescent finial hugging the left arc (from osd_hud.png)
                                    ShapePath {
                                        strokeWidth: -1
                                        strokeColor: "transparent"
                                        fillColor: root.accentTone
                                        PathSvg {
                                            path: "M24 3 C12 4, 5 11, 2 21 C5 31, 12 38, 24 39 C15 35, 11 29, 11 21 C11 13, 15 7, 24 3 Z"
                                        }
                                    }

                                    // Fine top & bottom tail spurs on left tip
                                    ShapePath {
                                        strokeWidth: 1.2
                                        strokeColor: SilkStyle.colorThread
                                        fillColor: "transparent"
                                        PathSvg {
                                            path: "M2 21 L0 21 M39 21 L45 21"
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 11
                                width: 32
                                height: 32
                                radius: 16
                                color: SilkStyle.colorVoid
                                border.width: 2
                                border.color: root.accentTone

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 3
                                    radius: 13
                                    color: "transparent"
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(root.accentTone, 0.35)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.modeIcon
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeTitle
                                    color: root.accentTone
                                }
                            }
                        }

                        // Right section: header needle + wound silk spool bar
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: root.modeLabel.toUpperCase()
                                    elide: Text.ElideRight
                                    font.family: SilkStyle.fontDisplay
                                    font.pixelSize: SilkStyle.typeMicro
                                    font.letterSpacing: 1.1
                                    color: root.isMuted || root.protectionReason.length > 0
                                        ? SilkStyle.colorCrimson
                                        : SilkStyle.colorBone
                                }

                                // Tiny diamond mask accent node
                                Rectangle {
                                    width: 5
                                    height: 5
                                    rotation: 45
                                    color: root.accentTone
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: root.isMuted
                                        ? Translation.tr("MUTE")
                                        : (root.displayPercent + "%")
                                    font.family: SilkStyle.fontMono
                                    font.pixelSize: SilkStyle.typeMeta
                                    font.weight: Font.Medium
                                    color: root.accentTone
                                }
                            }

                            // Horizontal Silk Spool (carrete de seda): vertical end-caps + wound thread cavity
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                // Left spool flange end-cap
                                Rectangle {
                                    Layout.preferredWidth: 4
                                    Layout.preferredHeight: 16
                                    radius: 1
                                    color: root.accentTone
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.55)
                                }

                                // Spool core cavity with smooth luminous fill & wound thread ridges
                                Rectangle {
                                    id: spoolTrack
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 12
                                    radius: 2
                                    clip: true
                                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.85)
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(root.accentTone, 0.42)

                                    Rectangle {
                                        id: spoolFill
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 1
                                        width: Math.max(0, Math.round((parent.width - 2) * root.gaugeFraction))
                                        radius: 1
                                        color: root.accentTone

                                        Behavior on width {
                                            enabled: SilkConfig.motionEffective
                                            NumberAnimation {
                                                duration: SilkStyle.feedbackDuration
                                                easing.type: SilkStyle.feedbackEasing
                                            }
                                        }
                                    }

                                    // Subtle vertical spool thread winding grooves
                                    Row {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        spacing: Math.max(4, Math.floor((spoolTrack.width - 2) / 14) - 1)

                                        Repeater {
                                            model: 14
                                            Rectangle {
                                                width: 1
                                                height: spoolTrack.height - 2
                                                color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.26)
                                            }
                                        }
                                    }
                                }

                                // Right spool flange end-cap
                                Rectangle {
                                    Layout.preferredWidth: 4
                                    Layout.preferredHeight: 16
                                    radius: 1
                                    color: root.gaugeFraction >= 0.99
                                        ? root.accentTone
                                        : ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.55)
                                    border.width: 1
                                    border.color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.55)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
