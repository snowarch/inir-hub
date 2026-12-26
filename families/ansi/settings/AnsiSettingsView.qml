pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.ansi.style
import "Options.js" as Options

// Settings as a program of the terminal: the pages down the side, one list of rows, and a line at the foot that explains
// the row in hand. The same view is its own window (AnsiSettingsApp) and the one over the desktop (AnsiSettingsHost).
FocusScope {
    id: root

    property bool windowed: true
    signal closeRequested()
    signal overlayRequested(int index)
    signal windowRequested(string key)

    property string pageId: "looks"
    readonly property var pages: Options.pages
    readonly property int pageIndex: root.pages.findIndex(item => item.id === root.pageId)
    readonly property var page: root.pages[root.pageIndex] ?? root.pages[0]
    property string query: ""
    readonly property bool searching: root.query.trim().length > 0
    readonly property int cols: Tui.cols(frame.body.width)
    readonly property int sideCols: root.cols < 96 ? 20 : 25
    readonly property bool maximized: root.Window.window?.visibility === Window.Maximized

    // ── Search ──────────────────────────────────────────────────────────
    // Every option with the words that find it, put together once: soon after Settings opens, or at the first letter.
    property bool ready: false
    Timer { running: true; interval: 700; onTriggered: root.ready = true }
    readonly property var everyRow: {
        if (!root.searching && !root.ready) return []
        CompositorConfig.revision
        const rows = Options.allRows().concat(host.soundEventRows.map(row => Object.assign({ page: "Sound and alerts", section: "Event sounds" }, row)))
        for (const page of root.pages) for (const section of page.sections ?? []) if (section.group)
            for (const spec of CompositorSettingRows.of(section.group)) rows.push({ type: "compositor", spec: spec, label: "", note: "", said: spec.label + " " + (spec.description ?? ""), page: page.title, section: section.title })
        const said = {}
        const tr = text => said[text] ?? (said[text] = Translation.tr(text))
        return rows.concat(host.widgetRows).map(row => {
            const keywords = (row.widgetSpec?.keywords ?? []).concat(row.keywords ?? [])
            return { row: row, title: tr(row.page) + " / " + tr(row.section), text: [row.said ?? "", row.label, row.page, row.key ?? "", tr(row.label), row.note ? tr(row.note) : "", tr(row.section), tr(row.page)]
                .concat(keywords, keywords.map(word => tr(word.charAt(0).toUpperCase() + word.slice(1))), (row.options ?? []).map(option => tr(option.label ?? ""))).join(" ").toLowerCase() }
        })
    }
    readonly property var found: {
        if (!root.searching) return []
        const words = root.query.trim().toLowerCase().split(/\s+/)
        const sections = {}
        for (const entry of root.everyRow) {
            if (!words.every(word => entry.text.includes(word)) || !host.shown(entry.row)) continue
            const section = sections[entry.title] ?? (sections[entry.title] = { title: entry.title, raw: true, rows: [] })
            section.rows.push(entry.row)
        }
        return Object.values(sections)
    }

    // ── Moving about ────────────────────────────────────────────────────
    function goTo(page: var): void {
        const number = parseInt(page)
        const next = !isNaN(number) ? root.pages[number] : root.pages.find(item => item.id === String(page))
        if (!next) return
        search.clear()
        root.query = ""
        root.pageId = next.id
    }
    function stepPage(by: int): void { root.goTo(root.pages[(Math.max(0, root.pageIndex) + by + root.pages.length) % root.pages.length].id) }
    function takeBody(): void { body.forceActiveFocus() }
    // Where Settings was left: opened again within five minutes it comes back to that page.
    FileView { id: memory; path: Directories.stateUserPath + "/ansi-settings.json"; blockLoading: true; blockWrites: true; printErrors: false }
    function remember(): void { memory.setText(JSON.stringify({ page: root.pageId, at: Date.now() })) }
    function recall(): void {
        try {
            const kept = JSON.parse(memory.text())
            if (Date.now() - Number(kept.at ?? 0) < 5 * 60 * 1000) root.goTo(String(kept.page))
        } catch (error) {}
    }

    focus: true
    Component.onCompleted: { CompositorConfig.ensure(); root.takeBody() }
    Keys.onPressed: event => {
        const control = event.modifiers & Qt.ControlModifier
        if (event.key === Qt.Key_Escape) {
            if (root.searching || search.text.length > 0) { search.clear(); root.query = ""; root.takeBody() }
            else if (search.activeFocus) root.takeBody()
            else if (!body.item?.back?.()) root.closeRequested()
        } else if (event.text === "/" && !control || control && event.key === Qt.Key_F) { if (!body.item?.find?.()) search.take() }
        else if (control && (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown)) root.stepPage(1)
        else if (control && (event.key === Qt.Key_Backtab || event.key === Qt.Key_PageUp)) root.stepPage(-1)
        else return
        event.accepted = true
    }

    TFrame {
        id: frame
        anchors.fill: parent
        ground: true
        groundColor: root.windowed ? Tui.bg : Qt.alpha(Tui.bg, Math.max(0.86, Tui.opacity))
        focused: true
        padX: 0
        title: Translation.tr("Settings")
        footer: Tui.say(host.menuOpen ? Translation.tr("Write to find") : side.activeFocus ? Translation.tr("Arrows change page") + "   enter " + Translation.tr("Open it")
            : Translation.tr("Arrows move and change") + "   enter " + Translation.tr("List") + "   u " + Translation.tr("Undo") + "   tab " + Translation.tr("Pages")) + "   / " + Tui.say(Translation.tr("Search"))

        TField {
            id: search
            x: Tui.cw
            width: (root.sideCols - 2) * Tui.cw
            prompt: "/ "
            focus: false
            placeholder: Translation.tr("Search")
            activeFocusOnTab: true
            onEdited: typed.restart()
            onEntered: root.takeBody()
            onStepped: by => { if (by > 0) root.takeBody() }
        }
        // One search for letters typed in a run.
        Timer { id: typed; interval: 50; onTriggered: root.query = search.text }
        // The pages, and the sections of the one on show.
        TList {
            id: side
            y: Tui.ch * 2
            width: root.sideCols * Tui.cw
            height: parent.height - y
            active: side.activeFocus
            activeFocusOnTab: true
            readonly property var rows: {
                const list = [{ head: "ANSi" }]
                for (const page of root.pages) {
                    if (page.heading) list.push({ gap: true }, { head: Translation.tr(page.heading) })
                    list.push({ page: page.id, title: Translation.tr(page.title) })
                    if (page.id === root.pageId && !root.searching && root.height > Tui.ch * 34)
                        (page.sections ?? []).forEach((section, i) => { if ((section.arrange || section.commands || host.sectionRows(section).length > 0) && page.sections.length > 1) list.push({ section: i, title: Translation.tr(section.title) }) })
                }
                return list
            }
            total: side.rows.length
            readonly property int at: side.rows.findIndex(row => row.page === root.pageId)
            onAtChanged: side.currentIndex = side.at
            onCountChanged: side.currentIndex = side.at
            Accessible.role: Accessible.List
            Accessible.name: Translation.tr("Pages") + ", " + Translation.tr(root.page.title)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down || event.key === Qt.Key_J) { if (root.pageIndex < root.pages.length - 1) root.stepPage(1) }
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) { if (root.pageIndex > 0) root.stepPage(-1); else search.take() }
                else if (event.key === Qt.Key_Home) root.goTo(0)
                else if (event.key === Qt.Key_End) root.goTo(root.pages.length - 1)
                else if ([Qt.Key_Right, Qt.Key_L, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) root.takeBody()
                else return
                event.accepted = true
            }
            delegate: THand {
                id: entry
                required property int index
                readonly property var row: side.rows[entry.index] ?? ({})
                readonly property bool isPage: entry.row.page !== undefined
                readonly property bool here: entry.isPage && entry.row.page === root.pageId && !root.searching
                readonly property bool inHand: entry.row.section !== undefined && entry.row.section === (body.item?.section ?? -1)
                width: side.width
                height: Tui.ch
                enabled: entry.isPage || entry.row.section !== undefined
                onClicked: {
                    if (entry.isPage) root.goTo(entry.row.page)
                    else body.item?.showSection?.(entry.row.section)
                    root.takeBody()
                }
                Accessible.role: Accessible.PageTab
                Accessible.name: entry.row.title ?? ""
                Accessible.selected: entry.here
                Rectangle { anchors.fill: parent; color: entry.here ? (side.activeFocus ? Tui.accent : Tui.cursorRow) : entry.over ? Tui.hover : "transparent" }
                // The page on show is held by a bar of the accent; the group's name runs into a line.
                Rectangle { visible: entry.here && !side.activeFocus; width: Math.max(2, Math.round(Tui.cw / 3)); height: parent.height; color: Tui.accent }
                Rectangle { visible: entry.row.head !== undefined; x: Tui.cw * (String(entry.row.head ?? "").length + 2); y: Math.floor(Tui.ch / 2); width: Math.max(0, parent.width - x - Tui.cw); height: 1; color: Tui.line }
                TText {
                    x: Tui.cw * (entry.row.section !== undefined ? 4 : entry.isPage ? 2 : 1)
                    width: parent.width - x
                    label: entry.row.head !== "ANSi"
                    say: entry.row.head ?? entry.row.title ?? ""
                    color: entry.here ? (side.activeFocus ? Tui.inkOnAccent : Tui.accent) : entry.row.head !== undefined || !entry.inHand && entry.row.section !== undefined ? Tui.dim : entry.inHand ? Tui.accent : Tui.fg
                    font.bold: entry.here
                }
                // The branch the sections hang from.
                Rectangle { visible: entry.row.section !== undefined; x: Math.round(Tui.cw * 2.5); width: 1; height: parent.height; color: Tui.line }
            }
        }
        Rectangle { id: seam; x: root.sideCols * Tui.cw + Math.floor(Tui.cw / 2); width: 1; height: parent.height; color: Tui.line }

        Item {
            id: main
            x: (root.sideCols + 1) * Tui.cw
            width: Tui.snapW(parent.width - x)
            height: parent.height
            // The page opens with the wallpaper in the look's cells and its name built out of them. A low window keeps the line.
            Item {
                id: cover
                readonly property int rows: root.searching || root.height < Tui.ch * 38 ? 0 : 7
                readonly property string word: Translation.tr(root.page.title).normalize("NFD").replace(/[\u0300-\u036f]/g, "")
                readonly property bool built: /^[A-Za-z0-9 .:%-]+$/.test(cover.word) && big.width < parent.width - Tui.cw * 6
                visible: cover.rows > 0
                x: Tui.cw * 0.5 - Math.floor(Tui.cw / 2) + 1
                width: parent.width - x
                height: cover.rows * Tui.ch
                TPicture {
                    anchors.fill: parent
                    source: cover.visible ? Wallpapers.effectiveWallpaperUrl : ""
                    kind: Tui.pictures === "picture" ? "halves" : Tui.pictures
                    grain: Tui.wallpaperGrain
                    answers: false
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Tui.bg }
                        GradientStop { position: 0.3; color: Qt.alpha(Tui.bg, 0.94) }
                        GradientStop { position: 0.75; color: Qt.alpha(Tui.bg, 0.25) }
                        GradientStop { position: 1; color: Qt.alpha(Tui.bg, 0) }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.12; color: Tui.bg }
                        GradientStop { position: 0.4; color: Qt.alpha(Tui.bg, 0) }
                        GradientStop { position: 0.6; color: Qt.alpha(Tui.bg, 0) }
                        GradientStop { position: 1; color: Tui.bg }
                    }
                }
                TBig { id: big; visible: cover.built; x: Tui.cw * 2; y: Tui.ch * 2; text: cover.word; tone: Tui.accent }
                TText { visible: !cover.built; x: Tui.cw * 2; y: Tui.ch * 3; label: true; say: Translation.tr(root.page.title); color: Tui.accent; font.bold: true }
                TText { x: Tui.cw * 2; y: Tui.ch * 5; width: parent.width - Tui.cw * 4; say: Translation.tr(root.page.summary); color: Tui.fg }
            }
            TText { id: head; visible: cover.rows === 0; x: Tui.cw * 2; label: true; say: root.searching ? Translation.tr("Results") : Translation.tr(root.page.title); font.bold: true; color: Tui.fg }
            TText {
                x: head.x + head.implicitWidth + Tui.cw * 2
                width: Math.max(0, ways.x - x - Tui.cw)
                visible: cover.rows === 0 && width > Tui.cw * 12
                say: !root.searching ? Translation.tr(root.page.summary) : root.found.length === 0 ? "" : Translation.tr("%1 options").arg(root.found.reduce((sum, section) => sum + section.rows.length, 0))
                color: Tui.dim
            }
            Row {
                id: ways
                anchors.right: parent.right
                TButton { focusable: false; plain: true; label: root.windowed ? Translation.tr("Over the desktop") : Translation.tr("As a window"); onClicked: root.windowed ? root.overlayRequested(root.pageIndex) : root.windowRequested(root.pageId) }
                TButton { focusable: false; plain: true; visible: root.windowed; label: root.maximized ? Translation.tr("Restore") : Translation.tr("Maximize"); onClicked: root.Window.window.visibility = root.maximized ? Window.Windowed : Window.Maximized }
                TButton { focusable: false; plain: true; label: "x"; name: Translation.tr("Close"); onClicked: root.closeRequested() }
            }
            Loader {
                id: body
                y: Tui.ch * (cover.rows > 0 ? cover.rows : 2)
                width: parent.width
                height: Tui.snapH(parent.height - y - Tui.ch * 3)
                focus: true
                sourceComponent: root.searching ? foundPage : ({ looks: looks, about: about, widgets: widgets, hub: hub })[root.page.view] ?? options
                onLoaded: if (body.activeFocus) body.item.forceActiveFocus()
            }
            TText {
                anchors.centerIn: parent
                visible: root.searching && root.found.length === 0
                label: true
                say: Translation.tr("No option by that name")
                color: Tui.soft
            }
            // What the row in hand is about.
            Rectangle { y: help.y - Math.ceil(Tui.ch / 2); x: Tui.cw * 2; width: parent.width - Tui.cw * 3; height: 1; color: Tui.line }
            TText {
                id: help
                readonly property var option: body.item?.option ?? null
                x: Tui.cw * 2
                y: parent.height - Tui.ch * 2
                width: parent.width - Tui.cw * 3
                height: Tui.ch * 2
                wrapMode: Text.Wrap
                maximumLineCount: 2
                say: help.option ? help.option.note || help.option.label + (help.option.said.length > 0 ? ": " + help.option.said : "") : body.item?.help ?? ""
                color: help.option && !help.option.note ? Tui.dim : Tui.soft
            }
        }
    }
    Component { id: options; OptionsPage { focus: true; host: host; topic: root.pageId; sections: root.page.sections ?? [] } }
    Component { id: foundPage; OptionsPage { focus: true; host: host; topic: root.query; sections: root.found } }
    Component { id: looks; LooksView { focus: true; host: host } }
    Component { id: about; AboutView { focus: true; host: host } }
    Component { id: widgets; WidgetsView { focus: true; host: host } }
    Component { id: hub; HubView { focus: true; host: host } }

    OptionsHost {
        id: host
        anchors.fill: parent
        focus: host.menuOpen
        onCloseAsked: root.closeRequested()
        onMenuClosed: root.takeBody()
    }
    TScan { anchors.fill: parent }
}
