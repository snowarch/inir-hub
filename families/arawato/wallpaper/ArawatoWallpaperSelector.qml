pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

PanelWindow {
    id: win

    readonly property var targetScreen: {
        const name = GlobalStates.wallpaperSelectorTargetMonitor ?? ""
        return (name.length > 0 ? Quickshell.screens.find(s => s.name === name) : null) ?? GlobalStates.focusedScreen ?? Quickshell.screens[0]
    }
    readonly property string monitorName: {
        if (!(Config.options?.background?.multiMonitor?.enable ?? false)) return ""
        const gsTarget = GlobalStates.wallpaperSelectorTargetMonitor ?? ""
        return gsTarget.length > 0 ? gsTarget : (targetScreen?.name ?? "")
    }

    screen: targetScreen
    readonly property bool selectorOpen: GlobalStates.wallpaperSelectorOpen
        || GlobalStates.coverflowSelectorOpen
        || GlobalStates.wallpaperLauncherOpen

    function closeSelector(): void {
        GlobalStates.wallpaperSelectorOpen = false
        GlobalStates.coverflowSelectorOpen = false
        GlobalStates.wallpaperLauncherOpen = false
    }

    visible: win.selectorOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:arawato-wallpaper-selector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }

    property string viewMode: ArawatoStyle.cfg?.background?.wallpaperMode ?? "reel"
    property string applyTarget: ArawatoStyle.cfg?.background?.wallpaperTarget ?? "main"
    property string sourceTab: "library"
    property string query: ""
    property int selectedIndex: 0
    property var libraryFiles: []
    property bool folderDirty: true

    readonly property string homePath: String(Quickshell.env("HOME") ?? "").replace(/\/+$/, "")
    readonly property string folderPath: String(Wallpapers.effectiveDirectory ?? "").replace(/\/+$/, "") || "/"
    readonly property string folderName: folderPath === Wallpapers.wallpapersHome
        ? "WALLPAPERS"
        : (folderPath === homePath ? "HOME" : (folderPath.split("/").pop() || "/").toUpperCase())

    function readFolder(): void {
        if (!win.visible) { win.folderDirty = true; return }
        const model = Wallpapers.folderModel
        if (!Wallpapers.folderModelReady || !model) { folderPoll.restart(); return }
        const files = []
        for (let i = 0; i < model.count; i++) {
            if (model.get(i, "fileIsDir")) continue
            const p = String(model.get(i, "filePath") ?? "")
            const n = String(model.get(i, "fileName") ?? "")
            if (p.length === 0) continue
            const m = model.get(i, "fileModified")
            files.push({ key: p, path: p, title: n.replace(/\.[^.]+$/, "") || n, video: Wallpapers.isVideoFile(p), gif: n.toLowerCase().endsWith(".gif"), time: m ? Number(m.getTime()) || 0 : 0 })
        }
        files.sort((a, b) => b.time - a.time)
        win.libraryFiles = files
        win.folderDirty = false
        if (win.selectedIndex >= win.entries.length) win.selectedIndex = Math.max(0, win.entries.length - 1)
    }

    readonly property var entries: {
        const words = win.query.toLowerCase().trim().split(/\s+/).filter(Boolean)
        const base = win.sourceTab === "favorites"
            ? (Wallpapers.favorites ?? []).filter(f => String(f?.path ?? "").length > 0).map(f => ({
                key: String(f.key ?? f.path),
                path: String(f.path),
                title: String(f.title || String(f.path).split("/").pop().replace(/\.[^.]+$/, "")),
                video: Boolean(f.video || Wallpapers.isVideoFile(f.path)),
                gif: String(f.path).toLowerCase().endsWith(".gif"),
                time: Number(f.added ?? 0)
            }))
            : win.libraryFiles
        if (words.length === 0) return base
        return base.filter(e => words.every(w => (e.title + " " + e.path).toLowerCase().includes(w)))
    }

    readonly property int count: entries.length
    readonly property var selected: count > 0 ? (entries[Math.max(0, Math.min(count - 1, selectedIndex))] ?? null) : null

    function select(idx: int): void { if (count > 0) selectedIndex = Math.max(0, Math.min(count - 1, idx)) }
    function move(step: int): void { select(selectedIndex + step) }
    function setViewMode(mode: string): void { viewMode = mode; ArawatoStyle.setConfigValue("background.wallpaperMode", mode) }

    function cycleApplyTarget(): void {
        const order = ["main", "backdrop", "both"]
        const next = order[(order.indexOf(applyTarget) + 1) % order.length]
        applyTarget = next
        ArawatoStyle.setConfigValue("background.wallpaperTarget", next)
        GlobalStates.wallpaperSelectionTarget = (next === "backdrop") ? "backdrop" : "main"
    }

    function targetLabel(): string {
        if (applyTarget === "backdrop") return "TELÓN (MOD+TAB)"
        if (applyTarget === "both") return "AMBOS (MAIN + TELÓN)"
        return "GENERAL (MAIN)"
    }

    function applyEntry(entry: var): void {
        if (!entry || !entry.path) return
        const dark = Appearance.m3colors.darkmode
        if (applyTarget === "both") {
            Wallpapers.applySelectionTarget(entry.path, "main", dark, monitorName)
            Wallpapers.applySelectionTarget(entry.path, "backdrop", dark, monitorName)
        } else {
            Wallpapers.applySelectionTarget(entry.path, applyTarget, dark, monitorName)
        }
        win.closeSelector()
    }

    Connections {
        target: Wallpapers.folderModel
        enabled: win.visible
        function onCountChanged(): void { folderPoll.restart() }
        function onStatusChanged(): void { folderPoll.restart() }
    }

    Connections {
        target: Wallpapers
        function onFolderModelReadyChanged(): void { if (win.visible) folderPoll.restart(); else win.folderDirty = true }
        function onDirectoryChanged(): void {
            win.selectedIndex = 0
            if (win.visible) { Wallpapers.generateThumbnail("large"); folderPoll.restart() }
            else { win.folderDirty = true }
        }
    }

    Timer { id: folderPoll; interval: 40; onTriggered: win.readFolder() }

    onVisibleChanged: {
        if (visible) {
            if (GlobalStates.wallpaperSelectionTarget === "backdrop" && applyTarget !== "both") applyTarget = "backdrop"
            else GlobalStates.wallpaperSelectionTarget = (applyTarget === "backdrop") ? "backdrop" : "main"
            Wallpapers.generateThumbnail("large")
            if (folderDirty || libraryFiles.length === 0) readFolder()
            keyScope.forceActiveFocus()
        } else {
            folderPoll.stop()
        }
    }

    Component.onCompleted: {
        if (visible) { Wallpapers.generateThumbnail("large"); readFolder(); keyScope.forceActiveFocus() }
    }

    component TuiChip: Rectangle {
        id: chip
        property string label: ""
        property bool active: false
        property bool accentBorder: false
        signal clicked()

        implicitWidth: cTxt.implicitWidth + 14
        implicitHeight: 24
        color: cMa.containsMouse ? ArawatoStyle.crimson : (chip.active ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
        border.width: 1
        border.color: (chip.active || chip.accentBorder || cMa.containsMouse) ? ArawatoStyle.crimson : ArawatoStyle.dim

        Text {
            id: cTxt
            anchors.centerIn: parent
            text: chip.label
            color: (chip.active || cMa.containsMouse) ? ArawatoStyle.bone : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: chip.active
        }

        MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.04, 0.04, 0.04, 0.78) // literal: dark modal backdrop scrim
        MouseArea { anchors.fill: parent; onClicked: win.closeSelector() }
    }

    Rectangle {
        id: keyScope
        focus: true
        anchors.centerIn: parent
        width: Math.min(1180, win.width - 48)
        height: Math.min(540, win.height - 110)
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.crimson

        Rectangle { visible: ArawatoStyle.glowEnabled; anchors.fill: parent; anchors.margins: -2; color: "transparent"; border.width: 2; border.color: ArawatoStyle.neonGlow }
        MouseArea { anchors.fill: parent }

        Keys.onPressed: event => {
            const ctrlAltT = (event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.AltModifier) && event.key === Qt.Key_T
            if (event.key === Qt.Key_Escape || ctrlAltT) { win.closeSelector(); event.accepted = true }
            else if (event.key === Qt.Key_Left) { win.move(-1); event.accepted = true }
            else if (event.key === Qt.Key_Right) { win.move(1); event.accepted = true }
            else if (event.key === Qt.Key_Up) { win.move(win.viewMode === "grid" ? -4 : -1); event.accepted = true }
            else if (event.key === Qt.Key_Down) { win.move(win.viewMode === "grid" ? 4 : 1); event.accepted = true }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { win.applyEntry(win.selected); event.accepted = true }
            else if (event.key === Qt.Key_Tab) { win.cycleApplyTarget(); event.accepted = true }
        }

        Rectangle {
            anchors.top: parent.top; anchors.topMargin: -9; anchors.left: parent.left; anchors.leftMargin: 14
            width: hdrTxt.implicitWidth + 12; height: 18; color: ArawatoStyle.carbon
            Text { id: hdrTxt; anchors.centerIn: parent; text: "┤ " + Translation.tr("WALLPAPER SELECTOR") + " // " + (win.sourceTab === "favorites" ? Translation.tr("FAVOURITES") : win.folderName) + " ├"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
        }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 16; spacing: 10

            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: win.selected ? ("[" + (win.selectedIndex + 1) + "/" + win.count + "] " + win.selected.title + (win.selected.video ? "  [▶ VIDEO]" : (win.selected.gif ? "  [GIF]" : ""))) : "SIN WALLPAPERS EN ESTA CARPETA"
                    color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true; elide: Text.ElideRight
                }
                TuiChip { label: Translation.tr("TARGET") + ": [" + win.targetLabel() + "]"; active: true; accentBorder: true; onClicked: win.cycleApplyTarget() }
                TuiChip { label: Translation.tr("[APPLY ↵]"); accentBorder: true; onClicked: win.applyEntry(win.selected) }
                TuiChip { label: "[×]"; onClicked: win.closeSelector() }
            }

            Item {
                Layout.fillWidth: true; Layout.fillHeight: true

                Loader {
                    anchors.fill: parent
                    active: win.visible && win.viewMode === "reel"
                    sourceComponent: WallpaperReelView {
                        entries: win.entries; selectedIndex: win.selectedIndex; applyTarget: win.applyTarget; monitorName: win.monitorName
                        onItemSelected: idx => win.select(idx)
                        onItemApplied: entry => win.applyEntry(entry)
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: win.visible && win.viewMode === "gallery"
                    sourceComponent: WallpaperGalleryView {
                        entries: win.entries; selected: win.selected; selectedIndex: win.selectedIndex
                        onItemSelected: idx => win.select(idx)
                        onItemApplied: entry => win.applyEntry(entry)
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: win.visible && win.viewMode === "grid"
                    sourceComponent: WallpaperGridView {
                        entries: win.entries; selectedIndex: win.selectedIndex
                        onItemSelected: idx => win.select(idx)
                        onItemApplied: entry => win.applyEntry(entry)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 6
                TuiChip { label: "⌂"; active: win.sourceTab === "library" && win.folderPath === win.homePath; onClicked: { win.sourceTab = "library"; Wallpapers.setDirectory(win.homePath) } }
                TuiChip { label: Translation.tr("PICTURES"); active: win.sourceTab === "library" && win.folderPath === (win.homePath + "/Pictures"); onClicked: { win.sourceTab = "library"; Wallpapers.setDirectory(win.homePath + "/Pictures") } }
                TuiChip { label: Translation.tr("WALLPAPERS"); active: win.sourceTab === "library" && win.folderPath === Wallpapers.wallpapersHome; onClicked: { win.sourceTab = "library"; Wallpapers.setDirectory(Wallpapers.wallpapersHome) } }
                TuiChip { label: "↑"; onClicked: { win.sourceTab = "library"; Wallpapers.navigateUp() } }
                TuiChip { label: Translation.tr("★ FAV"); active: win.sourceTab === "favorites"; onClicked: { win.sourceTab = "favorites"; win.selectedIndex = 0 } }

                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: searchInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                        Text { text: "⌕"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                        TextInput {
                            id: searchInput; Layout.fillWidth: true; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; selectByMouse: true
                            onTextChanged: { win.query = text; win.selectedIndex = 0 }
                            Keys.onEscapePressed: keyScope.forceActiveFocus()
                            Text { visible: searchInput.text.length === 0; text: Translation.tr("FILTER WALLPAPERS..."); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                        }
                    }
                }

                TuiChip { label: "🎲"; onClicked: { if (win.count > 0) { win.select(Math.floor(Math.random() * win.count)); win.applyEntry(win.selected) } } }
                TuiChip { label: Translation.tr("/// REEL"); active: win.viewMode === "reel"; onClicked: win.setViewMode("reel") }
                TuiChip { label: Translation.tr("◫ GALLERY"); active: win.viewMode === "gallery"; onClicked: win.setViewMode("gallery") }
                TuiChip { label: Translation.tr("⊞ GRID"); active: win.viewMode === "grid"; onClicked: win.setViewMode("grid") }
            }
        }
    }
}
