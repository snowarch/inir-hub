pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.common.widgets
import "../state"

// Ultra-minimal, 5-family-native bottom Audio Pill for hotkey dictation (`Mod+Shift+D`):
// - Shows ONLY the clean live audio waveform + subtle breathing mic dot (press the same hotkey
//   to stop, or left-click to finish / right-click to cancel).
// - Adapts visually to Material (ii), iRiS, Waffle, NiHiL, and ANSi (sharp TUI draw-reveal).
// - Floats cleanly ABOVE bottom docks & taskbars with a silky spring rise + expand animation!
PanelWindow {
    id: hud

    property bool shown: false
    readonly property real progress: hud.animProgress

    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:inirvoice-hud"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 132
    mask: Region { item: pillShell }

    property real animProgress: 0.0
    Component.onCompleted: if (hud.shown) enterAnim.start()
    onShownChanged: {
        enterAnim.stop()
        exitAnim.stop()
        if (hud.shown) {
            enterAnim.from = hud.animProgress
            enterAnim.start()
        } else {
            exitAnim.from = hud.animProgress
            exitAnim.start()
        }
    }

    NumberAnimation {
        id: enterAnim
        target: hud
        property: "animProgress"
        to: 1.0
        duration: VoiceStyle.motionEnabled ? (VoiceStyle.isAnsi ? 180 : 260) : 1
        easing.type: VoiceStyle.isAnsi ? Easing.OutCubic : Easing.OutBack
        easing.overshoot: 1.2
    }

    NumberAnimation {
        id: exitAnim
        target: hud
        property: "animProgress"
        to: 0.0
        duration: VoiceStyle.motionEnabled ? 160 : 1
        easing.type: Easing.InCubic
    }

    readonly property bool isProcessing: VoiceState.phase === "transcribing" || VoiceState.phase === "executing"
    readonly property bool isError: VoiceState.statusIsError && VoiceState.statusBanner.length > 0 && !VoiceState.recording
    readonly property bool isNotice: !hud.isError && !VoiceState.recording && !hud.isProcessing
        && VoiceState.phase === "idle" && VoiceState.statusBanner.length > 0
        && VoiceState.captureIntent === "command"
    readonly property bool showBannerText: hud.isError || hud.isNotice
    readonly property bool voiceLit: VoiceState.recording && (VoiceState.voiceActive || VoiceState.voiceHeard)
    readonly property color waveTint: {
        if (hud.isError) return VoiceStyle.danger
        if (hud.isNotice) return VoiceStyle.success
        if (hud.isProcessing) return VoiceStyle.warning
        if (VoiceState.captureIntent === "command") return VoiceStyle.warning
        return hud.voiceLit ? VoiceStyle.accent : VoiceStyle.subtext
    }

    // Family-native safe clearance above bottom dock / Waffle taskbar / ANSi bottom bar
    readonly property int safeBottomMargin: {
        if (VoiceStyle.isWaffle) return 64
        if (VoiceStyle.isAnsi) return 38
        if (VoiceStyle.isIris) return 68
        if (VoiceStyle.isNihil) return 66
        return 72
    }

    Item {
        id: pillShell
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: hud.safeBottomMargin

        readonly property real targetW: hud.showBannerText
            ? Math.min(parent.width - 40, Math.max(190, errTxt.implicitWidth + 44))
            : (VoiceStyle.isAnsi ? 196 : 186)
        readonly property real targetH: VoiceStyle.isAnsi ? 34 : (VoiceStyle.isWaffle ? 42 : 44)

        width: VoiceStyle.isAnsi
            ? Math.max(12, Math.round(targetW * Math.max(0.05, hud.animProgress)))
            : Math.round(targetW)
        height: Math.round(targetH)
        clip: VoiceStyle.isAnsi

        opacity: Math.min(1.0, Math.max(0.0, hud.animProgress))
        scale: VoiceStyle.isAnsi ? 1.0 : (0.76 + 0.24 * hud.animProgress)
        transform: Translate {
            y: VoiceStyle.isAnsi ? 0 : Math.round((1.0 - hud.animProgress) * 24)
        }

        // Outer pill surface adapted natively to each of the 5 families
        Rectangle {
            id: pillBg
            anchors.fill: parent
            radius: VoiceStyle.isAnsi ? 0
                : (VoiceStyle.isWaffle ? 10 : (VoiceStyle.isNihil ? 18 : height / 2))
            color: Qt.alpha(VoiceStyle.surface, VoiceStyle.isAnsi ? 0.98 : (VoiceStyle.isNihil || VoiceStyle.isIris ? 0.88 : 0.95))
            border.width: VoiceStyle.isAnsi ? 1.5 : 1
            border.color: hud.isError
                ? VoiceStyle.danger
                : (hud.isNotice ? VoiceStyle.success
                : (hud.voiceLit ? Qt.alpha(VoiceStyle.accent, VoiceStyle.isAnsi ? 1.0 : 0.72) : VoiceStyle.border))

            // Subtle inner glass highlight for iRiS / Waffle / NiHiL
            Rectangle {
                visible: !VoiceStyle.isAnsi && (VoiceStyle.isIris || VoiceStyle.isNihil || VoiceStyle.isWaffle)
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, pillBg.radius - 1)
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(VoiceStyle.plateEdge, VoiceStyle.dark ? 0.25 : 0.55)
            }
        }

        // Error or command-executed confirmation toast
        RowLayout {
            visible: hud.showBannerText
            anchors.centerIn: parent
            spacing: 7
            MaterialSymbol {
                visible: !VoiceStyle.isAnsi
                text: hud.isError ? "error_outline" : "check_circle"
                iconSize: 16
                color: hud.isError ? VoiceStyle.danger : VoiceStyle.success
            }
            Text {
                id: errTxt
                text: VoiceStyle.say(VoiceState.statusBanner)
                textFormat: Text.PlainText
                color: hud.isError ? VoiceStyle.danger : VoiceStyle.success
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: VoiceStyle.typeCaption
                font.weight: Font.DemiBold
                maximumLineCount: 1
                elide: Text.ElideRight
                renderType: Text.NativeRendering
            }
        }

        // Audio-ONLY minimal layout: breathing mic dot + sculpted 5-family live waveform!
        RowLayout {
            visible: !hud.showBannerText
            anchors.centerIn: parent
            spacing: VoiceStyle.isAnsi ? 8 : 10

            // Compact reactive mic / status indicator
            Item {
                implicitWidth: VoiceStyle.isAnsi ? 10 : 24
                implicitHeight: implicitWidth

                // Soft breathing pulse halo when voice is picked up
                Rectangle {
                    visible: !VoiceStyle.isAnsi && VoiceState.recording
                    anchors.centerIn: parent
                    width: 18 + Math.round(VoiceState.liveRms * 12)
                    height: width
                    radius: width / 2
                    color: Qt.alpha(hud.waveTint, 0.24)
                    Behavior on width { enabled: VoiceStyle.motionEnabled; NumberAnimation { duration: 65 } }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: VoiceStyle.isAnsi ? 8 : 10
                    height: width
                    radius: VoiceStyle.isAnsi ? 0 : width / 2
                    color: hud.waveTint
                    visible: VoiceStyle.isAnsi || hud.isProcessing
                    opacity: hud.isProcessing ? (0.4 + 0.6 * Math.abs(Math.sin(hudWave.wavePhase))) : 1.0
                }

                MaterialSymbol {
                    visible: !VoiceStyle.isAnsi && !hud.isProcessing
                    anchors.centerIn: parent
                    text: VoiceState.captureIntent === "command" ? "terminal"
                        : (VoiceState.phase === "speaking" ? "volume_up" : "mic")
                    iconSize: 16
                    color: hud.waveTint
                }
            }

            // Pure live 5-family audio waveform (also animates smoothly while transcribing!)
            VoiceWaveform {
                id: hudWave
                compact: true
                implicitWidth: VoiceStyle.isAnsi ? 148 : 126
                implicitHeight: VoiceStyle.isAnsi ? 20 : 26
                bars: VoiceState.liveBars
                active: VoiceState.recording || VoiceState.phase === "speaking"
                processing: hud.isProcessing
                tint: hud.waveTint
            }
        }

        // Silent interaction: left-click finishes dictation/speech, right-click cancels!
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    VoiceState.cancelCapture()
                } else if (VoiceState.recording) {
                    VoiceState.stopCapture()
                } else if (VoiceState.phase === "speaking") {
                    VoiceState.stopSpeaking()
                } else {
                    VoiceState.hudVisible = false
                }
            }
        }
    }
}
