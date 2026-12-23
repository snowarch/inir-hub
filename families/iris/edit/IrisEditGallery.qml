pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.settings
import qs.modules.iris.components

// The widget gallery: aisles and search down the left, the widgets themselves on the right, large enough to read. A
// click puts one on the desktop, a pull puts it where the hand lets go. Typing anywhere in it searches.
FocusScope {
    id: root

    property var entries: []
    property var categories: []
    property var categoryNames: ({})
    property int enabledCount: 0
    property var enabledOf: key => false
    property var portraits: null
    property Item carrier: null
    property Item ghostLayer: null
    // "" every widget, "on" the ones on the desktop, else an aisle.
    property string aisle: ""
    property bool confirmingClear: false
    readonly property alias query: search.text
    readonly property real d: IrisStyle.density
    signal taken(Item tile)
    signal putBack(Item tile)
    signal cleared()
    signal settled()

    function focusSearch(): void { search.focusInput() }
    function enter(): void {
        const first = root.tiles()[0]
        if (!first) return
        first.forceActiveFocus(Qt.TabFocusReason)
        root.reveal(first)
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) { root.enter(); event.accepted = true; return }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (search.typing || !/^[^\s\x00-\x1f\x7f]+$/.test(event.text)) return
        search.type(event.text)
        event.accepted = true
    }
    function stepBack(): bool {
        if (root.confirmingClear) { root.confirmingClear = false; return true }
        if (search.text.length > 0) { search.clear(); return true }
        return false
    }
    function pick(aisle: string): void {
        search.clear()
        root.aisle = aisle
        view.contentY = 0
    }

    readonly property var glyphs: ({ today: "today", media: "music_note", system: "memory", notes: "sticky_note_2", decor: "auto_awesome" })
    readonly property string wanted: search.text.trim()
    readonly property bool searching: root.wanted.length > 0
    // [{ id, title, entries }]: what the search found in one run, else an aisle after another.
    readonly property var sections: {
        if (root.searching) {
            const found = root.entries.map(entry => ({ entry: entry, score: IrisSearch.score(root.wanted, entry) }))
                .filter(item => item.score > 0).sort((a, b) => b.score - a.score).map(item => item.entry)
            return found.length > 0 ? [{ id: "found", title: "", entries: found }] : []
        }
        if (root.aisle === "on") {
            Config.revision
            const out = root.entries.filter(entry => root.enabledOf(entry.key))
            return out.length > 0 ? [{ id: "on", title: Translation.tr("On the desktop"), entries: out }] : []
        }
        return root.categories.filter(id => root.aisle === "" || root.aisle === id)
            .map(id => ({ id: id, title: root.categoryNames[id] ?? id, entries: root.entries.filter(entry => entry.category === id) }))
    }
    onSectionsChanged: root.settled()
    onWantedChanged: view.contentY = 0

    // Every tile on show, in reading order.
    function tiles(): var {
        const out = []
        for (let i = 0; i < sectionList.count; i++) {
            const grid = sectionList.itemAt(i)?.grid
            for (const child of (grid?.children ?? [])) if (child.key !== undefined && child.visible) out.push(child)
        }
        return out
    }
    function tileRect(tile: Item): rect {
        const at = tile.picture.mapToItem(null, 0, 0)
        const top = view.mapToItem(null, 0, 0).y
        const h = tile.picture.height
        return Qt.rect(at.x, Math.max(top, Math.min(top + view.height - h, at.y)), tile.picture.width, h)
    }
    function reveal(tile: Item): void {
        const y = tile.mapToItem(view.contentItem, 0, 0).y
        const pad = Math.round(36 * root.d)
        view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, Math.max(y + tile.height + pad - view.height, Math.min(view.contentY, y - pad))))
    }
    // Arrows move by what is seen: left and right along the run, up and down to the nearest below or above.
    function walk(from: Item, dx: int, dy: int): void {
        const all = root.tiles()
        let to = null
        if (dx !== 0) to = all[all.indexOf(from) + dx] ?? null
        else {
            const here = from.mapToItem(view.contentItem, from.width / 2, 0)
            let best = 1e9
            for (const tile of all) {
                const there = tile.mapToItem(view.contentItem, tile.width / 2, 0)
                const down = (there.y - here.y) * dy
                if (down < 1) continue
                const cost = down * 10 + Math.abs(there.x - here.x)
                if (cost < best) { best = cost; to = tile }
            }
            if (!to && dy < 0) { search.focusInput(); return }
        }
        if (!to) return
        to.forceActiveFocus(Qt.TabFocusReason)
        root.reveal(to)
    }

    component Aisle: IrisButton {
        id: aisle
        property string glyph: ""
        property string label: ""
        property int count: -1
        Layout.fillWidth: true
        implicitHeight: Math.round(36 * root.d)
        quiet: true
        Accessible.name: aisle.label
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(12 * root.d)
            spacing: Math.round(10 * root.d)
            MaterialSymbol {
                text: aisle.glyph
                fill: aisle.selected ? 1 : 0
                iconSize: Math.round(18 * root.d)
                color: aisle.selected ? aisle.foreground : IrisStyle.textSecondary
            }
            IrisText {
                Layout.fillWidth: true
                text: aisle.label
                elide: Text.ElideRight
                color: aisle.selected ? aisle.foreground : IrisStyle.text
                font.pixelSize: IrisStyle.typeLabel
                font.weight: IrisStyle.weight(aisle.selected ? Font.DemiBold : Font.Medium)
            }
            IrisText {
                visible: aisle.count >= 0
                text: aisle.count
                color: aisle.selected ? aisle.foreground : IrisStyle.textTertiary
                font.family: IrisStyle.fontNumbers
                font.pixelSize: IrisStyle.typeMeta
            }
        }
    }

    ColumnLayout {
        id: side
        width: Math.round(Math.max(172 * root.d, Math.min(212 * root.d, root.width * 0.24)))
        height: root.height
        spacing: Math.round(2 * root.d)

        IrisText {
            Layout.leftMargin: Math.round(10 * root.d)
            Layout.bottomMargin: Math.round(10 * root.d)
            text: Translation.tr("Widgets")
            font.family: IrisStyle.fontTitle
            font.pixelSize: IrisStyle.typeTitleLarge
            font.weight: IrisStyle.weight(Font.Bold)
        }
        IrisEditSearch {
            id: search
            Layout.fillWidth: true
            Layout.bottomMargin: Math.round(10 * root.d)
            placeholder: Translation.tr("Search")
            onAccepted: { const first = root.tiles()[0]; if (first) root.taken(first) }
            onDescended: root.enter()
        }
        Aisle {
            glyph: "apps"
            label: Translation.tr("All")
            selected: !root.searching && root.aisle === ""
            onClicked: root.pick("")
        }
        Aisle {
            glyph: "desktop_windows"
            label: Translation.tr("On the desktop")
            count: root.enabledCount
            selected: !root.searching && root.aisle === "on"
            onClicked: root.pick("on")
        }
        IrisHairline {
            Layout.fillWidth: true
            Layout.margins: Math.round(8 * root.d)
        }
        Repeater {
            model: root.categories
            delegate: Aisle {
                required property string modelData
                glyph: root.glyphs[modelData] ?? "widgets"
                label: root.categoryNames[modelData] ?? modelData
                selected: !root.searching && root.aisle === modelData
                onClicked: root.pick(modelData)
            }
        }
        Item { Layout.fillHeight: true }
        // Clearing asks once, in the same place.
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)
            IrisButton {
                visible: root.confirmingClear
                Layout.fillWidth: true
                text: Translation.tr("Cancel")
                onClicked: root.confirmingClear = false
            }
            IrisButton {
                Layout.fillWidth: root.confirmingClear
                text: Translation.tr("Clear")
                quiet: !root.confirmingClear
                emphasized: root.confirmingClear
                danger: root.confirmingClear
                enabled: root.enabledCount > 0
                opacity: enabled ? 1 : 0.4
                onClicked: {
                    if (!root.confirmingClear) { root.confirmingClear = true; return }
                    root.confirmingClear = false
                    if (root.aisle === "on") root.pick("")
                    root.cleared()
                }
            }
        }
    }

    Flickable {
        id: view
        x: side.width + Math.round(24 * root.d)
        width: root.width - x
        height: root.height
        contentWidth: width
        contentHeight: list.height + Math.round(16 * root.d)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: !(root.carrier?.carrying ?? false)
        onContentYChanged: root.settled()
        layer.enabled: edge.active
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: edge.mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Column {
            id: list
            width: view.width
            // Found widgets have no title over them: room for the first row's ring and badge.
            topPadding: root.searching ? Math.round(12 * root.d) : 0
            spacing: Math.round(26 * root.d)
            readonly property real gap: Math.round(18 * root.d)
            readonly property int columns: Math.max(2, Math.floor((width + gap) / (Math.round(168 * root.d) + gap)))
            readonly property real cell: Math.floor((width - (columns - 1) * gap) / columns)

            Repeater {
                id: sectionList
                model: ScriptModel { objectProp: "id"; values: root.sections }
                delegate: Column {
                    id: section
                    required property var modelData
                    readonly property Item grid: tileGrid
                    width: list.width
                    spacing: Math.round(12 * root.d)
                    IrisText {
                        visible: section.modelData.title.length > 0
                        text: section.modelData.title
                        font.family: IrisStyle.fontTitle
                        font.pixelSize: IrisStyle.typeTitle
                        font.weight: IrisStyle.weight(Font.DemiBold)
                    }
                    Grid {
                        id: tileGrid
                        columns: list.columns
                        columnSpacing: list.gap
                        rowSpacing: Math.round(18 * root.d)
                        Repeater {
                            model: ScriptModel { objectProp: "key"; values: section.modelData.entries }
                            delegate: IrisGalleryTile {
                                id: tile
                                required property int index
                                width: list.cell
                                height: Math.round(list.cell * 0.72) + Math.round(28 * root.d)
                                pictureUrl: root.portraits?.url(tile.key) ?? ""
                                bare: root.portraits?.bare[tile.key] ?? false
                                live: DesktopEditStage.pictures[tile.key] ?? null
                                on: root.enabledOf(tile.key)
                                marked: root.searching && search.typing && tile.index === 0
                                carrier: root.carrier
                                ghostLayer: root.ghostLayer
                                onTaken: root.taken(tile)
                                onPutBack: if (tile.on) root.putBack(tile)
                                Keys.onLeftPressed: root.walk(tile, -1, 0)
                                Keys.onRightPressed: root.walk(tile, 1, 0)
                                Keys.onUpPressed: root.walk(tile, 0, -1)
                                Keys.onDownPressed: root.walk(tile, 0, 1)
                            }
                        }
                    }
                }
            }
        }
    }
    IrisScrollEdge {
        id: edge
        anchors.fill: view
        flick: view
        blurs: false
        reach: Math.round(36 * root.d)
    }
    IrisText {
        anchors.centerIn: view
        visible: root.sections.length === 0
        text: root.searching ? Translation.tr("No widget is called “%1”").arg(root.wanted) : Translation.tr("Nothing matches")
        color: IrisStyle.textSecondary
        font.pixelSize: IrisStyle.typeBody
    }
}
