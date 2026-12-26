pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common.functions
import qs.modules.ansi.style
import qs.modules.ansi.modules
import "../state/Layouts.js" as Layouts

// Panes tiled as a tree says: a page of the board, or the home of Settings. The keys go to the pane in focus; in edit mode
// they move, split, close, dress and change panes instead. Whoever holds it keeps the tree.
FocusScope {
    id: root

    property var stored: ({ module: "clock" })
    signal written(var tree)
    property bool open: true
    property bool editing: false
    property int at: 0
    property bool zoomed: false
    property bool choosing: false
    property var offered: ModuleList.all
    property bool hints: true
    property bool ground: true
    property string part: "board"
    property var within: null
    // Tab goes round the panes, or on to what comes after them.
    property bool loops: true
    // Panes that would stand smaller than this wait for more room, the last ones first.
    property int leastCols: 0
    property int leastRows: 0
    // Sees each key before the panes do.
    property var first: null
    readonly property var here: root.place.leaves[root.at] ?? root.place.leaves[0] ?? null
    property int stood: 0   // panes that came or went: the ones there are are asked for again
    readonly property var pane: { root.stood; return root.paneAt(root.at)?.pane ?? null }
    signal finished()

    readonly property int cols: Tui.cols(root.width)
    readonly property int rows: Tui.rows(root.height)
    // While a pane is being resized by hand its tree is this one; it is written once, on letting go.
    property var held: null
    readonly property var tree: root.held ?? (root.editing || root.leastRows === 0 ? root.stored : Layouts.fitted(root.stored, root.cols, root.rows, Tui.gap, root.leastCols, root.leastRows))
    // With panes left out a hand waits for the edit mode, that shows them all.
    readonly property bool movable: root.editing || root.leastRows === 0
    readonly property var place: Layouts.place(root.tree, root.cols, root.rows, Tui.gap)
    onPlaceChanged: if (root.at >= root.place.leaves.length) root.at = 0
    readonly property var reveals: {
        const list = []
        for (let i = 0; i < panes.count; i++) { const item = panes.itemAt(i); if (item) list.push(item) }
        return list
    }

    function take(): void { keys.forceActiveFocus() }
    function reset(): void { root.zoomed = false; root.choosing = false; root.at = 0 }
    // One step out: of a pane over the rest, or of the edit mode.
    function back(): bool {
        if (root.zoomed) root.zoomed = false
        else if (root.editing) root.editing = false
        else return false
        return true
    }
    function paneAt(i: int): var { return panes.itemAt(i)?.host ?? null }
    function move(dx: int, dy: int): void { root.at = Layouts.towards(root.place.leaves, root.at, dx, dy) }
    function swapTo(to: int): void {
        const a = root.here
        const b = root.place.leaves[to]
        if (!a || !b || to === root.at) return
        root.written(Layouts.swap(root.stored, a.path, b.path))
        root.at = to
    }
    function grow(dir: string, by: real): void {
        const seam = root.here ? Layouts.seamOf(root.stored, root.here.path, dir) : null
        if (seam) root.written(Layouts.drag(root.stored, seam.path, seam.index, by * seam.sign))
    }
    function split(dir: string): void {
        if (!root.here) return
        const path = root.here.path
        const count = root.place.leaves.length
        const next = Layouts.split(root.stored, path, dir, "clock")
        root.written(next)
        root.at = Math.min(count, root.at + 1)
        root.choosing = true
    }
    function shut(): void {
        if (!root.here || root.place.leaves.length < 2) return
        root.written(Layouts.remove(root.stored, root.here.path))
        root.at = Math.max(0, root.at - 1)
    }
    function dress(key: string, names: var): void {
        const now = names.indexOf(root.here?.[key] ?? "")
        root.written(Layouts.dress(root.stored, root.here.path, key, names[(now + 1) % names.length]))
    }
    function recolour(): void { root.dress("tone", ["", "red", "green", "yellow", "blue", "magenta", "cyan", "ink"]) }
    function reline(): void { root.dress("frame", [""].concat(Tui.frames)) }

    function pressed(event: var): bool {
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
        const dx = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0
        const dy = event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Down ? 1 : 0
        if (event.key === Qt.Key_Escape) return root.back()
        if (!ctrl && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
            const many = root.place.leaves.length
            const next = root.at + (event.key === Qt.Key_Backtab || shift ? -1 : 1)
            if (!root.loops && !root.editing && (next < 0 || next >= many)) return false
            root.at = (next + many) % many
            return true
        }
        if (ctrl && (dx || dy)) { root.move(dx, dy); return true }
        if (root.editing) {
            if (shift && dx) { root.grow("h", dx * 4); return true }
            if (shift && dy) { root.grow("v", dy * 4); return true }
            if (dx || dy) { root.move(dx, dy); return true }
            switch (event.text) {
            case "e": root.editing = false; return true
            case "|": case "v": root.split("h"); return true
            case "-": case "s": root.split("v"); return true
            case "x": root.shut(); return true
            case "m": root.choosing = true; return true
            case "c": root.recolour(); return true
            case "b": root.reline(); return true
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.choosing = true
            return true
        }
        const pane = root.paneAt(root.at)
        if (pane && pane.key(event)) return true
        // What the pane left alone moves between panes.
        if (dx || dy) { root.move(dx, dy); return true }
        switch (event.text) {
        case "e": root.editing = true; return true
        case "z": root.zoomed = !root.zoomed; return true
        }
        return false
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true
        activeFocusOnTab: activeFocus || !root.loops
        Keys.onPressed: event => event.accepted = (root.first?.(event) ?? false) || root.pressed(event)
        // A pane field that let go gives the keys back here.

        Repeater {
            id: panes
            model: root.place.leaves.length
            onItemAdded: root.stood++
            onItemRemoved: root.stood++
            TReveal {
                id: slot
                required property int index
                readonly property var leaf: root.place.leaves[slot.index] ?? ({ x: 0, y: 0, w: 4, h: 3, module: "", tone: "", frame: "", path: [] })
                readonly property color own: slot.leaf.tone ? Tui.accentOf(slot.leaf.tone, Tui.wearing) : Tui.accent
                readonly property bool here: root.at === slot.index
                readonly property bool full: root.zoomed && slot.here
                readonly property alias host: host
                x: (slot.full ? 0 : slot.leaf.x) * Tui.cw
                y: (slot.full ? 0 : slot.leaf.y) * Tui.ch
                width: (slot.full ? root.cols : slot.leaf.w) * Tui.cw
                height: (slot.full ? root.rows : slot.leaf.h) * Tui.ch
                z: slot.full ? 3 : dragger.drag.active ? 4 : 0
                open: root.open
                visible: slot.shown && (!root.zoomed || slot.here)
                // From the corner outwards.
                delay: Math.round((slot.leaf.x / Math.max(1, root.cols) + slot.leaf.y / Math.max(1, root.rows)) * 110)

                ModuleHost {
                    id: host
                    width: parent.width
                    height: parent.height
                    ground: root.ground
                    part: root.part
                    within: root.within
                    kind: slot.leaf.frame || host.wear.frame
                    tone: slot.here ? slot.own : slot.leaf.tone ? ColorUtils.mix(slot.own, Tui.bg, 0.55) : host.wear.line
                    titleTone: slot.here || slot.leaf.tone ? slot.own : host.wear.title
                    module: root.choosing && slot.here && picker.hovered.length > 0 ? picker.hovered : slot.leaf.module
                    live: root.open && (!root.zoomed || slot.here)
                    focused: slot.here
                    beside: root.place.leaves.length > 1
                    footerRight: !slot.here || root.editing || !root.hints ? "" : Tui.say(host.pane?.hints ?? "")
                    onLetGo: root.take()
                    onDone: root.finished()
                }
                // A press anywhere on a pane puts the keys on it.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onPressed: mouse => { root.at = slot.index; if (!root.activeFocus) root.take(); mouse.accepted = false }
                }
                // Its title is its handle: carried onto another pane, the two change places.
                MouseArea {
                    id: dragger
                    width: parent.width
                    height: Tui.ch
                    cursorShape: pressed ? Qt.ClosedHandCursor : root.editing ? Qt.OpenHandCursor : Qt.ArrowCursor
                    property point from: Qt.point(0, 0)
                    property int over: -1
                    readonly property QtObject drag: QtObject { readonly property bool active: dragger.over >= 0 }
                    onPressed: mouse => { root.at = slot.index; dragger.from = Qt.point(mouse.x, mouse.y); root.take() }
                    onPositionChanged: mouse => {
                        if (!root.movable || Math.abs(mouse.x - dragger.from.x) + Math.abs(mouse.y - dragger.from.y) < Tui.ch) return
                        const p = dragger.mapToItem(keys, mouse.x, mouse.y)
                        dragger.over = root.place.leaves.findIndex(leaf => p.x >= leaf.x * Tui.cw && p.x < (leaf.x + leaf.w) * Tui.cw && p.y >= leaf.y * Tui.ch && p.y < (leaf.y + leaf.h) * Tui.ch)
                        root.target = dragger.over === slot.index ? -1 : dragger.over
                    }
                    onReleased: { if (root.target >= 0) root.swapTo(root.target); root.target = -1; dragger.over = -1 }
                    onDoubleClicked: root.zoomed = !root.zoomed
                    Accessible.ignored: true
                }
                // What it becomes if the pane carried now is let go here, and which one the keys edit.
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: Math.floor(Tui.cw / 2)
                    visible: root.target === slot.index
                    color: Qt.alpha(Tui.accent, 0.25)
                }
                Row {
                    visible: root.editing && slot.here && !root.choosing
                    x: Tui.cw * 2
                    y: parent.height - Tui.ch
                    z: 2
                    Rectangle { width: tools.width; height: Tui.ch; color: Tui.bg
                        Row {
                            id: tools
                            readonly property bool brief: slot.width < Tui.cw * 46
                            TButton { focusable: false; hot: tools.brief ? "" : "m"; plain: tools.brief; label: tools.brief ? "m" : Translation.tr("Module"); name: Translation.tr("Change the module"); onClicked: root.choosing = true }
                            TButton { focusable: false; plain: true; raw: true; label: "|"; name: Translation.tr("Split side by side"); onClicked: root.split("h") }
                            TButton { focusable: false; plain: true; raw: true; label: "-"; name: Translation.tr("Split one over the other"); onClicked: root.split("v") }
                            TButton { focusable: false; plain: true; raw: true; label: "c"; name: Translation.tr("Colour"); onClicked: root.recolour() }
                            TButton { focusable: false; plain: true; raw: true; label: "b"; name: Translation.tr("Frame"); onClicked: root.reline() }
                            TButton { focusable: false; plain: true; raw: true; label: "x"; danger: true; enabled: root.place.leaves.length > 1; name: Translation.tr("Close the pane"); onClicked: root.shut() }
                        }
                    }
                }
            }
        }

        // The lines between panes, for a hand.
        Repeater {
            model: root.zoomed || !root.movable ? 0 : root.place.seams.length
            MouseArea {
                id: seam
                required property int index
                readonly property var line: root.place.seams[seam.index] ?? ({ x: 0, y: 0, w: 0, h: 0, dir: "h", along: 1 })
                readonly property bool sideways: seam.line.dir === "h"
                readonly property int grip: Math.round(Tui.cw * 0.6)
                x: seam.line.x * Tui.cw - (seam.sideways ? seam.grip : 0)
                y: seam.line.y * Tui.ch - (seam.sideways ? 0 : seam.grip)
                width: seam.line.w * Tui.cw + (seam.sideways ? seam.grip * 2 : 0)
                height: seam.line.h * Tui.ch + (seam.sideways ? 0 : seam.grip * 2)
                cursorShape: seam.sideways ? Qt.SplitHCursor : Qt.SplitVCursor
                hoverEnabled: true
                preventStealing: true
                property real from: 0
                property var start: null
                onPressed: mouse => { const p = seam.mapToItem(keys, mouse.x, mouse.y); seam.from = seam.sideways ? p.x : p.y; seam.start = root.stored }
                onPositionChanged: mouse => {
                    if (!pressed || !seam.start) return
                    const p = seam.mapToItem(keys, mouse.x, mouse.y)
                    const moved = ((seam.sideways ? p.x : p.y) - seam.from) / (seam.line.along * (seam.sideways ? Tui.cw : Tui.ch)) * 100
                    root.held = Layouts.drag(seam.start, seam.line.path, seam.line.index, moved)
                }
                onReleased: { if (root.held) root.written(root.held); root.held = null; seam.start = null }
                onCanceled: { root.held = null; seam.start = null }
                Rectangle {
                    visible: seam.containsMouse || seam.pressed
                    anchors.centerIn: parent
                    width: seam.sideways ? 2 : parent.width - Tui.cw * 2
                    height: seam.sideways ? parent.height - Tui.ch : 2
                    color: Tui.accent
                }
            }
        }
    }
    property int target: -1

    // Which module goes in the pane: the pane itself wears each one as the cursor passes.
    Loader {
        id: chooser
        active: root.choosing
        z: 6
        onActiveChanged: if (!active) root.take()
        x: {
            const leaf = root.here ?? { x: 0, w: 10 }
            const beside = (leaf.x + leaf.w) * Tui.cw
            return Math.max(0, beside + width <= root.width ? beside : leaf.x * Tui.cw - width >= 0 ? leaf.x * Tui.cw - width : (leaf.x + leaf.w) * Tui.cw - width)
        }
        y: Math.max(0, Math.min(root.rows * Tui.ch - height, (root.here?.y ?? 0) * Tui.ch))
        sourceComponent: ModulePicker {
            width: Tui.cw * 26
            offered: root.offered
            height: Math.min(root.rows, root.offered.length + 2) * Tui.ch
            current: root.here?.module ?? "clock"
            onHoveredChanged: picker.hovered = hovered
            onPicked: module => { root.written(Layouts.setModule(root.stored, root.here.path, module)); root.choosing = false }
            onFinished: root.choosing = false
        }
    }
    QtObject { id: picker; property string hovered: "" }
    onChoosingChanged: picker.hovered = ""
}
