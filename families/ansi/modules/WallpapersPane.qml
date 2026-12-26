pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.ansi.style
import qs.modules.ansi.state

// The folder on the left; on the right the picture under the cursor, written in cells until it is looked at.
Pane {
    id: root
    readonly property string words: find.text.trim().toLowerCase()
    readonly property string folder: String(Wallpapers.effectiveDirectory ?? "").replace(/\/+$/, "")
    property bool hearts: false     // the ones kept with a heart, instead of the folder
    readonly property var favorites: Wallpapers.favorites.map(entry => String(entry.path ?? "")).filter(path => path.length > 0)
    readonly property var lines: [{ up: true }]
        .concat(root.hearts || root.favorites.length === 0 ? [] : [{ hearts: true }])
        .concat(root.hearts ? [] : (Wallpapers.folders ?? []).filter(path => root.fits(path)).map(path => ({ folder: true, path })))
        .concat((root.hearts ? root.favorites : Wallpapers.wallpapers ?? []).filter(path => root.fits(path)).map(path => ({ path })))
    readonly property var here: root.lines[list.currentIndex] ?? null
    readonly property string picture: root.here && !root.here.folder && root.here.path ? root.here.path : ""
    property string shown: Wallpapers.effectiveWallpaperPath
    readonly property int listCols: Math.max(24, Math.min(38, Math.floor(root.cols * 0.32)))
    // The catalogs of the web instead of the folder.
    property bool online: false
    Component.onDestruction: AnsiState.online = false
    onOnlineChanged: if (!root.online) Qt.callLater(() => find.input.forceActiveFocus())
    title: ""
    status: root.online ? Wallhaven.providerName(web.item?.provider ?? "wallhaven") : root.hearts ? Tui.say(Translation.tr("Favorites")) : root.nameOf(root.folder)
    rawStatus: true
    hints: "⏎ " + Translation.tr("Wear") + "  ^w " + (root.online ? Translation.tr("Folder") + "  ^←→ " + Translation.tr("Source") : Translation.tr("Web") + "  ^f " + (Wallpapers.isFavorite(root.picture) ? "-" : "+") + "♥  ^r " + Translation.tr("Random")) + "  ^s " + Translation.tr("Style") + "  ^d " + Translation.tr("Dark or light")

    function nameOf(path: string): string { return String(path).split("/").pop() }
    function fits(path: string): bool { return root.words.length === 0 || root.nameOf(path).toLowerCase().includes(root.words) }
    function use(line: var): void {
        if (!line) return
        if (line.up) { find.clear(); if (root.hearts) root.hearts = false; else Wallpapers.navigateUp() }
        else if (line.hearts) { find.clear(); root.hearts = true; list.currentIndex = 0 }
        else if (line.folder) { find.clear(); Wallpapers.setDirectory(line.path) }
        else Wallpapers.select(line.path)
    }
    onPictureChanged: if (root.picture.length > 0) wait.restart()
    Timer { id: wait; interval: 90; onTriggered: { root.shown = root.picture; settled.steady = false; settled.restart() } }
    // The cells clear into the picture once the cursor rests.
    Timer { id: settled; property bool steady: false; interval: 420; running: true; onTriggered: steady = true }
    onFolderChanged: list.currentIndex = 0
    onLinesChanged: root.aim()
    property bool _aimed: false
    function aim(): void {
        if (root._aimed) return
        const at = root.lines.findIndex(line => line.path === Wallpapers.effectiveWallpaperPath)
        if (at > 0) { root._aimed = true; list.currentIndex = at }
    }
    function take(): void {
        const asked = AnsiState.asked
        root.online = AnsiState.online
        if (!asked || root.online) return
        AnsiState.asked = null
        root.hearts = asked.source === "favorites"
        find.text = asked.words
    }
    Connections { target: AnsiState; enabled: AnsiState.isOpen("wallpapers"); function onAskedChanged(): void { Qt.callLater(root.take) } }
    Component.onCompleted: { root.take(); Wallpapers.load(); Wallpapers.generateThumbnail("large"); root.aim() }
    onActiveChanged: if (root.active) find.input.forceActiveFocus()
    function key(event: var): bool {
        root._aimed = true
        if (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_W) { root.online = !root.online && AnsiState.webOffered; return true }
        if (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_S) { AnsiState.wearGallery(AnsiState.galleries[1]); return true }
        if (root.online) return event.key === Qt.Key_D && event.modifiers & Qt.ControlModifier ? (MaterialThemeLoader.setDarkMode(!Appearance.m3colors.darkmode), true) : web.item?.key(event) ?? false
        if (event.modifiers & Qt.ControlModifier) {
            if (event.key === Qt.Key_F) { if (root.picture.length > 0) Wallpapers.toggleFavorite({ key: root.picture, path: root.picture, title: root.nameOf(root.picture), video: Wallpapers.isVideoFile(root.picture) }); return true }
            if (event.key === Qt.Key_R) { Wallpapers.randomFromCurrentFolder(); return true }
            if (event.key === Qt.Key_D) { MaterialThemeLoader.setDarkMode(!Appearance.m3colors.darkmode); return true }
            return false
        }
        if ([Qt.Key_Down, Qt.Key_Up, Qt.Key_PageDown, Qt.Key_PageUp, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) return list.key(event)
        if (event.key === Qt.Key_Backspace && find.text.length === 0) { Wallpapers.navigateUp(); return true }
        if (event.text.length > 0 && event.text >= " ") { find.input.forceActiveFocus(); find.input.insert(find.input.length, event.text); return true }
        return false
    }


    Loader {
        id: web
        active: root.online
        focus: active
        anchors.fill: parent
        sourceComponent: WebWallpapers { focus: true; active: root.active; listCols: root.listCols }
    }
    Item {
        anchors.fill: parent
        visible: !root.online
        TField {
            id: find
            width: root.listCols * Tui.cw
            placeholder: Translation.tr("Search this folder")
            onEdited: { root._aimed = true; list.currentIndex = text.length > 0 ? Math.min(1, root.lines.length - 1) : 0 }
            onEntered: root.use(root.here)
            onStepped: by => { root._aimed = true; list.step(by) }
            input.Keys.onPressed: event => {
                if (event.modifiers & Qt.ControlModifier || event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp || (event.key === Qt.Key_Backspace && find.text.length === 0))
                    event.accepted = root.key(event)
            }
        }
        TList {
            id: list
            y: Tui.ch * 2
            width: root.listCols * Tui.cw
            height: parent.height - y
            active: root.active
            total: root.lines.length
            onUsed: index => { root._aimed = true; root.use(root.lines[index]) }
            delegate: TRow {
                readonly property var line: root.lines[index] ?? ({})
                readonly property bool worn: line.path !== undefined && line.path === Wallpapers.effectiveWallpaperPath
                words: line.up ? "../" : line.hearts ? "♥/" : root.nameOf(line.path ?? "") + (line.folder ? "/" : "")
                tone: worn ? Tui.accent : line.folder || line.up || line.hearts ? Tui.blue : Tui.fg
                strong: worn || (line.folder ?? false)
                end: worn ? "*" : ""
                endTone: Tui.accent
            }
        }
        TPicture {
            x: (root.listCols + 2) * Tui.cw
            width: root.width - x
            height: (root.rows - 2) * Tui.ch
            source: root.shown.length > 0 ? Wallpapers.stillUrlFor(root.shown) : ""
            clear: settled.steady
        }
        TText {
            x: (root.listCols + 2) * Tui.cw
            y: (root.rows - 1) * Tui.ch
            width: root.width - x - Tui.cw * 22
            say: root.nameOf(root.shown)
            color: Tui.soft
        }
        TButton {
            anchors.right: parent.right
            y: (root.rows - 1) * Tui.ch
            focusable: false
            enabled: root.picture.length > 0 && root.picture !== Wallpapers.effectiveWallpaperPath
            label: root.picture === Wallpapers.effectiveWallpaperPath ? Translation.tr("Worn") : Translation.tr("Wear it")
            onClicked: root.use(root.here)
        }
    }
}
