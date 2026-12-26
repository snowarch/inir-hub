pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.ansi.style

// Every workspace and what is on it, as a tree.
Pane {
    id: root
    readonly property var spaces: Array.from(NiriService.allWorkspaces ?? []).slice()
        .sort((a, b) => String(a.output).localeCompare(String(b.output)) || a.idx - b.idx)
    readonly property bool outputs: new Set(root.spaces.map(space => space.output)).size > 1
    readonly property var lines: root.spaces.reduce((rows, space) => {
        const windows = (NiriService.windows ?? []).filter(win => win.workspace_id === space.id)
        if (windows.length === 0 && !space.is_active && !space.name) return rows
        rows.push({ space, count: windows.length })
        windows.forEach((win, i) => rows.push({ win, last: i === windows.length - 1 }))
        return rows
    }, [])
    status: String((NiriService.windows ?? []).length)
    wants: Math.max(3, root.lines.length)
    empty: root.lines.length === 0 ? Translation.tr("No windows") : ""
    hints: "⏎ " + Translation.tr("Go") + "  x " + Translation.tr("Close") + "  1-9 " + Translation.tr("Workspace")

    Component.onCompleted: {
        const at = root.lines.findIndex(line => line.win?.is_focused)
        if (at >= 0) list.currentIndex = at
    }
    function use(line: var): void {
        if (line?.win) NiriService.focusWindow(line.win.id)
        else if (line?.space) NiriService.switchToWorkspaceById(line.space.id)
        else return
        root.done()
    }
    function shut(line: var): void { if (line?.win) NiriService.closeWindow(line.win.id) }
    function key(event: var): bool {
        if (event.key === Qt.Key_X || event.key === Qt.Key_Delete) { root.shut(root.lines[list.currentIndex]); return true }
        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
            root.use(root.lines.filter(line => line.space)[event.key - Qt.Key_1])
            return true
        }
        return list.key(event)
    }
    TList {
        id: list
        anchors.fill: parent
        active: root.active
        total: root.lines.length
        onUsed: index => root.use(root.lines[index])
        onMiddle: index => root.shut(root.lines[index])
        delegate: TRow {
            id: row
            readonly property var line: root.lines[index] ?? ({})
            readonly property var win: line.win ?? null
            readonly property var space: line.space ?? null
            lead: win ? (line.last ? "└─" : "├─") : space?.is_active ? "(*)" : "( )"
            leadTone: space?.is_active ? Tui.accent : Tui.line
            words: space ? String(space.name || space.idx) + (root.outputs ? "  " + space.output : "") : AppSearch.appName(win?.app_id ?? "") + "  " + (win?.title ?? "")
            strong: space !== null || (win?.is_focused ?? false)
            tone: space ? (space.is_active ? Tui.accent : Tui.fg) : win?.is_focused ? Tui.fg : win?.is_urgent ? Tui.yellow : Tui.soft
            end: space ? (line.count > 0 ? String(line.count) : "") : win?.is_focused ? "*" : ""
            endTone: win ? Tui.accent : Tui.dim
        }
    }
}
