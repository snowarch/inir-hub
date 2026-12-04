pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Item {
    id: root

    property var rows: []
    property bool open: false
    property point at: Qt.point(0, 0)
    property var screen: null
    property string namespace: "waffle-menu"
    property bool above: Lattice.barBottom
    signal closed()

    function popup(screen: var, point: point): void {
        root.screen = screen
        root.at = point
        root.open = true
    }
    function screenPoint(item: Item, x: real, y: real): point {
        const window = item?.QsWindow?.window
        if (!window) return Qt.point(x, y)
        const p = item.mapToItem(window.contentItem, x, y)
        const screen = window.screen
        const a = window.anchors ?? ({})
        const m = window.margins ?? ({})
        const left = a.left ? (m.left ?? 0) : a.right ? (screen?.width ?? 0) - window.width - (m.right ?? 0) : ((screen?.width ?? 0) - window.width) / 2
        const top = a.top ? (m.top ?? 0) : a.bottom ? (screen?.height ?? 0) - window.height - (m.bottom ?? 0) : ((screen?.height ?? 0) - window.height) / 2
        return Qt.point(left + p.x, top + p.y)
    }
    function popupFrom(item: Item): void {
        root.popup(item?.QsWindow?.window?.screen ?? null, root.screenPoint(item, item.width / 2, root.above ? 0 : item.height))
    }
    function close(): void {
        if (!root.open) return
        root.open = false
        root.closed()
    }

    LazyLoader {
        active: root.open || (item?.shown ?? false)

        LFlyoutWindow {
            id: window
            open: root.open
            screen: root.screen ?? Quickshell.screens[0]
            namespace: root.namespace
            from: root.above ? "bottom" : "top"
            travel: Lattice.s(12)
            blurPieces: [card.region]
            onDismissed: root.close()

            LSurface {
                id: card
                level: "flyout"
                radius: Lattice.radiusCard
                width: list.implicitWidth
                height: list.implicitHeight
                x: Lattice.clamp(root.at.x - (root.above ? width / 2 : 0), Lattice.space3, window.width - width - Lattice.space3)
                y: Lattice.clamp(root.above && root.at.y > height ? root.at.y - height - Lattice.space2 : root.at.y + Lattice.space2,
                    Lattice.space3, window.height - height - Lattice.space3)

                LMenuList {
                    id: list
                    anchors.fill: parent
                    rows: root.rows
                    focus: true
                    onChosen: row => { if (!row.keep) root.close() }
                }
            }
        }
    }
}
