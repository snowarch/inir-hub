pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import "components"
import "state"

// Main iNiRVoice shell host: routes natively to each of the 5 iNiR family views
// (MaterialView, IrisView, WaffleView, NihilView, AnsiView) with compositor blur,
// standalone FloatingWindow mode (Ctrl+W), optional BarIndicatorPill, and floating VoiceHudPill.
Scope {
    id: root

    readonly property string activeFamily: Plugins.active || "ii"
    readonly property bool windowed: VoiceState.windowed
    readonly property url fallbackViewUrl: Qt.resolvedUrl("views/CardSurfaceView.qml")
    readonly property url viewUrl: {
        if (root.activeFamily === "ansi") return Qt.resolvedUrl("views/AnsiView.qml")
        if (root.activeFamily === "iris") return Qt.resolvedUrl("views/IrisView.qml")
        if (root.activeFamily === "nihil") return Qt.resolvedUrl("views/NihilView.qml")
        if (root.activeFamily === "waffle") return Qt.resolvedUrl("views/WaffleView.qml")
        return Qt.resolvedUrl("views/MaterialView.qml")
    }

    // Instantiate surface only while open; unload cleanly after exit animation settles.
    property bool resident: VoiceState.open

    Timer {
        id: closeGraceTimer
        interval: VoiceStyle.settleDuration + 140
        repeat: false
        onTriggered: root.resident = VoiceState.open
    }

    Connections {
        target: VoiceState
        function onOpenChanged(): void {
            if (VoiceState.open) {
                closeGraceTimer.stop()
                root.resident = true
                VoiceState.refreshAll()
            } else {
                closeGraceTimer.restart()
            }
        }
    }

    property bool indicatorReloading: false
    Timer {
        id: indicatorReloadTimer
        interval: 20
        repeat: false
        onTriggered: root.indicatorReloading = false
    }
    Connections {
        target: VoiceState.barIndicatorEnabled ? VoiceState : null
        function onBarIndicatorPositionChanged(): void {
            root.indicatorReloading = true
            indicatorReloadTimer.restart()
        }
    }

    // 1. Optional compact bar status pill
    LazyLoader {
        active: VoiceState.barIndicatorEnabled && !root.indicatorReloading
        BarIndicatorPill {}
    }

    // 2. Animated bottom audio-only HUD pill for hotkey dictation / voice commands
    readonly property bool hudWanted: VoiceState.hudVisible && !VoiceState.open
    property bool hudResident: root.hudWanted
    Timer {
        id: hudCloseGrace
        interval: 220
        repeat: false
        onTriggered: root.hudResident = root.hudWanted
    }
    onHudWantedChanged: {
        if (root.hudWanted) {
            hudCloseGrace.stop()
            root.hudResident = true
        } else {
            hudCloseGrace.restart()
        }
    }

    LazyLoader {
        active: root.hudResident
        VoiceHudPill {
            shown: root.hudWanted
        }
    }

    // 3. Overlay Studio Host (native 5-family surface + compositor blur)
    LazyLoader {
        active: root.resident && !root.windowed

        PanelWindow {
            id: overlayWin
            readonly property Item viewItem: overlayLoader.item
            readonly property Item frame: viewItem?.frame ?? null
            visible: VoiceState.open || (overlayWin.frame?.progress ?? 0) > 0

            QtObject {
                id: outputHold
                property var wanted: GlobalStates.focusedScreen
                property bool live: overlayWin.visible
                property var held: null
                readonly property bool heldConnected: held !== null
                    && Quickshell.screens.some(s => (s?.name ?? "") === (held?.name ?? ""))
                readonly property var output: live && heldConnected ? held : wanted
                onLiveChanged: if (live) held = wanted
                Component.onCompleted: if (live) held = wanted
            }

            screen: outputHold.output
            color: "transparent"
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:inirvoice"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: VoiceState.open
                ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
                : WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (overlayWin.viewItem?.blurActive ?? false)
                ? (overlayWin.viewItem?.blurRegion ?? null)
                : null
            mask: (VoiceState.open && VoiceState.pinned) ? bodyRegion : (VoiceState.open ? null : bodyRegion)
            Region { id: bodyRegion; item: overlayWin.frame }

            Loader {
                id: overlayLoader
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        console.warn("[iNiRVoice] Overlay view failed to load for family:", root.activeFamily)
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => VoiceState.open)
                    item.windowed = false
                }
            }
        }
    }

    // 4. Standalone FloatingWindow Host (Ctrl+W or window icon button)
    LazyLoader {
        active: root.resident && root.windowed

        FloatingWindow {
            id: floatWin
            title: "iNiRVoice"
            visible: VoiceState.open
            implicitWidth: VoiceState.panelTargetWidth
            implicitHeight: 620
            minimumSize: Qt.size(520, 500)
            color: "transparent"
            onVisibleChanged: if (!visible && VoiceState.open && root.windowed) VoiceState.open = false

            Loader {
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => VoiceState.open)
                    item.windowed = true
                }
            }
        }
    }

    /// iNiRVoice — global voice dictation, voice memos, iNiR/Niri voice commands & text-to-speech.
    IpcHandler {
        target: "inirvoice"
        /// Toggle the iNiRVoice studio panel
        function toggle(): void { VoiceState.open = !VoiceState.open }
        /// Open the iNiRVoice studio panel
        function open(): void { VoiceState.open = true }
        /// Close the iNiRVoice studio panel
        function close(): void { VoiceState.open = false }
        /// Toggle standalone floating window mode
        function window(): void { VoiceState.windowed = !VoiceState.windowed; VoiceState.open = true }
        /// Start or stop global voice dictation (opens floating HUD if studio is closed)
        function dictate(): void { VoiceState.startCapture("dictate", !VoiceState.open) }
        /// Listen for a bilingual ES/EN voice command for iNiR / Niri
        function command(): void { VoiceState.startCapture("command", !VoiceState.open) }
        /// Start or stop recording a Voice Memo
        function memo(): void { VoiceState.startCapture("memo", !VoiceState.open) }
        /// Read clipboard text aloud using configured TTS engine
        function speakClipboard(): void { VoiceState.speakFromSource("clipboard") }
        /// Read current Wayland primary selection aloud
        function speakSelection(): void { VoiceState.speakFromSource("selection") }
        /// Run a voice command or multi-step routine by trigger phrase
        function run(phrase: string): void { VoiceState.runVoiceCommand(phrase) }
        /// Stop background audio/video started by a voice routine
        function stopBg(): void { VoiceState.stopBgMedia() }
        /// Stop any active recording, transcription, playback, background media, or speech
        function stop(): void { VoiceState.stopAll() }
        /// Set panel position preset (`auto`, `center`, `top`, `bottom`, `top-left`, `top-right`, `bottom-left`, `bottom-right`)
        function position(pos: string): void {
            const valid = ["auto", "center", "top", "bottom", "left", "right", "top-left", "top-right", "bottom-left", "bottom-right"]
            if (valid.includes(pos)) {
                VoiceState.panelPosition = pos
                VoiceState.saveSettings()
            }
        }
        /// Return current JSON status
        function status(): string {
            return JSON.stringify({
                open: VoiceState.open,
                windowed: VoiceState.windowed,
                family: root.activeFamily,
                phase: VoiceState.phase,
                provider: VoiceState.resolvedSttLabel,
                localModel: VoiceState.effectiveLocalModel,
                downloading: VoiceState.downloadingModelId,
                memos: VoiceState.memos.length,
                routines: (VoiceState.customCommands || []).length,
                position: VoiceState.panelPosition
            })
        }
    }
}
