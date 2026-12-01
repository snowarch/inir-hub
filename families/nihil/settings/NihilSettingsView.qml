pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.nihil
import qs.modules.nihil.style
import qs.modules.shared.background.widgets
import qs
import "NihilOptions.js" as Options
import "../state/NihilProfiles.js" as Profiles

// NiHiL's Settings, built like the dashboard: a plate down the side with the search and the pages, the page beside it in
// grouped plates of rows.
// Every row comes from NihilOptions.js. The same view is its own window (NihilSettingsApp) and the overlay over the
// desktop (NihilSettingsHost); `windowed` tells which, and the head's buttons ask the holder to switch or close.
Item {
    id: root

    property bool windowed: true
    readonly property int pageIndex: Options.pages.findIndex(item => item.id === root.pageId)
    readonly property bool maximized: root.Window.window?.visibility === Window.Maximized
    signal closeRequested()
    signal overlayRequested(int index)
    signal windowRequested(string key)

    property string pageId: "home"
    // The side keeps the page on show in sight, however it was opened.
    onPageIdChanged: {
        menu.close()
        pageChangedLater.restart()
        body.item?.toTop?.()
    }
    Timer { id: pageChangedLater; interval: 0; onTriggered: pages.keep(entries.itemAt(root.pageIndex)) }
    property string query: ""
    onQueryChanged: menu.close()

    readonly property var page: Options.pages.find(item => item.id === root.pageId) ?? Options.pages[0]
    // Every row search can find: NiHiL's own, and each compositor group as the running compositor offers it.
    readonly property var everyRow: {
        if (!root.query.trim().length) return []
        CompositorConfig.revision
        const rows = Options.allRows()
        for (const page of Options.pages)
            for (const section of page.sections ?? [])
                if (section.group)
                    for (const spec of CompositorSettingRows.of(section.group))
                        rows.push({ type: "compositor", spec: spec, label: spec.label, note: spec.description ?? "", page: page.title, section: section.title })
        return rows.concat(root.widgetOptions).filter(row => root.shown(row))
    }
    readonly property var widgetOptions: {
        const offered = DesktopWidgetRegistry.entriesFor(Plugins.active).map(entry => entry.key)
        const customEnable = CustomWidgets.widgets.map(entry => ({
            widget: "custom." + entry.id, widgetEnable: true, label: "On the desktop", kind: "switch", group: entry.name, fallback: false
        }))
        return DesktopWidgetOptions.rows.concat(customEnable, DesktopWidgetOptions.customRows)
            .filter(spec => !spec.widget || offered.includes(spec.widget) || spec.widget.startsWith("custom."))
            .filter(spec => ["switch", "choice", "range", "text", "action", "pieces"].includes(spec.kind))
            .map(spec => ({ widgetSpec: spec, type: spec.kind, label: spec.label, note: spec.description ?? "",
                page: "Widgets", section: spec.group ?? DesktopWidgetRegistry.customEntry(spec.widget ?? "")?.name ?? spec.widget ?? "",
                key: spec.path ?? "", options: spec.choices ?? [] }))
    }
    readonly property var found: {
        const words = root.query.trim().toLowerCase().split(/\s+/).filter(word => word.length > 0)
        if (words.length === 0)
            return []
        return root.everyRow.filter(row => {
            const text = [Translation.tr(row.label), Translation.tr(row.note), Translation.tr(row.section), Translation.tr(row.page), row.label, row.page ?? "", row.key ?? "", ...(row.widgetSpec?.keywords ?? []), ...(row.options ?? []).map(option => Translation.tr(option.label))].join(" ").toLowerCase()
            return words.every(word => text.includes(word))
        })
    }
    readonly property var foundSections: {
        const bySection = []
        for (const row of root.found) {
            const title = Translation.tr(row.page) + ", " + Translation.tr(row.section)
            let section = bySection.find(item => item.title === title)
            if (!section) {
                section = { title: title, rows: [] }
                bySection.push(section)
            }
            section.rows.push(row)
        }
        return bySection
    }

    // A list option arrives as a QML list; rows compare and write plain arrays.
    function plain(value: var): var {
        return value !== null && typeof value === "object" && value.length !== undefined ? Array.from(value) : value
    }

    function read(key: string): var {
        return root.plain(key.split(".").reduce((node, part) => node?.[part], Config.options?.nihil))
    }

    function factory(key: string): var {
        return root.plain(key.split(".").reduce((node, part) => node?.[part], factoryValues))
    }

    function write(key: string, value: var): void {
        const updates = {}
        updates["nihil." + key] = value
        if (Profiles.keys.includes(key))
            updates["nihil.profile"] = "custom"
        Config.setNestedValues(updates)
    }

    // Where a level's slider starts once it stops being automatic.
    function levelStart(option: var): real {
        const factoryValue = root.factory(option.key)
        if (factoryValue !== option.fit)
            return factoryValue
        const middle = (option.from + option.to) / 2
        return Number((Math.round(middle / option.step) * option.step).toFixed(3))
    }

    function openMenu(row: var, anchor: Item): void {
        menu.show(row, anchor)
    }

    // A row shows only while its part (`module`) is on and each condition of its `when` holds, joined by " & ": a path
    // on ("path"), off ("!path"), at a value ("path=value") or away from one ("path!=value"), or more than one screen
    // ("#screens").
    function shown(row: var): bool {
        if (row.widgetSpec) {
            const spec = row.widgetSpec
            return (!spec.visibleWhen || root.holds(spec.visibleWhen)) && (!spec.showIf || spec.showIf())
        }
        if (row.module && root.read(row.module) === false) return false
        return String(row.when ?? "").split(" & ").every(condition => root.holds(condition))
    }

    function holds(when: string): bool {
        if (when.length === 0) return true
        if (when === "#screens") return Quickshell.screens.length > 1
        const away = when.indexOf("!=")
        if (away > 0) return String(Config.getNestedValue(when.slice(0, away), "")) !== when.slice(away + 2)
        if (when.startsWith("!")) return Config.getNestedValue(when.slice(1), false) !== true
        const at = when.indexOf("=")
        if (at > 0) return String(Config.getNestedValue(when.slice(0, at), "")) === when.slice(at + 1)
        return Config.getNestedValue(when, false) === true
    }

    // The switch of a whole part, as Modules lists it; it leads the part's first section on its own page.
    function moduleRow(key: string): var {
        return Options.allRows().find(row => row.key === key && !row.module) ?? null
    }

    function act(name: string): void {
        const inir = Quickshell.shellPath("scripts/inir")
        if (name === "wallpapers") Quickshell.execDetached([inir, "wallpaperSelector", "open"])
        else if (name === "nextWallpaper") Quickshell.execDetached([inir, "wallpaperSelector", "next"])
        else if (name === "editWidgets") root.editWidgets()
    }

    function editWidgets(): void {
        Quickshell.execDetached([Quickshell.shellPath("scripts/inir"), "background", "setEditMode", "true"])
        root.closeRequested()
    }

    // Restores NiHiL's own options; the shell's and the compositor's settings are left as they are.
    function restoreAll(): void {
        const updates = { "nihil.profile": root.factory("profile") }
        for (const row of Options.allRows().filter(item => !item.base && item.type !== "compositor" && item.type !== "action"))
            updates["nihil." + row.key] = root.factory(row.key)
        Config.setNestedValues(updates)
    }

    // The next or the previous page, round the ends.
    function stepPage(by: int): void {
        const at = Math.max(0, Options.pages.findIndex(item => item.id === root.pageId))
        root.goTo(Options.pages[(at + by + Options.pages.length) % Options.pages.length].id)
    }
    // Takes the keys to a page of the side and opens it.
    function enterPage(at: int): void {
        const entry = entries.itemAt(NihilStyle.clamp(at, 0, Options.pages.length - 1))
        if (!entry) return
        entry.forceActiveFocus()
        if (root.pageId !== entry.modelData.id || root.query.length > 0) root.goTo(entry.modelData.id)
        pages.keep(entry)
    }

    // A page by its id or its number; anything else leaves the page as it is.
    function goTo(page: var): void {
        const number = parseInt(page)
        const found = !isNaN(number) ? Options.pages[number] : Options.pages.find(item => item.id === String(page))
        if (!found)
            return
        search.clear()
        root.query = ""
        root.pageId = found.id
    }

    // Where Settings was left, for the overlay and the window alike: opened again within five minutes it comes back to
    // that page and spot; later it starts on its home.
    FileView {
        id: memory
        path: Directories.stateUserPath + "/nihil-settings.json"
        blockLoading: true
        blockWrites: true
        printErrors: false
    }
    function remember(): void {
        memory.setText(JSON.stringify({ page: root.pageId, scroll: body.item?.contentY ?? 0, at: Date.now() }))
    }
    function recall(): void {
        let kept = null
        try {
            kept = JSON.parse(memory.text())
        } catch (error) {
            return
        }
        if (!kept || Date.now() - Number(kept.at ?? 0) > 5 * 60 * 1000) return
        root.goTo(String(kept.page ?? ""))
        if (root.pageId === kept.page && Number(kept.scroll) > 0) body.item?.scrollTo?.(Number(kept.scroll))
    }

    function toggleMaximized(): void {
        const window = root.Window.window
        if (window)
            window.visibility = root.maximized ? Window.Windowed : Window.Maximized
    }

    focus: true

    // How NiHiL came: a fresh copy of its options, never written to.
    NihilConfigSchema { id: factoryValues }

    Component.onCompleted: CompositorConfig.ensure()

    // Ctrl+F searches from anywhere in here; Ctrl+Tab and Ctrl+Page Down walk the pages, with Shift or Page Up back.
    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.visible
        onActivated: search.take()
    }
    Shortcut {
        sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
        enabled: root.visible
        onActivated: root.stepPage(1)
    }
    Shortcut {
        sequences: ["Ctrl+Shift+Tab", "Ctrl+Backtab", "Ctrl+PgUp"]
        enabled: root.visible
        onActivated: root.stepPage(-1)
    }

    // Escape first closes what is open in here; then it goes on to whoever holds this view (the overlay closes).
    Keys.onEscapePressed: event => {
        if (menu.shown)
            menu.close()
        else if (root.query.length > 0)
            search.clear()
        else
            event.accepted = false
    }

    // The top of the sheet moves the window, and a double click fills the screen with it.
    WindowGrip {
        width: parent.width
        height: NihilStyle.s(76)
        enabled: root.windowed
        onMaximize: root.toggleMaximized()
    }

    // The side: the family's name, the search, and every page, on a plate of its own. The page on show wears the accent.
    Item {
        id: side
        width: Math.min(NihilStyle.s(268), Math.round(root.width * 0.33))
        height: parent.height

        Rectangle {
            anchors.fill: parent
            anchors.margins: NihilStyle.s(10)
            anchors.rightMargin: 0
            radius: NihilStyle.radiusWindow - NihilStyle.s(10)
            color: NihilStyle.fill
        }

        Row {
            x: NihilStyle.s(30)
            y: NihilStyle.s(28)
            height: NihilStyle.s(32)
            spacing: NihilStyle.s(12)
            NLogo {
                anchors.verticalCenter: parent.verticalCenter
                size: NihilStyle.s(20)
            }
            NText {
                anchors.verticalCenter: parent.verticalCenter
                text: "NiHiL"
                font.pixelSize: NihilStyle.textLarge
                font.weight: Font.DemiBold
            }
        }

        NField {
            id: search
            x: NihilStyle.s(20)
            y: NihilStyle.s(82)
            width: parent.width - NihilStyle.s(30)
            height: NihilStyle.s(40)
            radius: height / 2
            glyph: "search"
            glyphSize: NihilStyle.s(16)
            textSize: NihilStyle.textSmall
            textWeight: Font.Normal
            placeholder: Translation.tr("Search options")
            clearable: true
            onEdited: text => root.query = text
            // Down leaves the search: into what it found, or to the page on show in the side.
            onStepped: by => {
                if (by < 0) return
                if (root.query.length > 0) body.item?.nextItemInFocusChain(true)?.forceActiveFocus()
                else root.enterPage(Math.max(0, root.pageIndex))
            }
            onEntered: if (root.query.length > 0) body.item?.nextItemInFocusChain(true)?.forceActiveFocus()
        }

        NScroller {
            id: pages
            x: NihilStyle.s(20)
            y: NihilStyle.s(134)
            width: parent.width - NihilStyle.s(30)
            height: parent.height - y - NihilStyle.s(20)
            spacing: NihilStyle.s(2)

            Repeater {
                id: entries
                model: Options.pages

                delegate: MouseArea {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property bool here: root.query.length === 0 && root.pageId === entry.modelData.id
                    readonly property real lead: entry.modelData.heading ? NihilStyle.s(36) : 0

                    width: pages.innerWidth
                    height: NihilStyle.s(40) + entry.lead
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // The side is one stop for Tab, the page on show; the arrows walk the rest, so Tab goes on into the page.
                    activeFocusOnTab: root.pageId === entry.modelData.id
                    Accessible.role: Accessible.PageTab
                    Accessible.name: Translation.tr(entry.modelData.title)
                    Accessible.selected: entry.here
                    onClicked: {
                        search.clear()
                        root.query = ""
                        root.pageId = entry.modelData.id
                    }
                    // Up and Down open the page above or below; Up from the first goes back to the search.
                    Keys.onUpPressed: entry.index > 0 ? root.enterPage(entry.index - 1) : search.resume()
                    Keys.onDownPressed: root.enterPage(entry.index + 1)
                    Keys.onReturnPressed: root.goTo(entry.modelData.id)
                    Keys.onSpacePressed: root.goTo(entry.modelData.id)

                    // The pages of the computer itself start under their own quiet heading.
                    NText {
                        visible: entry.lead > 0
                        x: NihilStyle.s(14)
                        y: NihilStyle.s(12)
                        text: Translation.tr(entry.modelData.heading ?? "")
                        font.pixelSize: NihilStyle.textCaption
                        font.weight: Font.DemiBold
                        color: NihilStyle.textSecondary
                    }
                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: entry.lead
                        radius: NihilStyle.radiusSmall
                        color: entry.here ? Qt.alpha(NihilStyle.accent, 0.15) : NihilStyle.fillHover
                        visible: entry.here || entry.containsMouse
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    Rectangle {
                        visible: entry.here
                        x: 0
                        y: entry.lead + NihilStyle.s(10)
                        width: NihilStyle.s(3)
                        height: NihilStyle.s(20)
                        radius: width / 2
                        color: NihilStyle.accent
                    }
                    Item {
                        anchors.fill: parent
                        anchors.topMargin: entry.lead
                        NFocusRing { shown: entry.activeFocus; round: NihilStyle.radiusSmall }
                    }
                    NIcon {
                        id: glyph
                        x: NihilStyle.s(14)
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: entry.lead / 2
                        text: entry.modelData.glyph ?? "tune"
                        size: NihilStyle.s(18)
                        color: entry.here ? NihilStyle.accent : NihilStyle.textSecondary
                    }
                    NText {
                        anchors.left: glyph.right
                        anchors.leftMargin: NihilStyle.s(16)
                        anchors.right: parent.right
                        anchors.rightMargin: NihilStyle.s(10)
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: entry.lead / 2
                        text: Translation.tr(entry.modelData.title)
                        elide: Text.ElideRight
                        font.pixelSize: NihilStyle.textBody
                        color: entry.here ? NihilStyle.accent : entry.containsMouse ? NihilStyle.text : NihilStyle.textSecondary
                        font.weight: entry.here ? Font.DemiBold : Font.Medium
                    }
                }
            }
        }
    }

    Item {
        id: stage
        anchors.left: side.right
        anchors.leftMargin: NihilStyle.s(root.width < NihilStyle.s(850) ? 16 : 28)
        anchors.right: parent.right
        anchors.rightMargin: NihilStyle.s(root.width < NihilStyle.s(850) ? 16 : 28)
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        // The page's head; a search shows what it found in its place. Home leads with its own.
        PageBanner {
            id: banner
            y: NihilStyle.s(20)
            width: parent.width
            height: NihilStyle.s(root.height < NihilStyle.s(650) ? 112 : 144)
            visible: root.query.length > 0 || root.page.view !== "home"
            reserve: controls.width
            glyph: root.query.length > 0 ? "search" : root.page.glyph ?? "tune"
            title: root.query.length > 0 ? Translation.tr("Results") : Translation.tr(root.page.title)
            summary: root.query.length === 0 ? Translation.tr(root.page.summary ?? "")
                : root.found.length === 1 ? Translation.tr("1 option matches") : Translation.tr("%1 options match").arg(root.found.length)
            pageId: root.query.length > 0 ? "search" : root.pageId
        }

        // How Settings is held: over the desktop or in its own window, and closed from here in either.
        // A plate of their own keeps them readable over the banner and over Home's wallpaper.
        Rectangle {
            anchors.fill: controls
            anchors.margins: -NihilStyle.s(4)
            radius: height / 2
            color: Qt.alpha(NihilStyle.surface, 0.82)
            z: 1
        }
        Row {
            id: controls
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(18)
            y: NihilStyle.s(28)
            spacing: NihilStyle.s(2)
            z: 1

            NButton {
                icon: root.windowed ? "layers" : "open"
                tone: "transparent"
                Accessible.name: root.windowed ? Translation.tr("Open over the desktop") : Translation.tr("Open as a window")
                onClicked: root.windowed ? root.overlayRequested(root.pageIndex) : root.windowRequested(root.pageId)
            }
            NButton {
                visible: root.windowed
                icon: root.maximized ? "restore" : "maximize"
                tone: "transparent"
                Accessible.name: root.maximized ? Translation.tr("Restore") : Translation.tr("Maximize")
                onClicked: root.toggleMaximized()
            }
            NButton {
                icon: "close"
                tone: "transparent"
                Accessible.name: Translation.tr("Close")
                onClicked: root.closeRequested()
            }
        }

        Loader {
            id: body
            anchors.fill: parent
            anchors.topMargin: banner.visible ? banner.y + banner.height + NihilStyle.s(22) : NihilStyle.s(20)
            active: root.query.length === 0 || root.found.length > 0
            sourceComponent: root.query.length > 0 ? foundPage
                : root.page.view === "home" ? homePage
                : root.page.view === "profiles" ? profilesPage
                : root.page.view === "about" ? aboutPage
                : root.page.view === "widgets" ? widgetsPage : optionsPage
        }

        Column {
            anchors.centerIn: parent
            visible: root.query.length > 0 && root.found.length === 0
            spacing: NihilStyle.s(8)

            NIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "search_off"
                size: NihilStyle.s(32)
                color: NihilStyle.textTertiary
            }
            NText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Translation.tr("No option by that name")
                font.pixelSize: NihilStyle.textLarge
                font.weight: Font.Medium
            }
            NLabel {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Translation.tr("Try another word")
            }
        }
    }

    Component {
        id: widgetsPage
        WidgetsView { host: root }
    }
    Component {
        id: optionsPage
        OptionsPage {
            sections: root.page.sections
            host: root
            leadsWithLight: root.page.id === "appearance"
        }
    }
    Component {
        id: foundPage
        OptionsPage {
            sections: root.foundSections
            host: root
        }
    }
    Component {
        id: homePage
        HomeView {
            host: root
        }
    }
    Component {
        id: profilesPage
        ProfilesView {}
    }
    Component {
        id: aboutPage
        AboutView {
            host: root
        }
    }

    ChoiceMenu {
        id: menu
        anchors.fill: parent
        onPicked: value => menu.row?.write(value)
    }
}
