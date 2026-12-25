pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.services
import qs.modules.ansi.bar
import qs.modules.ansi.style

// The dock, a pane on the foot of each screen (DockShelf). Always there, on an empty workspace, or only while the pointer
// is at the edge.
Scope {
    id: root
    readonly property var options: Config.options?.ansi?.dock
    readonly property string visibility: Tui.oneOf(root.options?.visibility ?? "desktop", ["desktop", "always", "hover"])
    readonly property var outputs: Array.from(root.options?.screenList ?? [])

    Component.onCompleted: CompositorService.acquireSortingConsumer(root)
    Component.onDestruction: CompositorService.releaseSortingConsumer(root)

    Variants {
        model: Quickshell.screens.filter(screen => root.outputs.length === 0 || root.outputs.includes(screen.name))
        PanelWindow {
            id: dock
            required property var modelData
            readonly property string output: dock.modelData.name
            readonly property int margin: Tui.cw
            // The status line at the foot keeps its room: the dock stands on it.
            readonly property int space: shelf.implicitHeight + dock.margin
            readonly property bool blocked: GlobalStates.widgetEditMode || GameMode.hasFullscreenOnOutput(dock.output) || shelf.empty
            readonly property bool wanted: !dock.blocked && (root.visibility === "always" || pointer.hovered || menu.output === dock.output && menu.open
                || root.visibility === "desktop" && CompositorService.workspaceEmptyOnOutput(dock.output))
            property bool here: false
            onWantedChanged: { if (dock.wanted) { leave.stop(); dock.here = true } else if (dock.blocked) dock.here = false; else leave.restart() }
            Component.onCompleted: dock.here = dock.wanted
            Timer { id: leave; interval: 400; onTriggered: dock.here = dock.wanted }

            screen: dock.modelData
            color: "transparent"
            anchors { bottom: true; left: true; right: true }
            implicitHeight: dock.space
            exclusiveZone: root.visibility === "always" && !dock.blocked ? dock.space : 0
            WlrLayershell.namespace: "quickshell:ansi-dock"
            WlrLayershell.layer: WlrLayer.Top
            mask: Region { item: dock.blocked ? null : dock.here ? zone : edge }
            BackgroundEffect.blurRegion: CompositorService.blurRegions && Tui.nativeBlur && reveal.blurs ? reveal.region : null

            // Where it rests, so what is arranged on the desktop keeps clear of it.
            readonly property var body: dock.blocked && !GlobalStates.widgetEditMode || shelf.empty ? [] : [{ id: "dock", name: Translation.tr("Dock"), x: reveal.x,
                y: dock.modelData.height - AnsiBars.room("bottom", dock.output) - dock.space, w: reveal.width, h: reveal.height, radius: 0 }]
            onBodyChanged: DesktopArrange.setBodies(dock.output, "dock", dock.body)
            readonly property int out: dock.here ? dock.space : 0
            onOutChanged: AnsiBars.setDock(dock.output, dock.out)
            Component.onDestruction: { DesktopArrange.setBodies(dock.output, "dock", []); AnsiBars.setDock(dock.output, 0) }

            Item {
                anchors.fill: parent
                HoverHandler { id: pointer }
                Item { id: edge; x: reveal.x; width: reveal.width; height: 3; y: parent.height - height }
                Item { id: zone; x: reveal.x; width: reveal.width; height: parent.height }
                TReveal {
                    id: reveal
                    open: dock.here
                    upward: true
                    x: Tui.snapW((dock.width - width) / 2)
                    width: shelf.implicitWidth
                    height: shelf.implicitHeight
                    DockShelf {
                        id: shelf
                        anchors.fill: parent
                        room: dock.modelData.width - Tui.cw * 4
                        onMenuAsked: (app, at) => menu.show(app, reveal.x + at, dock.modelData, dock.space)
                    }
                }
            }
        }
    }

    // An app's own menu: its windows, a new one, and its place on the shelf.
    Scope {
        id: menu
        property var app: null
        property real at: 0
        property real foot: 0
        property var screen: null
        readonly property string output: menu.screen?.name ?? ""
        property bool open: false
        property bool held: false
        function show(app: var, at: real, screen: var, foot: real): void {
            menu.app = app; menu.at = at; menu.screen = screen; menu.foot = foot
            menu.held = true
            menu.open = true
        }
        readonly property var entries: {
            if (!menu.app) return []
            const windows = menu.app.toplevels ?? []
            const entry = AppSearch.lookupDesktopEntry(menu.app.appId)
            const rows = windows.map(win => ({ text: String(win.title || menu.app.appId), raw: true, on: win.activated === true, run: () => win.activate() }))
            if (rows.length > 0) rows.push({ line: true })
            if (entry) rows.push({ text: Translation.tr("New window"), run: () => AppSearch.launchEntry(entry) })
            rows.push({ text: menu.app.pinned ? Translation.tr("Unpin") : Translation.tr("Pin to dock"), run: () => TaskbarApps.togglePin(menu.app.appId) })
            if (windows.length > 0) rows.push({ line: true }, { text: windows.length > 1 ? Translation.tr("Close all windows") : Translation.tr("Close window"), danger: true, run: () => windows.forEach(win => win.close()) })
            return rows
        }
        LazyLoader {
            active: menu.held
            component: TWindow {
                id: window
                open: menu.open
                screen: menu.screen
                namespace: "ansi-menu"
                shown: fold.shown
                blurs: fold.blurs ? [fold.region] : []
                onDismissed: menu.open = false
                TReveal {
                    id: fold
                    open: menu.open
                    upward: true
                    x: Tui.snapW(Math.max(Tui.cw, Math.min(window.width - width - Tui.cw, menu.at - width / 2)))
                    y: window.height - AnsiBars.room("bottom", menu.output) - menu.foot - height
                    width: list.implicitWidth
                    height: list.implicitHeight
                    onGone: { menu.held = false; menu.app = null }
                    TMenu {
                        id: list
                        width: implicitWidth
                        height: implicitHeight
                        title: AppSearch.lookupDesktopEntry(menu.app?.appId ?? "")?.name ?? menu.app?.appId ?? ""
                        entries: menu.entries
                        onFinished: menu.open = false
                        Component.onCompleted: { forceActiveFocus(); reset() }
                    }
                }
            }
        }
    }
}
