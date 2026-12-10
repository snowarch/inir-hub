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
    readonly property bool windowed: CalendarState.windowed
    readonly property url fallbackViewUrl: Qt.resolvedUrl("views/CardSurfaceView.qml")
    readonly property url viewUrl: {
        if (root.activeFamily === "iris") return Qt.resolvedUrl("views/IrisView.qml")
        if (root.activeFamily === "nihil") return Qt.resolvedUrl("views/NihilView.qml")
        if (root.activeFamily === "waffle") return Qt.resolvedUrl("views/WaffleView.qml")
        return Qt.resolvedUrl("views/MaterialView.qml")
    }

    // Media-corner lifecycle: instantiate only while open, unload after exit animation settles.
    property bool resident: CalendarState.open

    Timer {
        id: closeGraceTimer
        interval: CalendarStyle.settleDuration + 140
        repeat: false
        onTriggered: root.resident = CalendarState.open
    }

    Connections {
        target: CalendarState
        function onOpenChanged(): void {
            if (CalendarState.open) {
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
            visible: CalendarState.open || (overlayWin.frame?.progress ?? 0) > 0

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
            WlrLayershell.namespace: "quickshell:inircalendar"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: CalendarState.open
                ? (PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.OnDemand)
                : WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (overlayWin.viewItem?.blurActive ?? false)
                ? (overlayWin.viewItem?.blurRegion ?? null)
                : null
            mask: (CalendarState.open && CalendarState.pinned) ? bodyRegion : (CalendarState.open ? null : bodyRegion)
            Region { id: bodyRegion; item: overlayWin.frame }

            Loader {
                id: overlayLoader
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        console.warn("[iNiRCalendar] Overlay view failed to load for family:", root.activeFamily)
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => CalendarState.open)
                    item.windowed = false
                }
            }
        }
    }

    LazyLoader {
        active: root.resident && root.windowed

        FloatingWindow {
            id: floatWin
            title: "iNiRCalendar"
            visible: CalendarState.open
            surfaceFormat: ({ opaque: false })
            color: (root.activeFamily === "nihil" && windowLoader.source !== root.fallbackViewUrl && windowLoader.status === Loader.Ready) ? "transparent" : CalendarStyle.surface
            BackgroundEffect.blurRegion: CompositorService.blurRegions && (floatWin.viewItem?.blurActive ?? false)
                ? (floatWin.viewItem?.blurRegion ?? null)
                : null

            readonly property Item viewItem: windowLoader.item
            implicitWidth: Math.round(1180 * CalendarStyle.baseDensity)
            implicitHeight: Math.round(820 * CalendarStyle.baseDensity)
            minimumSize: Qt.size(Math.round(700 * CalendarStyle.baseDensity), Math.round(500 * CalendarStyle.baseDensity))
            onClosed: if (root.windowed) CalendarState.open = false

            readonly property var niriWindow: (NiriService.windows ?? []).find(w => w.title === floatWin.title && w.pid === Quickshell.processId) ?? null
            property bool focusedOnce: false
            onNiriWindowChanged: if (floatWin.niriWindow && !floatWin.focusedOnce) {
                floatWin.focusedOnce = true
                NiriService.focusWindow(floatWin.niriWindow.id)
            }
            onVisibleChanged: if (!floatWin.visible) floatWin.focusedOnce = false

            Loader {
                id: windowLoader
                anchors.fill: parent
                source: root.viewUrl
                onStatusChanged: {
                    if (status === Loader.Error && source !== root.fallbackViewUrl) {
                        console.warn("[iNiRCalendar] Window view failed to load for family:", root.activeFamily)
                        source = root.fallbackViewUrl
                    }
                }
                onLoaded: {
                    item.open = Qt.binding(() => CalendarState.open)
                    item.windowed = true
                }
            }
        }
    }

    /// Full GNOME Calendar-style app with local events, Google Calendar sync, and ICS feeds.
    ///
    /// ```kdl
    /// Mod+Shift+C { spawn "inir" "inircalendar" "toggle"; }
    /// ```
    IpcHandler {
        target: "inircalendar"
        /// Open or close iNiRCalendar
        function toggle(): void { CalendarState.open = !CalendarState.open }
        /// Open iNiRCalendar
        function open(): void { CalendarState.open = true }
        /// Close iNiRCalendar
        function close(): void { CalendarState.open = false }
        /// Switch calendar view (year, month, week, day, agenda, tasks)
        function view(name: string): void {
            CalendarState.setView(name)
            CalendarState.open = true
        }
        /// Open the unified Tasks view (Local, Google Tasks, Microsoft To Do)
        function tasks(): void {
            CalendarState.setView("tasks")
            CalendarState.open = true
        }
        /// Jump to today's date
        function today(): void {
            CalendarState.goToday()
            CalendarState.open = true
        }
        /// Open the new event composer for the selected date
        function add(): void {
            CalendarState.open = true
            CalendarState.openNewEvent(CalendarState.selectedDateKey, 9)
        }
        /// Sync Google Calendar and subscribed ICS feeds
        function sync(): void {
            CalendarState.open = true
            CalendarState.refreshAll()
        }
        /// Toggle between standalone window mode and desktop overlay mode
        function windowed(): void { CalendarState.windowed = !CalendarState.windowed }
        /// Open the accounts and sync manager sheet
        function accounts(): void {
            CalendarState.open = true
            CalendarState.accountsOpen = true
        }
        /// Search events and show matching results in Agenda view
        function search(query: string): void {
            CalendarState.searchQuery = query
            CalendarState.setView("agenda")
            CalendarState.open = true
        }
    }
}
