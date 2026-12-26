pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions

// What every gallery browses: the pictures of one folder (or the ones kept with a heart), the words that narrow them, the
// one marked, and the small copies they are drawn from. What is marked is a path: the list grows while the folder is read.
Item {
    id: root
    visible: false

    property bool open: false
    property string output: ""
    property string words: ""
    property bool hearts: false
    signal worn(bool stays)

    readonly property string folder: String(Wallpapers.effectiveDirectory ?? "").replace(/\/+$/, "")
    readonly property var folders: Wallpapers.folders ?? []
    readonly property var all: root.hearts ? Wallpapers.favorites.map(entry => String(entry.path ?? "")).filter(path => path.length > 0) : Wallpapers.wallpapers ?? []
    readonly property string wanted: root.words.trim().toLowerCase()
    readonly property var files: root.wanted.length === 0 ? root.all : root.all.filter(path => root.nameOf(path).toLowerCase().includes(root.wanted))
    readonly property string monitor: Config.options?.background?.multiMonitor?.enable ?? false ? GlobalStates.wallpaperSelectorTargetMonitor || root.output : ""
    readonly property string onScreen: FileUtils.trimFileProtocol(String(Wallpapers.desktopWallpaperPath(root.output) ?? ""))

    property string here: ""
    readonly property int at: root.files.indexOf(root.here)
    // Until a hand marks one, the mark waits for the picture on screen.
    property bool landing: true

    function nameOf(path: string): string { return String(path).split("/").pop() }
    function mark(path: string): void { root.landing = false; root.here = path }
    function go(index: int): void { if (root.files.length > 0) root.mark(root.files[Math.max(0, Math.min(root.files.length - 1, index))]) }
    function step(by: int): void { root.go(Math.max(0, root.at) + by) }
    function dice(): void { if (root.files.length > 1) root.go((Math.max(0, root.at) + 1 + Math.floor(Math.random() * (root.files.length - 1))) % root.files.length) }
    function wear(stays: bool): void {
        if (root.at < 0) return
        Wallpapers.select(root.here, Appearance.m3colors.darkmode, root.monitor)
        root.worn(stays)
    }
    function heart(): void { if (root.at >= 0) Wallpapers.toggleFavorite({ key: root.here, path: root.here, title: root.nameOf(root.here), video: Wallpapers.isVideoFile(root.here) }) }
    function enter(path: string): void { root.hearts = false; root.landing = true; Wallpapers.setDirectory(path) }
    function leave(): void { root.landing = true; if (root.hearts) root.hearts = false; else Wallpapers.navigateUp() }

    function settle(): void {
        if (!(root.files?.length > 0)) return
        const found = root.files.indexOf(root.here) >= 0
        if (found && !root.landing) return
        const shown = root.files.indexOf(root.onScreen)
        if (shown >= 0) root.here = root.files[shown]
        else if (!found) root.landing ? late.restart() : root.here = root.files[0]
    }
    Timer { id: late; interval: 200; onTriggered: if (root.at < 0 && root.files.length > 0) root.here = root.files[0] }
    onFilesChanged: root.settle()
    onWordsChanged: { root.landing = false; root.settle() }
    onAllChanged: if (root.open) root.ask(root.all)
    onOpenChanged: if (root.open) root.begin()
    Component.onCompleted: if (root.open) root.begin()
    function begin(): void { Wallpapers.load(); Wallpapers.generateThumbnail("large"); root.ask(root.all); root.settle() }
    onFolderChanged: if (root.open) Wallpapers.generateThumbnail("large")

    // ── Small copies ────────────────────────────────────────────────────
    property var small: ({})        // picture → the address of its small copy
    property var _asked: ({})       // small copy → picture
    function ask(list: var): void {
        for (const path of list) {
            if (root.small[path]) continue
            const copy = Wallpapers.isVideoFile(path) ? Wallpapers.videoFramePath(path) : Wallpapers.getExpectedThumbnailPath(path, "large")
            root._asked[copy] = path
            Wallpapers.requestThumbnailCheck(copy, path)
        }
    }
    Connections {
        target: Wallpapers
        enabled: root.open
        function onThumbnailsChecked(found: var): void {
            const next = Object.assign({}, root.small)
            let fresh = false
            for (const copy in found) {
                const path = root._asked[copy]
                if (!path) continue
                if (found[copy]) {
                    delete root._asked[copy]
                    next[path] = FileUtils.fileUrl(copy) + (typeof found[copy] === "string" ? "#inir-" + found[copy] : "")
                    fresh = true
                } else if (Wallpapers.isVideoFile(path)) Wallpapers.ensureVideoThumbnail(path)
            }
            if (fresh) root.small = next
        }
        function onThumbnailGeneratedFile(path: string): void { root.ask([FileUtils.trimFileProtocol(path)]) }
        function onThumbnailGenerated(directory: string): void { root.ask(root.all) }
        function onVideoFirstFramesChanged(): void { root.ask(Object.values(root._asked).filter(path => Wallpapers.videoFirstFrames[path])) }
    }
}
