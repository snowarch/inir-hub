pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.ansi.style

// An app's own menu, under its icon.
Scope {
    id: root
    property var item: null
    property real at: 0
    property var screen: null
    property string edge: "top"
    property bool open: false
    property bool held: false
    function show(item: var, at: real, screen: var, edge: string): void {
        if (root.open && root.item === item) { root.open = false; return }
        root.item = item
        root.at = at
        root.screen = screen
        root.edge = edge
        root.held = true
        root.open = true
    }
    LazyLoader {
        active: root.held
        component: TWindow {
            id: window
            open: root.open
            screen: root.screen
            namespace: "ansi-menu"
            shown: reveal.shown
            blurs: reveal.blurs ? [reveal.region] : []
            onDismissed: root.open = false
            // The first one holds the whole menu while a submenu shows.
            QsMenuOpener { id: opener; menu: root.item?.menu ?? null }
            QsMenuOpener { id: deeper; menu: menu.here?.handle ?? null }
            TReveal {
                id: reveal
                open: root.open && opener.children !== null
                upward: root.edge === "bottom"
                x: Math.round(Math.max(Tui.cw, Math.min(window.width - width - Tui.cw, root.at - width / 2)))
                y: root.edge === "bottom" ? window.height - AnsiBars.space - height : AnsiBars.space
                width: menu.implicitWidth
                height: menu.implicitHeight
                onGone: { root.held = false; root.item = null }
                TMenu {
                    id: menu
                    width: implicitWidth
                    height: implicitHeight
                    title: String(root.item?.tooltipTitle || root.item?.title || root.item?.id || "")
                    entries: root.rowsOf(opener)
                    handleRows: root.rowsOf(deeper)
                    onFinished: root.open = false
                    Component.onCompleted: { forceActiveFocus(); reset() }
                }
            }
        }
    }

    function rowsOf(from: var): var {
        const rows = []
        for (const entry of from?.children?.values ?? []) {
            if (!entry) continue
            if (entry.isSeparator) { if (rows.length > 0 && !rows[rows.length - 1].line) rows.push({ line: true }); continue }
            rows.push({
                text: String(entry.text ?? "").replace(/_(.)/g, "$1"), raw: true, image: String(entry.icon ?? ""), enabled: entry.enabled,
                on: entry.buttonType === QsMenuButtonType.None ? undefined : entry.checkState === Qt.Checked,
                handle: entry.hasChildren ? entry : null, run: () => entry.triggered()
            })
        }
        while (rows.length > 0 && rows[rows.length - 1].line) rows.pop()
        return rows.length > 0 ? rows : [{ text: Translation.tr("Nothing here yet"), enabled: false }]
    }
}
