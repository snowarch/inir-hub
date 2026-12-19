pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "state"
import "views"

// iNiR Cast host: Overlay (PanelWindow) + FloatingWindow + Pin mode, LazyLoader + resident,
// Polkit keyboardFocus guard, Hyprland CompositorFocusGrab, and documented IPC handlers.
Scope {
    id: root

    readonly property bool windowed: CastState.windowed
    property bool resident: CastState.open

    Timer {
        id: unloadGraceTimer
        interval: Math.max(240, CastStyle.recedeDuration + 80)
        repeat: false
        onTriggered: root.resident = CastState.open
    }

    Connections {
        target: CastState
        function onOpenChanged(): void {
            if (CastState.open) {
                unloadGraceTimer.stop()
                root.resident = true
            } else {
                unloadGraceTimer.restart()
            }
        }
    }

    // Mode 1: Wayland layer-shell Overlay (supports Pin mode so desktop stays clickable)
    LazyLoader {
        active: root.resident && !root.windowed

        PanelWindow {
            id: overlayWindow
            visible: CastState.open || (overlaySurface.frame?.progress ?? 0) > 0
            screen: CastState.heldScreen ?? GlobalStates.focusedScreen
            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "quickshell:inir-cast"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: CastState.open && !PolkitService.active
                ? WlrKeyboardFocus.OnDemand
                : WlrKeyboardFocus.None
            mask: (CastState.open && CastState.pinned) ? cardMask : (CastState.open ? null : cardMask)
            Region { id: cardMask; item: overlaySurface.frame }

            CompositorFocusGrab {
                id: hyprFocusGrab
                windows: [overlayWindow]
                active: false
                onCleared: {
                    if (CastState.open && !CastState.pinned && !PolkitService.active)
                        CastState.hide()
                }
            }

            Timer {
                id: delayedGrabTimer
                interval: Math.max(40, CastStyle.emergeDuration)
                repeat: false
                onTriggered: hyprFocusGrab.active = CastState.open && !CastState.pinned && CompositorService.isHyprland && !PolkitService.active
            }

            Connections {
                target: CastState
                function onOpenChanged(): void {
                    if (CastState.open && !CastState.pinned && CompositorService.isHyprland)
                        delayedGrabTimer.restart()
                    else
                        hyprFocusGrab.active = false
                }
                function onPinnedChanged(): void {
                    if (CastState.pinned)
                        hyprFocusGrab.active = false
                    else if (CastState.open && CompositorService.isHyprland)
                        delayedGrabTimer.restart()
                }
            }

            Connections {
                target: PolkitService
                function onActiveChanged(): void {
                    if (PolkitService.active)
                        hyprFocusGrab.active = false
                    else if (CastState.open && !CastState.pinned && CompositorService.isHyprland)
                        delayedGrabTimer.restart()
                }
            }

            CastSurfaceView {
                id: overlaySurface
                anchors.fill: parent
                open: CastState.open
                windowed: false
            }
        }
    }

    // Mode 2: Native FloatingWindow for keeping iNiR Cast beside presentations
    LazyLoader {
        active: root.resident && root.windowed

        FloatingWindow {
            id: floatWin
            title: "iNiR Cast"
            color: CastStyle.surface
            Binding { target: floatWin; property: "visible"; value: CastState.open }
            implicitWidth: CastState.panelTargetWidth
            implicitHeight: Math.max(Math.round(340 * CastStyle.density), Math.round(floatSurface.implicitHeight))
            minimumSize: Qt.size(Math.round(440 * CastStyle.density), Math.round(320 * CastStyle.density))
            onClosed: if (root.windowed) CastState.open = false

            CastSurfaceView {
                id: floatSurface
                anchors.fill: parent
                open: CastState.open
                windowed: true
            }
        }
    }

    /// iNiR Cast: switch wired displays, discover Smart TVs on LAN, and cast or extend wirelessly.
    ///
    /// ```kdl
    /// Mod+P repeat=false { spawn "env" "INIR_NO_CLI=1" "inir" "inir-cast" "toggle"; }
    /// ```
    IpcHandler {
        target: "inir-cast"
        /// Open or close the iNiR Cast panel
        function toggle(): void { CastState.toggle() }
        /// Open the iNiR Cast panel
        function open(): void { CastState.show() }
        /// Close the iNiR Cast panel
        function close(): void { CastState.hide() }
        /// Toggle between Overlay and FloatingWindow mode
        function windowed(): void { CastState.toggleWindowed() }
        /// Toggle Pin mode so the overlay stays open while using other apps
        function pin(): void { CastState.togglePinned() }
        /// Toggle between horizontal two-column and vertical stacked layout
        function layout(): void { CastState.toggleLayout() }
        /// Apply a wired projection mode directly: pcOnly, duplicate, extend or secondOnly
        function mode(name: string): void { CastState.applyWiredMode(name) }
        /// Start a wireless cast session: browser, miracast or vnc
        function cast(method: string): void { CastState.startCast(method) }
        /// Stop any active wireless cast session
        function stopCast(): void { CastState.stopCast() }
        /// Refresh detected displays, mirrors, LAN IP and tools
        function refresh(): void { CastState.refresh() }
        /// Scan the local network for Smart TVs and cast receivers
        function scan(): void { CastState.scanDevices() }
    }
}
