pragma ComponentBehavior: Bound

// One screen's panes: which windows stand on glass, where Niri shows them, and the surface the panes are drawn on.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "defaults.js" as Defaults
import "niriStrip.js" as Strip

Scope {
    id: root

    required property var modelData
    required property var options
    required property color tint
    required property string material
    required property var family
    // Whether Niri puts its own blur where a pane cannot be seen, and the windows it has it behind now (NiriRule).
    required property bool niriHelps
    required property var blurred
    // The panes are seen through other windows: they lie on the layer Niri shows that way (NiriRule).
    required property bool through
    // The floating windows here with others under them: the desktop's layer, and a pane on it, is hidden there.
    property var over: []
    // The windows whose pane can stay in the overview (NiriRule leaves them alone there).
    property var kept: []
    // Those of `rects` that stand on the workspace shown.
    property var here: []

    // What Niri's layout is made with. Null until its config was read.
    readonly property var look: {
        void CompositorConfig.revision
        const layout = key => CompositorConfig.value({ comp: "layout", key: key })
        if (layout("gaps") === undefined || !root.family) return null
        const told = root.family.insets(root.modelData)
        const across = Strip.settle(told.left, told.right, wide.held, root.family.slackX === "right")
        const down = Strip.settle(told.top, told.bottom, tall.held, root.family.slackY === "bottom")
        const bars = { left: across.near, right: across.far, top: down.near, bottom: down.far }
        const strut = side => Number(layout("struts." + side) ?? 0)
        const left = bars.left + strut("left"), top = bars.top + strut("top")
        return {
            gap: Number(layout("gaps")),
            center: String(CompositorConfig.value({ comp: "layout", key: "center-focused-column", read: "center_focused" }) ?? "never"),
            centerSingle: Boolean(layout("always-center-single-column") ?? false),
            area: { x: left, y: top, w: root.modelData.width - left - bars.right - strut("right"),
                h: root.modelData.height - top - bars.bottom - strut("bottom") },
            screen: { w: root.modelData.width, h: root.modelData.height }
        }
    }

    // Niri lays a surface that holds nothing itself between those that do: a line across and a line down measure the room
    // that is left, whoever takes the rest. -1 until Niri has laid them.
    component Measure: PanelWindow {
        screen: root.modelData
        color: "transparent"
        exclusiveZone: 0
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "quickshell:zen-surface-measure"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    }
    Measure {
        id: wide
        readonly property real held: width > 1 ? Math.max(0, root.modelData.width - width) : -1
        anchors { left: true; right: true }
        implicitHeight: 1
    }
    Measure {
        id: tall
        readonly property real held: height > 1 ? Math.max(0, root.modelData.height - height) : -1
        anchors { top: true; bottom: true }
        implicitWidth: 1
    }

    // Each workspace's view, followed from one change to the next.
    property var views: ({})
    // The windows on glass on the workspace shown: window id → { x, y, w, h, square }.
    property var rects: ({})
    // The windows with a pane, those that just left it included: a pane fades before it goes.
    property var held: []

    function follow(): void {
        if (!root.look) return
        const views = {}, rects = {}, over = [], elsewhere = []
        let here = []
        for (const workspace of NiriService.allWorkspaces) {
            if (workspace.output !== root.modelData.name) continue
            const windows = NiriService.liveWindows.filter(window => window.workspace_id === workspace.id)
            const columns = Strip.columnsOf(windows, root.look)
            const view = Strip.advance(root.views[workspace.id] ?? null, columns, workspace.active_window_id, root.look)
            if (view) views[workspace.id] = view
            const places = Strip.place(columns, view, root.look)
            const spots = windows.map(window => ({ id: window.id, app: window.app_id, floating: window.is_floating,
                at: Strip.stand(window, places[window.id], view) }))
            const zens = spots.filter(spot => Defaults.zens.includes(spot.app))
            if (!workspace.is_active) { elsewhere.push(...zens); continue }
            here = zens
            for (const spot of spots) {
                if (!spot.at || !Defaults.zens.includes(spot.app)) continue
                if (root.niriHelps && !root.through && spot.floating && Strip.covers(spot.id, spot.at, spots, workspace.active_window_id)) {
                    over.push(spot.id)
                    if (root.blurred.includes(spot.id)) continue
                }
                rects[spot.id] = Object.assign({ square: spot.at.h >= root.modelData.height }, spot.at)
            }
        }
        const shared = Strip.shareable(root.covered ? here.concat(elsewhere) : [], root.look.screen)
        if (shared.kept.join() !== root.kept.join()) root.kept = shared.kept
        // From an empty workspace the overview may open any moment: a pane it will show is made ready.
        if (root.touring || root.empty)
            for (const spot of shared.drawn) rects[spot.id] = Object.assign({ square: spot.at.h >= root.modelData.height }, spot.at)
        // The mouse has just taken it, and Niri's own glass is not there yet: until then the pane stays where it was.
        for (const window of root.niriHelps ? NiriService.liveWindows : [])
            if ((window.workspace_id ?? null) === null && root.rects[window.id] && !root.blurred.includes(window.id))
                rects[window.id] = root.rects[window.id]
        root.carried = NiriService.liveWindows.some(window => (window.workspace_id ?? null) === null
            && Defaults.zens.includes(window.app_id) && (root.carried || window.id in root.rects))
        root.here = here.map(spot => String(spot.id))
        root.views = views
        root.rects = rects
        if (over.join() !== root.over.join()) root.over = over
        const now = Object.keys(rects)
        if (now.some(id => !root.held.includes(id))) root.held = root.held.concat(now.filter(id => !root.held.includes(id)))
        if (root.held.some(id => !now.includes(id))) drop.restart()
    }
    // One change of Niri's arrives as several pieces of news, a closing window as a new focus first. Only their sum is a
    // layout that was ever on the screen.
    function followSoon(): void { Qt.callLater(root.follow) }
    onLookChanged: root.followSoon()
    onNiriHelpsChanged: root.followSoon()
    onBlurredChanged: root.followSoon()
    onThroughChanged: root.followSoon()
    onCoveredChanged: root.followSoon()
    onEmptyChanged: root.followSoon()
    Connections {
        target: NiriService
        function onLiveWindowsChanged(): void { root.followSoon() }
        function onAllWorkspacesChanged(): void { root.followSoon() }
    }
    Component.onCompleted: { root.touring = NiriService.inOverview; root.follow(); root.ask() }
    Timer {
        id: drop
        interval: 600
        onTriggered: root.held = root.held.filter(id => id in root.rects)
    }

    // On the background layer the last one mapped lies on top. A wallpaper that starts after the panes, at login or after a
    // crash, would cover them: once it has painted this screen they are mapped anew.
    readonly property bool painted: AwwwBackend.painted[root.modelData.name] !== undefined
    onPaintedChanged: if (root.painted && root.through) lift.restart()
    Timer { id: lift; interval: 50 }

    // Without Niri's rule the panes share a layer with iNiR's own desktop, which a change of family makes anew, now before
    // them and now after. Niri is asked which lies on top until everything has come up.
    readonly property bool shares: !root.through && root.family !== null
    onSharesChanged: root.ask()
    function ask(): void { if (root.shares) { later.turn = 0; later.restart() } }
    Timer {
        id: later
        property int turn: 0
        interval: [400, 1200, 3000, 6000][later.turn] ?? 6000
        onTriggered: { order.running = root.shares; if (++later.turn < 4) later.restart() }
    }
    Process {
        id: order
        command: ["niri", "msg", "--json", "layers"]
        stdout: StdioCollector { onStreamFinished: if (Strip.under(text, root.modelData.name)) lift.restart() }
    }

    // The overview shows this layer on every workspace. Where a picture of the wallpaper lies over it, a pane is seen
    // through its window alone and can stay as it is: always where iNiR draws the wallpaper itself, and where awww does,
    // under the blurred copy iNiR lays over it behind windows. An empty workspace has no such copy; in the overview the
    // same desktop lies over the panes there (DesktopCover).
    readonly property bool blurs: root.painted && root.calm > 0 && Appearance.effectsEnabled
    readonly property bool covered: root.through && !AwwwBackend.hideMainWallpaper && (!root.painted || root.blurs)
    readonly property bool empty: !NiriService.allWorkspaces.some(workspace => workspace.is_active && workspace.output === root.modelData.name
        && NiriService.liveWindows.some(window => window.workspace_id === workspace.id))
    // Whether something hides the panes of the other workspaces everywhere but behind their windows.
    readonly property bool veiled: root.touring && root.covered && (!root.blurs || !root.empty || (veil.item?.up ?? false))
    // The cover goes last.
    onTouringChanged: if (!root.touring) leaving.restart()
    Timer { id: leaving; interval: 100 }

    // From the overview's opening until Niri has taken its glass out again: a pane never lies under Niri's, which is dark.
    property bool touring: false
    Connections {
        target: NiriService
        function onInOverviewChanged(): void {
            if (NiriService.inOverview) { toured.stop(); root.touring = true }
            else toured.restart()
            root.followSoon()
        }
    }
    Timer { id: toured; interval: 450; onTriggered: { root.touring = false; root.followSoon() } }

    // The mouse carries a window that stood here. Niri shows what is behind it through a tiled one, a quarter of it, and
    // iNiR has just made the wallpaper sharp, since its screen is empty now: that quarter would be all one sees. So where
    // iNiR blurs the wallpaper behind windows, it stays blurred for as long as one is in the hand.
    property bool carried: false
    onCarriedChanged: if (!root.carried) landed.restart()
    Timer { id: landed; interval: 600 }
    readonly property real calm: {
        void Config.revision
        const effects = Config.options?.background?.effects
        return root.through && (effects?.enableBlur ?? true) ? Number(effects?.blurRadius ?? 0) : 0
    }
    readonly property bool calmed: root.calm > 0 && (root.carried || landed.running)

    LazyLoader {
        id: veil
        active: (root.touring || root.empty) && root.blurs && root.covered && root.kept.length > 0
        DesktopCover {
            screen: root.modelData
            places: Object.keys(root.rects).filter(id => !root.here.includes(id)).map(id => root.rects[id])
            wanted: root.touring || leaving.running
            empty: root.empty
            calm: root.calm
        }
    }

    LazyLoader {
        active: root.held.length > 0 || root.calmed
        PanelWindow {
            id: surface
            screen: root.modelData
            visible: !lift.running
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: root.through ? WlrLayer.Background : WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell:zen-surface"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            BackgroundEffect.blurRegion: CompositorService.blurRegions && Appearance.compositorBlurActive ? behind : null
            Region { id: behind; regions: surface.pieces }
            readonly property var pieces: {
                const list = []
                for (let i = 0; i < panes.count; i++) if (panes.itemAt(i)) list.push(panes.itemAt(i).region)
                return list
            }

            Loader {
                anchors.fill: parent
                active: root.calmed
                sourceComponent: LiquidGlass {
                    radius: 0
                    blur: root.calm * 1.5
                    depth: 0
                    bulge: 0
                    rimStrength: 0
                    tintOpacity: 0
                    readable: false
                    adapt: 0
                    opacity: ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: FamilyStyle.feedbackDuration } }
                }
            }
            Repeater {
                id: panes
                model: ScriptModel { values: root.held }
                GlassPane {
                    required property var modelData
                    tint: root.tint
                    material: root.material
                    look: root.family
                    rect: root.rects[modelData] ?? null
                    replaced: root.blurred.some(id => String(id) === String(modelData))
                    // In the overview the panes that cannot stay step aside: for Niri's own glass, once it is there, where
                    // Niri has the rule.
                    readonly property bool stays: root.kept.some(id => String(id) === String(modelData))
                    shown: rect !== null && (root.here.includes(String(modelData)) || (root.veiled && stays)) && !(root.touring && (replaced || (NiriService.inOverview && !root.niriHelps && !stays)))
                    atOnce: (root.touring && root.niriHelps) || (root.empty && !root.here.includes(String(modelData)))
                    waits: root.touring || root.empty
                    corner: Number(CompositorConfig.value({ comp: "window-rules", key: "corner-radius" }) ?? 0)
                }
            }
        }
    }
}
