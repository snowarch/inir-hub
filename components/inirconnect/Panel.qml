pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import "state"

Scope {
    id: root

    readonly property string activeFamily: Plugins.active
    readonly property bool windowed: AndroidState.windowed
    readonly property url fallbackViewUrl: Qt.resolvedUrl("views/MaterialView.qml")
    readonly property url viewUrl: {
        if (root.activeFamily === "ansi") return Qt.resolvedUrl("views/AnsiView.qml")
        if (root.activeFamily === "iris") return Qt.resolvedUrl("views/IrisView.qml")
        if (root.activeFamily === "nihil") return Qt.resolvedUrl("views/NihilView.qml")
        if (root.activeFamily === "waffle") return Qt.resolvedUrl("views/WaffleView.qml")
        return Qt.resolvedUrl("views/MaterialView.qml")
    }
    property bool fallbackActive: false
    onActiveFamilyChanged: root.fallbackActive = false

    // Instantiate window surfaces only while open, unloading after exit animations settle.
    property bool resident: AndroidState.open

    Timer {
        id: closeGraceTimer
        interval: Math.max(300, ConnectStyle.morphDuration + 140)
        repeat: false
        onTriggered: root.resident = AndroidState.open
    }

    Connections {
        target: AndroidState
        function onOpenChanged(): void {
            if (AndroidState.open) {
                closeGraceTimer.stop()
                root.resident = true
            } else {
                closeGraceTimer.restart()
            }
        }
    }

    LazyLoader {
        active: root.resident && !root.windowed

        PanelWindow {
            id: overlayWin
            readonly property Item viewItem: overlayLoader.item
            readonly property Item frame: viewItem?.frame ?? null
            visible: AndroidState.open || (overlayWin.frame?.progress ?? 0) > 0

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
            WlrLayershell.namespace: "quickshell:inirconnect"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: AndroidState.open
                ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
                : WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (overlayWin.viewItem?.blurActive ?? false)
                ? (overlayWin.viewItem?.blurRegion ?? null)
                : null
            mask: (AndroidState.open && AndroidState.pinned) ? bodyRegion : (AndroidState.open ? null : bodyRegion)
            Region { id: bodyRegion; item: overlayWin.frame }

            Loader {
                id: overlayLoader
                anchors.fill: parent
                source: root.fallbackActive ? root.fallbackViewUrl : root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && !root.fallbackActive && root.viewUrl !== root.fallbackViewUrl) {
                        console.warn("[iNiRConnect] Overlay view failed to load for family:", root.activeFamily)
                        root.fallbackActive = true
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => AndroidState.open)
                    item.windowed = false
                }
            }
        }
    }

    LazyLoader {
        active: root.resident && root.windowed

        FloatingWindow {
            id: floatWin
            title: "iNiR AndroidConnect"
            Binding { target: floatWin; property: "visible"; value: AndroidState.open }
            surfaceFormat: ({ opaque: false })
            color: windowLoader.status === Loader.Ready && !root.fallbackActive
                    && (root.activeFamily === "nihil" || (floatWin.viewItem?.windowTransparent ?? false))
                ? "transparent"
                : ConnectStyle.bodySurface
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (floatWin.viewItem?.blurActive ?? false)
                ? (floatWin.viewItem?.blurRegion ?? null)
                : null

            readonly property Item viewItem: windowLoader.item
            readonly property real contentW: AndroidState.panelTargetWidth
            readonly property real contentH: {
                const baseH = AndroidState.effectiveVertical ? 540 : 420
                const natural = Math.round(viewItem?.implicitHeight ?? 0)
                const minH = Math.round(150 * ConnectStyle.density)
                return Math.max(minH, natural > 0 ? natural : Math.round(baseH * ConnectStyle.density))
            }

            implicitWidth: floatWin.contentW
            implicitHeight: floatWin.contentH
            minimumSize: Qt.size(Math.round(280 * ConnectStyle.baseDensity), Math.round(140 * ConnectStyle.baseDensity))
            onClosed: if (root.windowed) AndroidState.open = false

            readonly property var niriWindow: (NiriService.windows ?? []).find(w => w.title === floatWin.title && w.pid === Quickshell.processId) ?? null
            property bool configuredOnce: false
            property int syncAttempts: 0

            Timer {
                id: syncTimer
                interval: 20
                repeat: false
                onTriggered: floatWin.doSyncNiri()
            }

            function syncNiri(): void {
                floatWin.syncAttempts = 0
                syncTimer.restart()
            }

            function doSyncNiri(): void {
                if (!AndroidState.open || !floatWin.visible) {
                    floatWin.syncAttempts = 0
                    return
                }
                const win = floatWin.niriWindow ?? (NiriService.windows ?? []).find(w => w.title === floatWin.title)
                if (!win) {
                    if (floatWin.syncAttempts < 25) {
                        floatWin.syncAttempts++
                        syncTimer.restart()
                    }
                    return
                }
                floatWin.syncAttempts = 0
                const wid = String(win.id)
                const w = String(Math.round(floatWin.contentW))
                const h = String(Math.round(floatWin.contentH))
                if (!win.isFloating) {
                    Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", wid])
                }
                Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", wid, w])
                Quickshell.execDetached(["niri", "msg", "action", "set-window-height", "--id", wid, h])
            }

            onContentHChanged: if (AndroidState.open) floatWin.syncNiri()
            onContentWChanged: if (AndroidState.open) floatWin.syncNiri()

            onNiriWindowChanged: if (floatWin.niriWindow && !floatWin.configuredOnce) {
                floatWin.configuredOnce = true
                NiriService.focusWindow(floatWin.niriWindow.id)
                floatWin.syncNiri()
            }
            onVisibleChanged: if (!floatWin.visible) {
                floatWin.configuredOnce = false
                floatWin.syncAttempts = 0
                syncTimer.stop()
            }

            Loader {
                id: windowLoader
                anchors.fill: parent
                source: root.fallbackActive ? root.fallbackViewUrl : root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && !root.fallbackActive && root.viewUrl !== root.fallbackViewUrl) {
                        console.warn("[iNiRConnect] Window view failed to load for family:", root.activeFamily)
                        root.fallbackActive = true
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => AndroidState.open)
                    item.windowed = true
                }
            }
        }
    }

    /// The Android companion panel: live status, quick actions, and screen mirroring.
    ///
    /// ```kdl
    /// Mod+A { spawn "inir" "inirconnect" "toggle"; }
    /// ```
    IpcHandler {
        target: "inirconnect"
        /// Open or close the Android companion panel
        function toggle(): void { AndroidState.open = !AndroidState.open }
        /// Open the Android companion panel
        function open(): void { AndroidState.open = true }
        /// Close the Android companion panel
        function close(): void { AndroidState.open = false }
        /// Refresh connected ADB and KDE Connect devices
        function refresh(): void { AndroidState.refresh() }
        /// Launch phone screen mirror via scrcpy
        function mirror(): void { AndroidState.openScrcpyWindow() }
        /// Toggle between horizontal and vertical card layouts
        function layout(): void { AndroidState.verticalLayout = !AndroidState.verticalLayout }
        /// Toggle between overlay surface and floating Wayland window mode
        function windowed(): void { AndroidState.windowed = !AndroidState.windowed }
        /// Toggle keeping the overlay panel pinned
        function pin(): void { AndroidState.pinned = !AndroidState.pinned }
        /// Set size preset (25, 50, 75, or 100) for all quick action buttons
        function size(pct: int): void { AndroidState.setAllActionSizes(pct) }
        /// Set size preset (25, 50, 75, or 100) for a single quick action button
        function buttonSize(id: string, pct: int): void { AndroidState.setActionSize(id, pct) }
        /// Toggle a specific subsheet (wireless, notifications, devices, customize)
        function sheet(name: string): void { AndroidState.toggleSheet(name) }
    }
}
