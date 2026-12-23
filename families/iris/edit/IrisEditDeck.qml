pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.shared.background.edit
import qs.modules.shared.background.widgets
import qs.modules.iris.style
import qs.modules.iris.settings
import qs.modules.iris.components
import qs.modules.iris.widgets

// The desk's one line, under the desktop: undo on the left, the way out on the right, and between them the body that
// becomes each tool. For the widgets, the wallpapers and the saved desktops it grows into a low row the desktop makes room
// for, so the whole desktop stays in view while something is put on it; Look, Island, Dock and Style open the card at the side
// (IrisEditInspector). The place a tool was picked from never moves: it closes where it opened.
// It also owns what arranging needs on this output: the stage, the keys, and the widgets' pictures and places.
Item {
    id: root

    property var screenData: null
    property Item ghostLayer: root
    // Room the side card takes from the desktop while an option page is open.
    property real sideReserve: 0

    readonly property real d: IrisStyle.density
    readonly property string outputName: root.screenData?.name ?? ""
    readonly property bool present: GlobalStates.widgetEditMode
    readonly property real presentation: presentSpring.value
    readonly property bool shown: root.presentation > 0.002
    readonly property bool holdsKeyboard: root.present && (GlobalStates.focusedScreen?.name ?? root.outputName) === root.outputName
        && !GlobalStates.searchOpen && !GlobalStates.settingsOverlayOpen && !GlobalStates.controlPanelOpen
    readonly property bool selecting: GlobalStates.selectedDesktopWidget.length > 0
    // Typing in a field (a search, a name, a widget's text row): the arrows, Delete and Undo are the field's.
    readonly property Item focusItem: root.Window.activeFocusItem
    readonly property bool typing: root.present && root.focusItem !== null && root.focusItem.cursorPosition !== undefined

    // ── The tools ──
    readonly property var pages: [
        { value: "widgets", label: Translation.tr("Widgets"), glyph: "widgets", form: "shelf" },
        { value: "wallpaper", label: Translation.tr("Wallpaper"), glyph: "wallpaper", form: "shelf" },
        { value: "presets", label: Translation.tr("Presets"), glyph: "dashboard_customize", form: "shelf" },
        { value: "look", label: Translation.tr("Look"), glyph: "opacity", form: "side", section: "desktop", only: true,
            order: ["Design", "Accents", "Material", "Legibility"] },
        { value: "bar", label: Translation.tr("Island"), glyph: "toolbar", form: "side", section: "bar", only: false, order: [] },
        { value: "dock", label: Translation.tr("Dock"), glyph: "dock_to_bottom", form: "side", section: "dock", only: false, order: ["Visibility", "Look", "Icons", "Apps"] },
        { value: "appearance", label: Translation.tr("Style"), glyph: "palette", form: "side", section: "appearance", only: true,
            order: ["Design", "Scheme", "Accent", "Faces", "Text", "Material", "Glass", "Shape", "Texture", "Frame"] }
    ]
    property string page: ""
    readonly property var pageDef: root.pages.find(entry => entry.value === root.page) ?? null
    readonly property string form: root.present ? root.pageDef?.form ?? "" : ""
    readonly property var sidePage: root.form === "side" ? root.pageDef : null
    // What the body last grew into, kept while it shrinks back.
    property string bodyPage: ""
    onPageChanged: {
        const form = root.pages.find(entry => entry.value === root.page)?.form ?? ""
        if (form === "shelf") root.bodyPage = root.page
        if (form.length > 0 && form !== "side") GlobalStates.clearDesktopWidgetSelection()
        else if (form === "side") root.closeControls()
        tilesLater.restart()
    }
    readonly property bool gallery: root.present && root.page === "widgets"
    onGalleryChanged: if (root.gallery) Qt.callLater(() => bodyLoader.item?.forceActiveFocus())
    // The gallery stays open while the desktop is worked on: the arrows and Delete belong to whichever was touched last,
    // and typing searches from either.
    readonly property bool galleryHeld: root.gallery && (bodyLoader.item?.activeFocus ?? false)
    property bool takingByKeys: false
    Connections {
        target: GlobalStates
        enabled: root.gallery
        function onSelectedDesktopWidgetChanged(): void { if (root.selecting && !root.takingByKeys) root.forceActiveFocus() }
    }
    Keys.onPressed: event => {
        if (!root.gallery || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || !/^[^\s\x00-\x1f\x7f]+$/.test(event.text)) return
        bodyLoader.item?.type(event.text)
        event.accepted = true
    }
    function toggle(page: string): void { root.page = root.page === page ? "" : page }

    function takeAskedPage(): void {
        const asked = GlobalStates.desktopShelfPage
        if (asked.length === 0 || !root.pages.some(entry => entry.value === asked)) return
        root.page = asked
        GlobalStates.desktopShelfPage = ""
    }
    function takeAskedSearch(): void {
        if (!GlobalStates.widgetSearchOpen || !root.holdsKeyboard) return
        GlobalStates.widgetSearchOpen = false
        root.page = "widgets"
        Qt.callLater(root.searchGallery)
    }
    function searchGallery(): void { bodyLoader.item?.focusSearch?.() }
    Connections {
        target: GlobalStates
        function onDesktopShelfPageChanged(): void { root.takeAskedPage() }
        function onWidgetSearchOpenChanged(): void { root.takeAskedSearch() }
    }

    Component.onCompleted: {
        DesktopEditStage.setSheetHost(root.outputName, true)
        // A desktop with nothing on it opens on what can go there.
        if (root.enabledCount === 0) root.page = "widgets"
        root.takeAskedPage()
        root.takeAskedSearch()
        enterTimer.start()
        root.prepare()
    }
    Component.onDestruction: {
        DesktopEditStage.setSheetHost(root.outputName, false)
        DesktopEditStage.setAside(root.outputName, 0, 0)
        DesktopEditStage.setStage(root.outputName, 0, 0, 0)
        DesktopEditStage.setTiles(root.outputName, null)
        DesktopEditStage.setBin(root.outputName, Qt.rect(0, 0, 0, 0))
        if (!root.present) DesktopEditStage.unpark()
    }

    // ── Keys ──
    signal sideSearchAsked()
    // Answers whether the side card had a search to step out of.
    property var sideStepBack: () => false
    function closeControls(): void {
        if (DesktopEditStage.inspected?.widget) DesktopEditStage.inspected.widget.closeQuickControls()
    }
    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.holdsKeyboard
        onActivated: {
            if (root.form === "side") { root.sideSearchAsked(); return }
            root.page = "widgets"
            Qt.callLater(root.searchGallery)
        }
    }
    // One step at a time: what is being typed or asked, the widget's card, the open tool, the chosen widget, the mode.
    Shortcut {
        sequence: "Escape"
        enabled: root.holdsKeyboard
        onActivated: {
            if (bodyLoader.item?.stepBack?.()) return
            if (DesktopEditStage.inspected?.output === root.outputName) root.closeControls()
            else if (root.form === "side" && root.sideStepBack()) return
            else if (root.page.length > 0) root.page = ""
            else if (root.selecting) GlobalStates.clearDesktopWidgetSelection()
            else DesktopEditHistory.requestClose()
        }
    }
    Shortcut { sequences: [StandardKey.Undo]; enabled: root.holdsKeyboard && !root.typing; onActivated: DesktopEditHistory.undo() }
    Shortcut { sequences: [StandardKey.Redo, "Ctrl+Y"]; enabled: root.holdsKeyboard && !root.typing; onActivated: DesktopEditHistory.redo() }
    readonly property bool nudging: root.holdsKeyboard && root.selecting && !root.typing && !root.galleryHeld
    Shortcut { sequence: "Left"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(-1, 0) }
    Shortcut { sequence: "Right"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(1, 0) }
    Shortcut { sequence: "Up"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, -1) }
    Shortcut { sequence: "Down"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, 1) }
    Shortcut { sequence: "Shift+Left"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(-10, 0) }
    Shortcut { sequence: "Shift+Right"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(10, 0) }
    Shortcut { sequence: "Shift+Up"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, -10) }
    Shortcut { sequence: "Shift+Down"; enabled: root.nudging; onActivated: GlobalStates.desktopWidgetNudge(0, 10) }
    Shortcut {
        sequences: [StandardKey.Delete, "Backspace"]
        enabled: root.nudging
        onActivated: {
            const key = GlobalStates.selectedDesktopWidget
            if (key.length > 0) {
                const pureKey = key.includes("::") ? key.split("::")[1] : key
                root.removeWidget(pureKey, null)
            }
        }
    }


    // ── Geometry ──
    readonly property real edge: Math.round(16 * root.d)
    readonly property real lineHeight: Math.round(52 * root.d)
    readonly property real gap: Math.round(12 * root.d)
    readonly property real grow: Math.max(0, Math.min(1, root.presentation))
    readonly property real lineY: Math.round(root.height - root.edge - root.lineHeight + (1 - root.grow) * (root.lineHeight + root.edge + 20))
    // The floor what floats over the desktop keeps clear of.
    readonly property real floor: root.height - root.edge - root.lineHeight - root.gap - Math.round(heightSpring.value)
    readonly property real podWidth: Math.max(startPod.width, endKeys.width + 2 * root.inset)
    readonly property real inset: Math.round(8 * root.d)
    readonly property real middle: Math.max(240, root.width - 2 * (root.edge + root.podWidth + root.gap))
    // Names give way to their glyphs before anything runs into the keys beside them.
    readonly property bool compact: fullTabs.width + 2 * root.inset > root.middle
    readonly property real tabsWidth: tabs.implicitWidth + 2 * root.inset

    readonly property bool grown: root.form === "shelf"
    readonly property real stripHeight: Math.round(Math.max(132 * root.d, Math.min(176 * root.d, root.height * 0.16)))
    // The gallery adds its head to the row, and a little more for the names.
    readonly property real galleryHeight: Math.round(Math.max(184 * root.d, Math.min(228 * root.d, root.height * 0.21)))
    readonly property real shelfHeight: root.bodyPage === "widgets" ? root.galleryHeight : root.stripHeight
    IrisSpring { id: widthSpring; surface: "panels"; intent: "auto"; epsilon: 0.2; animate: root.shown
        to: root.grown ? root.middle : root.tabsWidth }
    IrisSpring { id: heightSpring; surface: "panels"; intent: "auto"; epsilon: 0.2; minimum: 0; animate: root.shown
        to: root.grown ? root.shelfHeight : 0 }
    IrisSpring { id: sideSpring; surface: "panels"; intent: "auto"; minimum: 0; to: root.form === "side" ? 1 : 0 }
    readonly property real opened: Math.max(0, Math.min(1, heightSpring.value / Math.max(1, root.shelfHeight)))
    readonly property rect body: {
        const h = root.lineHeight + Math.round(heightSpring.value)
        const w = Math.round(widthSpring.value)
        return Qt.rect(Math.round((root.width - w) / 2), root.lineY + root.lineHeight - h, w, h)
    }
    readonly property rect startBody: Qt.rect(root.edge, root.lineY, startPod.width, root.lineHeight)
    readonly property real endWidth: endPod.width
    readonly property rect endBody: Qt.rect(root.width - root.edge - root.endWidth, root.lineY, root.endWidth, root.lineHeight)
    readonly property var bodies: root.shown ? [root.body, root.startBody, root.endBody] : []
    readonly property var fieldShapes: root.bodies.map((at, i) => ({
        x: at.x, y: at.y, width: at.width, height: at.height,
        radius: Math.min(at.height / 2, i === 0 ? Math.max(IrisStyle.radiusSheet, IrisStyle.capsule(root.lineHeight) * (1 - root.opened)) : IrisStyle.capsule(root.lineHeight)),
        fuse: 0, paints: true, id: "editdeck" + i, joins: "", frost: Math.min(1, root.presentation * 1.4)
    }))

    readonly property var stageNow: [root.outputName, Math.max(0, Math.min(1.15, root.presentation)), 0,
        root.lineHeight + root.edge + Math.round(heightSpring.value), Math.round(sideSpring.value * root.sideReserve)]
    // A widget let go over the open gallery comes off the desktop.
    readonly property rect bin: root.gallery ? root.body : Qt.rect(0, 0, 0, 0)
    onBinChanged: DesktopEditStage.setBin(root.outputName, root.bin)
    onStageNowChanged: {
        DesktopEditStage.setAside(root.outputName, 0, root.stageNow[4])
        DesktopEditStage.setStage(root.stageNow[0], root.stageNow[1], root.stageNow[2], root.stageNow[3])
    }
    readonly property bool parks: root.present && (GlobalStates.focusedScreen?.name ?? root.outputName) === root.outputName
    onParksChanged: if (root.parks) DesktopEditStage.park(root.outputName)
    readonly property bool settledHome: !root.present && root.presentation < 0.04
    onSettledHomeChanged: if (root.settledHome) DesktopEditStage.unpark()

    IrisSpring {
        id: presentSpring
        surface: "panels"
        to: root.entered && root.present ? 1 : 0
        intent: "auto"
        minimum: 0
    }
    property bool entered: false
    Timer { id: enterTimer; interval: 0; onTriggered: root.entered = true }

    readonly property string look: (IrisStyle.light ? "light" : "dark") + "-" + IrisDesign.current
    onLookChanged: if (root.present) DesktopEditStage.look = root.look
    onPresentChanged: {
        if (root.present) root.prepare()
        else root.page = ""
        tilesLater.restart()
    }
    function prepare(): void {
        DesktopEditStage.look = root.look
        Quickshell.execDetached(["mkdir", "-p", DesktopEditStage.pictureDir])
    }

    // Categories and fuzzy-searchable widget entries (built-in + Hub custom widgets).
    readonly property var categoryNames: ({
        today: Translation.tr("Today"),
        media: Translation.tr("Media"),
        system: Translation.tr("System"),
        notes: Translation.tr("Notes"),
        decor: Translation.tr("Decor")
    })
    readonly property var allEntries: {
        const list = IrisFaceData.galleryEntries.concat(IrisFaceData.otherEntries).map(entry => {
            const cat = DesktopWidgetRegistry.categoryOf(entry.key)
            return IrisSearch.prepare({
                key: entry.key,
                glyph: entry.glyph,
                name: entry.label,
                english: entry.english ?? entry.label,
                tint: entry.tint,
                category: cat,
                words: [entry.key, DesktopWidgetRegistry.keywordsOf(entry.key), root.categoryNames[cat] ?? cat].join(" ")
            })
        })
        for (const custom of (CustomWidgets.ready ? CustomWidgets.widgets : [])) {
            const cat = DesktopWidgetRegistry.customCategory(custom)
            list.push(IrisSearch.prepare({
                key: "custom." + custom.id,
                glyph: custom.icon || "widgets",
                name: custom.name,
                english: custom.name,
                tint: DesktopWidgetRegistry.customTint,
                category: cat,
                words: DesktopWidgetRegistry.customWords(custom)
            }))
        }
        return list
    }
    readonly property var categories: DesktopWidgetRegistry.categoryOrder
        .filter(id => root.allEntries.some(entry => entry.category === id))
    readonly property int enabledCount: {
        Config.revision
        let n = 0
        for (const entry of root.allEntries) if (root.widgetEnabled(entry.key)) n++
        return n
    }
    function widgetEnabled(key: string): bool {
        Config.revision
        return DesktopWidgetLayout.enabled(root.outputName, key, Config.getNestedValue("background.widgets." + key + ".enable", false))
    }

    // Taken in the gallery: the widget is seen landing, chosen, its keys at hand, and the row waits for the next. One
    // already out is pointed at.
    function choose(key: string, byKeys: bool): void {
        root.takingByKeys = byKeys
        GlobalStates.selectDesktopWidget(root.outputName + "::" + key)
        root.takingByKeys = false
    }
    function take(tile: Item, byKeys: bool): void {
        const id = root.outputName + "::" + tile.key
        if (tile.on) DesktopArrange.ping(root.outputName, id)
        else DesktopEditStage.arrive(root.outputName, tile.key, null, bodyLoader.item.tileRect(tile))
        root.choose(tile.key, byKeys)
    }
    readonly property rect homeRect: {
        const at = root.body
        const side = Math.round(root.lineHeight * 0.7)
        return Qt.rect(at.x + root.inset, root.lineY + Math.round((root.lineHeight - side) / 2), side, side)
    }
    function removeWidget(key: string, to: var): void {
        if (!root.widgetEnabled(key)) return
        if (GlobalStates.selectedDesktopWidget === root.outputName + "::" + key)
            GlobalStates.clearDesktopWidgetSelection()
        DesktopEditStage.depart(root.outputName, key, to ?? root.homeRect)
    }
    function clearAllWidgets(): void {
        GlobalStates.clearDesktopWidgetSelection()
        for (const entry of root.allEntries)
            if (root.widgetEnabled(entry.key)) DesktopEditStage.depart(root.outputName, entry.key, root.homeRect)
    }
    // Where a widget taken off the desktop shrinks into: its picture in the open gallery, else the gallery's own key.
    function publishTiles(): void {
        if (!root.present) {
            DesktopEditStage.setTiles(root.outputName, null)
            return
        }
        const out = {}
        for (const entry of root.allEntries) out[entry.key] = root.homeRect
        if (root.gallery && bodyLoader.item?.tiles)
            for (const tile of bodyLoader.item.tiles()) out[tile.key] = bodyLoader.item.tileRect(tile)
        DesktopEditStage.setTiles(root.outputName, out)
    }
    Timer { id: tilesLater; interval: 240; onTriggered: root.publishTiles() }
    onShownChanged: tilesLater.restart()
    onHomeRectChanged: tilesLater.restart()

    // Every widget's picture: its own while it is out, its last look on disk, or one made once off screen.
    WidgetPortraits {
        id: pictures
        keys: root.allEntries.map(entry => entry.key)
        outputName: root.outputName
        screenWidth: root.width
        screenHeight: root.height
    }
    WidgetCarry {
        id: grip
        outputName: root.outputName
        ghostLayer: root.ghostLayer
        density: root.d
        durationFor: value => IrisStyle.duration(value)
        morphCurve: IrisStyle.morphCurve
        feedbackEasing: IrisStyle.feedbackEasing
        plate: IrisStyle.surfaceHighOpaque
        line: IrisStyle.hairlineStrong
        overShelf: at => at.y >= root.body.y
        onLanded: tile => root.choose(tile.key, false)
    }

    component Tab: IrisButton {
        id: tab
        required property var modelData
        property bool bare: false
        implicitWidth: tab.bare ? Math.round(42 * root.d) : tabRow.implicitWidth + Math.round(24 * root.d)
        implicitHeight: root.lineHeight - 2 * root.inset
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        quiet: true
        Accessible.name: tab.modelData.label
        Row {
            id: tabRow
            anchors.centerIn: parent
            spacing: Math.round(8 * root.d)
            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                text: tab.modelData.glyph
                fill: tab.selected ? 1 : 0
                iconSize: Math.round(18 * root.d)
                color: tab.foreground
            }
            IrisText {
                visible: !tab.bare
                anchors.verticalCenter: parent.verticalCenter
                text: tab.modelData.label
                color: tab.foreground
                font.pixelSize: IrisStyle.typeLabel
                font.weight: IrisStyle.weight(tab.selected ? Font.DemiBold : Font.Medium)
            }
        }
        Loader {
            anchors.fill: parent
            active: tab.bare
            sourceComponent: StyledToolTip { text: tab.modelData.label; position: "top"; extraVisibleCondition: tab.buttonHovered }
        }
    }
    component Key: IrisIconButton {
        implicitWidth: root.lineHeight - 2 * root.inset
        implicitHeight: implicitWidth
        buttonRadius: IrisStyle.capsule(height)
        buttonRadiusPressed: buttonRadius
        iconSize: Math.round(19 * root.d)
        opacity: enabled ? 1 : 0.35
        tooltip: Accessible.name
        tooltipPosition: "top"
    }

    // ── What the body grew into ──
    Item {
        x: root.body.x
        y: root.body.y
        width: root.body.width
        height: Math.max(0, root.body.height - root.lineHeight)
        clip: true
        opacity: IrisStyle.contentAt(root.opened)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel => wheel.accepted = true }
        Loader {
            id: bodyLoader
            readonly property real pad: Math.round(16 * root.d)
            active: root.bodyPage.length > 0 && (root.opened > 0.002 || root.grown)
            x: Math.round((parent.width - width) / 2)
            y: parent.height - height
            width: root.middle - 2 * bodyLoader.pad
            height: root.shelfHeight - bodyLoader.pad
            sourceComponent: root.bodyPage === "wallpaper" ? wallpaperPage : root.bodyPage === "presets" ? presetsPage : root.bodyPage === "widgets" ? galleryPage : null
        }
    }
    Component {
        id: galleryPage
        IrisEditGallery {
            entries: root.allEntries
            categories: root.categories
            categoryNames: root.categoryNames
            enabledCount: root.enabledCount
            enabledOf: key => root.widgetEnabled(key)
            portraits: pictures
            carrier: grip
            ghostLayer: root.ghostLayer
            receiving: DesktopEditStage.binned === root.outputName
            onTaken: (tile, byKeys) => root.take(tile, byKeys)
            onPutBack: tile => root.removeWidget(tile.key, tileRect(tile))
            onCleared: root.clearAllWidgets()
            onSettled: tilesLater.restart()
            Component.onCompleted: forceActiveFocus()
        }
    }
    Component {
        id: wallpaperPage
        IrisEditWallpaperStrip {
            screenData: root.screenData
            presentation: 1
            marginTop: ringPad
            sidePad: 0
            thumbH: Math.round(height - 2 * ringPad)
            aspect: Math.max(1.2, Math.min(2.4, root.width / Math.max(1, root.height)))
            thumbCorner: IrisStyle.radiusTile
            tooltipPosition: "top"
        }
    }
    Component {
        id: presetsPage
        IrisEditPresets {
            function stepBack(): bool {
                if (naming.length === 0) return false
                naming = ""
                return true
            }
            outputName: root.outputName
            screenWidth: root.width
            screenHeight: root.height
            pictureOf: key => pictures.url(key)
        }
    }

    // ── The line ──
    Item {
        id: line
        y: root.lineY
        width: root.width
        height: root.lineHeight
        visible: root.shown
        opacity: Math.min(1, root.presentation * 1.4)
        MouseArea { x: root.startBody.x; width: root.startBody.width; height: parent.height }
        MouseArea { x: root.endBody.x; width: root.endBody.width; height: parent.height }
        MouseArea { x: root.body.x; width: root.body.width; height: parent.height }

        Item {
            id: startPod
            x: root.edge
            width: startKeys.implicitWidth + 2 * root.inset
            height: parent.height
            Row {
                id: startKeys
                x: root.inset
                y: root.inset
                spacing: Math.round(2 * root.d)
                Key {
                    materialIcon: "undo"
                    enabled: DesktopEditHistory.canUndo
                    Accessible.name: Translation.tr("Undo")
                    onClicked: DesktopEditHistory.undo()
                }
                Key {
                    materialIcon: "redo"
                    enabled: DesktopEditHistory.canRedo
                    Accessible.name: Translation.tr("Redo")
                    onClicked: DesktopEditHistory.redo()
                }
                Key {
                    readonly property bool snaps: Config.options?.background?.widgets?.editGrid?.snap ?? true
                    materialIcon: "grid_4x4"
                    selected: snaps
                    Accessible.name: Translation.tr("Snap to grid")
                    Accessible.checkable: true
                    Accessible.checked: snaps
                    onClicked: Config.setNestedValue("background.widgets.editGrid.snap", !snaps)
                }
                Key {
                    materialIcon: "settings"
                    Accessible.name: Translation.tr("Settings")
                    onClicked: {
                        DesktopEditHistory.finish()
                        GlobalStates.settingsOverlayRequestedKey = "desktop"
                        GlobalStates.settingsOverlayOpen = true
                    }
                }
            }
        }

        Row {
            id: tabs
            x: Math.round((parent.width - width) / 2)
            y: root.inset
            spacing: Math.round(2 * root.d)
            Repeater {
                model: root.pages
                delegate: Tab {
                    bare: root.compact
                    selected: root.page === modelData.value
                    onClicked: root.toggle(modelData.value)
                }
            }
        }
        // The names' full width, whether or not they fit.
        Row {
            id: fullTabs
            visible: false
            spacing: tabs.spacing
            Repeater { model: root.pages; delegate: Tab { enabled: false } }
        }

        Item {
            id: endPod
            readonly property string said: DesktopEditHistory.exitPending ? Translation.tr("Unsaved · Done saves") : DesktopEditHistory.notice
            width: endKeys.width + 2 * root.inset + (notice.visible ? notice.width + Math.round(14 * root.d) : 0)
            height: parent.height
            x: root.endBody.x
            IrisText {
                id: notice
                x: root.inset + Math.round(10 * root.d)
                anchors.verticalCenter: parent.verticalCenter
                visible: endPod.said.length > 0 && width > 60 * root.d
                width: Math.min(implicitWidth, Math.max(0, root.width - root.edge - endKeys.width - 2 * root.inset - Math.round(14 * root.d) - root.gap - root.body.x - root.body.width))
                text: endPod.said
                elide: Text.ElideRight
                color: IrisStyle.textSecondary
                font.pixelSize: IrisStyle.typeMeta
            }
            Row {
                id: endKeys
                x: endPod.width - width - root.inset
                y: root.inset
                spacing: Math.round(4 * root.d)
                IrisButton {
                    implicitHeight: root.lineHeight - 2 * root.inset
                    buttonRadius: IrisStyle.capsule(height)
                    buttonRadiusPressed: buttonRadius
                    quiet: true
                    text: Translation.tr("Cancel")
                    enabled: DesktopEditHistory.changed
                    opacity: enabled ? 1 : 0.4
                    onClicked: DesktopEditHistory.cancel()
                }
                IrisButton {
                    implicitHeight: root.lineHeight - 2 * root.inset
                    implicitWidth: Math.max(Math.round(84 * root.d), contentItem.implicitWidth + Math.round(32 * root.d))
                    buttonRadius: IrisStyle.capsule(height)
                    buttonRadiusPressed: buttonRadius
                    text: Translation.tr("Done")
                    emphasized: true
                    onClicked: DesktopEditHistory.finish()
                }
            }
        }
    }
}
