pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import "components"
import "state"

Scope {
    id: root

    readonly property string activeFamily: Plugins.active
    readonly property bool windowed: PrinterState.windowed
    readonly property url fallbackViewUrl: Qt.resolvedUrl("views/CardSurfaceView.qml")
    readonly property url viewUrl: {
        if (root.activeFamily === "ansi") return Qt.resolvedUrl("views/AnsiView.qml")
        if (root.activeFamily === "iris") return Qt.resolvedUrl("views/IrisView.qml")
        if (root.activeFamily === "nihil") return Qt.resolvedUrl("views/NihilView.qml")
        if (root.activeFamily === "waffle") return Qt.resolvedUrl("views/WaffleView.qml")
        return Qt.resolvedUrl("views/MaterialView.qml")
    }

    // Instantiate surface only while open; unload after exit animation settles.
    property bool resident: PrinterState.open

    Timer {
        id: closeGraceTimer
        interval: PrinterStyle.settleDuration + 140
        repeat: false
        onTriggered: root.resident = PrinterState.open
    }

    Connections {
        target: PrinterState
        function onOpenChanged(): void {
            if (PrinterState.open) {
                closeGraceTimer.stop()
                root.resident = true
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
        target: PrinterState.barIndicatorEnabled ? PrinterState : null
        function onBarIndicatorPositionChanged(): void {
            root.indicatorReloading = true
            indicatorReloadTimer.restart()
        }
    }

    LazyLoader {
        active: PrinterState.barIndicatorEnabled && !root.indicatorReloading
        BarIndicatorPill {}
    }

    LazyLoader {
        active: root.resident && !root.windowed

        PanelWindow {
            id: overlayWin
            readonly property Item viewItem: overlayLoader.item
            readonly property Item frame: viewItem?.frame ?? null
            visible: PrinterState.open || (overlayWin.frame?.progress ?? 0) > 0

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
            WlrLayershell.namespace: "quickshell:inirprint"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: PrinterState.open
                ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
                : WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (overlayWin.viewItem?.blurActive ?? false)
                ? (overlayWin.viewItem?.blurRegion ?? null)
                : null
            mask: (PrinterState.open && PrinterState.pinned) ? bodyRegion : (PrinterState.open ? null : bodyRegion)
            Region { id: bodyRegion; item: overlayWin.frame }

            Loader {
                id: overlayLoader
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        console.warn("[iNiRPrint] Overlay view failed to load for family:", root.activeFamily)
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => PrinterState.open)
                    item.windowed = false
                }
            }
        }
    }

    LazyLoader {
        active: root.resident && root.windowed

        FloatingWindow {
            id: floatWin
            title: "iNiRPrint"
            Binding { target: floatWin; property: "visible"; value: PrinterState.open }
            surfaceFormat: ({ opaque: false })
            color: (root.activeFamily === "nihil" && windowLoader.source !== root.fallbackViewUrl && windowLoader.status === Loader.Ready)
                ? "transparent"
                : PrinterStyle.bodySurface
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (floatWin.viewItem?.blurActive ?? false)
                ? (floatWin.viewItem?.blurRegion ?? null)
                : null

            readonly property Item viewItem: windowLoader.item
            readonly property real contentW: PrinterState.panelTargetWidth
            readonly property real contentH: {
                const natural = Math.round(viewItem?.implicitHeight ?? 0)
                const minH = Math.round(220 * PrinterStyle.density)
                return Math.max(minH, natural > 0 ? natural : Math.round(460 * PrinterStyle.density))
            }

            implicitWidth: floatWin.contentW
            implicitHeight: floatWin.contentH
            minimumSize: Qt.size(Math.round(320 * PrinterStyle.baseDensity), Math.round(200 * PrinterStyle.baseDensity))
            onClosed: if (root.windowed) PrinterState.open = false

            readonly property var niriWindow: (NiriService.windows ?? []).find(w => w.title === floatWin.title && w.pid === Quickshell.processId) ?? null
            property bool configuredOnce: false
            property int syncAttempts: 0

            Timer {
                id: syncTimer
                interval: 25
                repeat: false
                onTriggered: floatWin.doSyncNiri()
            }

            function syncNiri(): void {
                if (!PrinterState.open || !floatWin.visible) return
                floatWin.syncAttempts = 0
                syncTimer.restart()
            }

            function doSyncNiri(): void {
                if (!PrinterState.open || !floatWin.visible) return
                const win = floatWin.niriWindow ?? (NiriService.windows ?? []).find(w => w.title === floatWin.title)
                if (!win) {
                    if (++floatWin.syncAttempts < 15) syncTimer.restart()
                    return
                }
                const wid = String(win.id)
                const w = String(Math.round(floatWin.contentW))
                const h = String(Math.round(floatWin.contentH))
                if (!win.isFloating) {
                    Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", wid])
                }
                Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", wid, w])
                Quickshell.execDetached(["niri", "msg", "action", "set-window-height", "--id", wid, h])
            }

            onContentHChanged: if (PrinterState.open) floatWin.syncNiri()
            onContentWChanged: if (PrinterState.open) floatWin.syncNiri()

            onNiriWindowChanged: if (floatWin.niriWindow && !floatWin.configuredOnce) {
                floatWin.configuredOnce = true
                NiriService.focusWindow(floatWin.niriWindow.id)
                floatWin.syncNiri()
            }
            onVisibleChanged: if (!floatWin.visible) {
                floatWin.configuredOnce = false
                syncTimer.stop()
            }

            Loader {
                id: windowLoader
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        console.warn("[iNiRPrint] Window view failed to load for family:", root.activeFamily)
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => PrinterState.open)
                    item.windowed = true
                }
            }
        }
    }

    /// CUPS printer manager: live status, ink levels, queues, driver setup, and quick scan.
    ///
    /// ```kdl
    /// Mod+Shift+P { spawn "inir" "inirprint" "toggle"; }
    /// ```
    IpcHandler {
        target: "inirprint"
        /// Open or close the printer manager panel
        function toggle(): void { PrinterState.open = !PrinterState.open }
        /// Open the printer manager panel
        function open(): void { PrinterState.open = true }
        /// Close the printer manager panel
        function close(): void { PrinterState.open = false }
        /// Refresh CUPS printers and job queues
        function refresh(): void { PrinterState.refresh() }
        /// Toggle between overlay surface and floating window mode
        function windowed(): void { PrinterState.windowed = !PrinterState.windowed }
        /// Toggle keeping the overlay panel pinned
        function pin(): void { PrinterState.pinned = !PrinterState.pinned }
        /// Toggle the optional floating status indicator pill
        function indicator(): void { PrinterState.barIndicatorEnabled = !PrinterState.barIndicatorEnabled }
        /// Open a specific dashboard page (overview, queue, print, options, scan, admin, connect)
        function sheet(name: string): void {
            PrinterState.open = true
            PrinterState.toggleSheet(name)
        }
        /// Launch the detected SANE scanner application
        function scan(): void { PrinterState.openScannerApp() }
        /// Generate and preview the iNiR Shell diagnostic & color test PDF
        function preview(): void { PrinterState.previewTestPdf() }
        /// Print the iNiR Shell diagnostic & color test PDF to the active printer
        function testpage(): void {
            if (PrinterState.selectedPrinter) PrinterState.printTestPage(PrinterState.selectedPrinter.name)
        }
    }
}
