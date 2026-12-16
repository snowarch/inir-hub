pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core

// Controller for SilkWallpapers (iNiR 3.2.1 parity):
// Library, Favorites, Wallhaven, Live MP4 (MotionBGs), folder breadcrumbs, text/path search,
// debounced desktop preview (never stalls MP4 videos), instant adaptive palette preview, download & apply.
Item {
    id: ctrl
    visible: false

    property bool active: false
    property var screen: null

    property string sourceTab: "library" // "library" | "favorites" | "wallhaven" | "live"
    property string applyTarget: SilkConfig.wallpaperTarget
    property string query: ""
    property int selectedIndex: 0
    property var libraryFiles: []
    property var libraryFolders: []
    property bool folderDirty: true
    property bool _appliedOnClose: false
    property var _pendingDownload: null
    property string _pendingTarget: ""

    signal closed()

    readonly property bool livePreview: SilkConfig.wallpaperLivePreview
    readonly property bool syncAdaptive: SilkConfig.syncAdaptiveOnWallpaper
    readonly property bool onlineEnabled: Config.options?.wallhaven?.enable ?? true
    readonly property bool isOnline: (ctrl.sourceTab === "wallhaven" || ctrl.sourceTab === "live") && ctrl.onlineEnabled
    readonly property string provider: ctrl.sourceTab === "live" ? "motionbgs" : "wallhaven"
    readonly property bool searching: ctrl.isOnline && Wallhaven.runningRequests > 0
    readonly property string downloadingKey: Wallhaven.fetchingKey
    readonly property real downloadProgress: Wallhaven.fetchProgress

    readonly property string monitorName: {
        if (!(Config.options?.background?.multiMonitor?.enable ?? false)) return ""
        const target = String(GlobalStates.wallpaperSelectorTargetMonitor ?? "")
        return target.length > 0 ? target : (ctrl.screen?.name ?? "")
    }

    readonly property string homePath: String(Directories.homePath || Quickshell.env("HOME") || "").replace(/\/+$/, "")
    readonly property string folderPath: String(Wallpapers.effectiveDirectory ?? "").replace(/\/+$/, "") || "/"
    readonly property bool pathMode: ctrl.sourceTab === "library" && /^[~\/]/.test(ctrl.query.trim())

    readonly property var crumbs: {
        const path = ctrl.folderPath
        const underHome = ctrl.homePath.length > 0 && (path === ctrl.homePath || path.startsWith(ctrl.homePath + "/"))
        const base = underHome ? ctrl.homePath : ""
        const rest = path.slice(base.length).split("/").filter(p => p.length > 0)
        const list = [{ label: underHome ? "~" : "/", path: underHome ? ctrl.homePath : "/" }]
        let walked = base
        for (const part of rest) {
            walked += "/" + part
            list.push({ label: part, path: walked })
        }
        return list.length > 4
            ? [list[0], { label: "…", path: list[list.length - 3].path }].concat(list.slice(-2))
            : list
    }

    readonly property var onlineImages: ctrl.isOnline ? Wallhaven.safeImages(ctrl.provider, false) : []
    readonly property var webEntries: ctrl.onlineImages.map(img => {
        const live = img.is_video === true
        return {
            key: ctrl.provider + ":" + String(img.id),
            web: true,
            provider: ctrl.provider,
            id: String(img.id),
            path: "",
            title: String(img.title || (ctrl.provider + " #" + img.id)),
            video: live,
            gif: false,
            preview: String(img.preview_url ?? ""),
            sample: String(img.sample_url ?? img.preview_url ?? ""),
            file: String(img.file_url ?? ""),
            file4k: String(img.file_url_4k ?? ""),
            motion: live ? String(img.motion_url ?? "") : "",
            page: String(img.page_url ?? img.source ?? ""),
            width: Number(img.width ?? 0),
            height: Number(img.height ?? 0),
            time: 0
        }
    })

    readonly property var entries: {
        if (ctrl.isOnline) return ctrl.webEntries
        const words = ctrl.pathMode ? [] : ctrl.query.toLowerCase().trim().split(/\s+/).filter(Boolean)
        const base = ctrl.sourceTab === "favorites"
            ? (Wallpapers.favorites ?? []).map(f => {
                const p = String(f?.path ?? "")
                const web = Boolean(f?.web) && p.length === 0
                return {
                    key: String(f.key ?? p),
                    web: web,
                    provider: String(f.provider ?? "library"),
                    id: String(f.id ?? ""),
                    path: p,
                    title: String(f.title || (p.length > 0 ? p.split("/").pop().replace(/\.[^.]+$/, "") : f.key)),
                    video: Boolean(f.video || (p.length > 0 && Wallpapers.isVideoFile(p))),
                    gif: p.toLowerCase().endsWith(".gif"),
                    preview: String(f.preview ?? ""),
                    sample: String(f.preview ?? ""),
                    file: String(f.file ?? ""),
                    file4k: String(f.file4k ?? ""),
                    motion: String(f.motion ?? ""),
                    page: String(f.page ?? ""),
                    width: Number(f.width ?? 0),
                    height: Number(f.height ?? 0),
                    time: Number(f.added ?? 0)
                }
            }).filter(e => e.path.length > 0 || e.preview.length > 0)
            : ctrl.libraryFiles
        if (words.length === 0) return base
        return base.filter(e => words.every(w => (e.title + " " + e.path + " " + e.provider).toLowerCase().includes(w)))
    }

    readonly property int count: ctrl.entries.length
    readonly property var selected: ctrl.count > 0
        ? (ctrl.entries[Math.max(0, Math.min(ctrl.count - 1, ctrl.selectedIndex))] ?? null)
        : null

    function thumbUrlFor(entry: var): string {
        if (!entry) return ""
        if (entry.path && entry.path.length > 0) return Wallpapers.stillUrlFor(entry.path)
        return String(entry.sample || entry.preview || "")
    }

    function isFavorite(entry: var): bool {
        return !!entry && Wallpapers.isFavorite(entry.key)
    }

    function toggleFavorite(entry: var): void {
        if (!entry) return
        Wallpapers.toggleFavorite({
            key: entry.key, web: Boolean(entry.web), path: String(entry.path ?? ""),
            provider: String(entry.provider ?? "library"), id: String(entry.id ?? ""),
            title: String(entry.title ?? ""), preview: entry.web ? String(entry.sample || entry.preview || "") : "",
            file: String(entry.file ?? ""), file4k: String(entry.file4k ?? ""),
            motion: String(entry.motion ?? ""), page: String(entry.page ?? ""),
            width: Number(entry.width ?? 0), height: Number(entry.height ?? 0), video: Boolean(entry.video)
        })
    }

    function setSource(tab: string): void {
        if (ctrl.sourceTab === tab) return
        onlineSearchTimer.stop()
        previewTimer.stop()
        ctrl.sourceTab = tab
        ctrl.selectedIndex = 0
        if (ctrl.isOnline) {
            Wallpapers.cancelWallpaperPreview()
            SilkStyle.previewAdaptiveOverride = false
            ctrl.searchOnline(1, true)
        } else {
            if (tab === "library" && (ctrl.folderDirty || ctrl.libraryFiles.length === 0))
                ctrl.readFolder()
            else
                ctrl.schedulePreview()
        }
    }

    function cycleSource(delta: int): void {
        const tabs = ctrl.onlineEnabled
            ? ["library", "favorites", "wallhaven", "live"]
            : ["library", "favorites"]
        const cur = tabs.indexOf(ctrl.sourceTab)
        const base = cur >= 0 ? cur : 0
        const next = ((base + delta) % tabs.length + tabs.length) % tabs.length
        ctrl.setSource(tabs[next])
    }

    function setApplyTarget(target: string): void {
        ctrl.applyTarget = target
        SilkConfig.setValue("wallpaperTarget", target)
        GlobalStates.wallpaperSelectionTarget = (target === "backdrop") ? "backdrop" : "main"
        if (target === "backdrop") {
            Wallpapers.cancelWallpaperPreview()
            SilkStyle.previewAdaptiveOverride = false
        } else {
            ctrl.schedulePreview()
        }
    }

    function setQueryText(text: string): void {
        ctrl.query = text
        ctrl.selectedIndex = 0
        if (ctrl.isOnline)
            onlineSearchTimer.restart()
        else if (!ctrl.pathMode)
            ctrl.schedulePreview()
    }

    function submitSearch(): void {
        if (ctrl.pathMode) {
            const target = ctrl.query.trim().replace(/^~(?=\/|$)/, ctrl.homePath).replace(/\/+$/, "") || "/"
            ctrl.query = ""
            ctrl.openFolder(target)
        } else if (ctrl.isOnline) {
            onlineSearchTimer.stop()
            ctrl.searchOnline(1, true)
        } else {
            ctrl.applyEntry(ctrl.selected, ctrl.applyTarget)
        }
    }

    function openFolder(path: string): void {
        if (!path) return
        ctrl.sourceTab = "library"
        ctrl.selectedIndex = 0
        if (path !== ctrl.folderPath)
            Wallpapers.setDirectory(path)
    }

    function searchOnline(page: int, replace: bool): void {
        if (!ctrl.isOnline) return
        const live = ctrl.provider === "motionbgs"
        const q = ctrl.query.trim()
        const tags = q.length > 0 ? (live ? [q] : q.split(/\s+/).filter(Boolean)) : []
        const asked = ctrl.provider === "wallhaven" ? tags.concat(Wallhaven.wallhavenExclusions ?? []) : tags
        if (replace) {
            Wallhaven.beginSearch()
            ctrl.selectedIndex = 0
        }
        const fit = live
            ? { mode: "any" }
            : {
                mode: "auto",
                width: ctrl.screen?.width ?? 1920,
                height: ctrl.screen?.height ?? 1080,
                ratioCode: "",
                aspect: (ctrl.screen?.width ?? 16) / Math.max(1, ctrl.screen?.height ?? 9)
            }
        Wallhaven.makeRequest(asked, false, live ? 24 : (Config.options?.wallhaven?.limit ?? 24), page || 1,
            "111", undefined, ctrl.provider, fit, live ? undefined : "toplist:1w")
    }

    function readFolder(): void {
        if (!ctrl.active) { ctrl.folderDirty = true; return }
        const model = Wallpapers.folderModel
        if (!Wallpapers.folderModelReady || !model) { folderPoll.restart(); return }
        const files = []
        const folders = []
        for (let i = 0; i < model.count; i++) {
            const p = String(model.get(i, "filePath") ?? "")
            const n = String(model.get(i, "fileName") ?? "")
            if (p.length === 0) continue
            if (model.get(i, "fileIsDir")) {
                folders.push({ path: p, name: n })
                continue
            }
            const m = model.get(i, "fileModified")
            files.push({
                key: p, web: false, provider: "library", id: "", path: p,
                title: n.replace(/\.[^.]+$/, "") || n,
                video: Wallpapers.isVideoFile(p),
                gif: n.toLowerCase().endsWith(".gif"),
                preview: "", sample: "", file: "", file4k: "", motion: "", page: "",
                width: 0, height: 0,
                time: m ? Number(m.getTime()) || 0 : 0
            })
        }
        folders.sort((a, b) => a.name.localeCompare(b.name))
        files.sort((a, b) => b.time - a.time)
        ctrl.libraryFolders = folders
        ctrl.libraryFiles = files
        ctrl.folderDirty = false
        if (ctrl.selectedIndex >= ctrl.entries.length)
            ctrl.selectedIndex = Math.max(0, ctrl.entries.length - 1)
        ctrl.schedulePreview()
    }

    function schedulePreview(): void {
        previewTimer.stop()
        if (!ctrl.active || !ctrl.livePreview || ctrl.isOnline || ctrl.applyTarget === "backdrop") {
            Wallpapers.cancelWallpaperPreview()
            SilkStyle.previewAdaptiveOverride = false
            return
        }
        if (!ctrl.selected || !ctrl.selected.path || ctrl.selected.video) {
            // Never trigger live desktop preview on MP4 videos while scrolling (prevents video decode stalls on N100)
            return
        }
        previewTimer.restart()
    }

    function select(idx: int): void {
        if (ctrl.count <= 0) return
        ctrl.selectedIndex = Math.max(0, Math.min(ctrl.count - 1, idx))
        ctrl.schedulePreview()
    }

    function move(step: int): void { ctrl.select(ctrl.selectedIndex + step) }

    function applyEntry(entry: var, explicitTarget: string): void {
        if (!entry) return
        const target = explicitTarget || ctrl.applyTarget || "main"
        if (!entry.path || entry.path.length === 0) {
            if (!entry.file || Wallhaven.fetchingKey.length > 0) return
            ctrl._pendingDownload = entry
            ctrl._pendingTarget = target
            Wallhaven.fetch(entry, !SilkConfig.ecoEffective)
            return
        }
        previewTimer.stop()
        const dark = Boolean(Appearance.m3colors.darkmode)
        ctrl._appliedOnClose = true
        if (ctrl.syncAdaptive)
            SilkConfig.setThemePreset("adaptive")
        SilkStyle.previewAdaptiveOverride = false

        if (target === "both") {
            Wallpapers.applySelectionTarget(entry.path, "main", dark, ctrl.monitorName)
            Wallpapers.applySelectionTarget(entry.path, "backdrop", dark, ctrl.monitorName)
        } else {
            Wallpapers.applySelectionTarget(entry.path, target, dark, ctrl.monitorName)
        }
        ctrl.close()
    }

    function close(): void {
        previewTimer.stop()
        onlineSearchTimer.stop()
        folderPoll.stop()
        if (!ctrl._appliedOnClose) {
            Wallpapers.cancelWallpaperPreview()
            SilkStyle.previewAdaptiveOverride = false
        }
        ctrl._appliedOnClose = false
        ctrl._pendingDownload = null
        ctrl._pendingTarget = ""
        ctrl.closed()
    }

    Timer {
        id: previewTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (!ctrl.active || !ctrl.livePreview || ctrl.isOnline || ctrl.applyTarget === "backdrop") return
            if (!ctrl.selected || !ctrl.selected.path || ctrl.selected.video) return
            if (ctrl.syncAdaptive && SilkConfig.themePreset !== "adaptive")
                SilkStyle.previewAdaptiveOverride = true
            Wallpapers.previewWallpaper(ctrl.selected.path, ctrl.monitorName)
        }
    }

    Timer {
        id: onlineSearchTimer
        interval: 450
        repeat: false
        onTriggered: if (ctrl.active && ctrl.isOnline) ctrl.searchOnline(1, true)
    }

    Timer { id: folderPoll; interval: 50; repeat: false; onTriggered: ctrl.readFolder() }

    Connections {
        target: ctrl.active ? Wallpapers.folderModel : null
        function onCountChanged(): void { folderPoll.restart() }
        function onStatusChanged(): void { folderPoll.restart() }
    }

    Connections {
        target: ctrl.active ? Wallpapers : null
        function onFolderModelReadyChanged(): void { folderPoll.restart() }
        function onDirectoryChanged(): void {
            ctrl.selectedIndex = 0
            Wallpapers.generateThumbnail("large")
            folderPoll.restart()
        }
    }

    Connections {
        target: ctrl._pendingDownload !== null ? Wallhaven : null
        function onFetched(key: string, path: string): void {
            const entry = ctrl._pendingDownload
            const target = ctrl._pendingTarget || ctrl.applyTarget
            if (!entry || key !== entry.key) return
            ctrl._pendingDownload = null
            ctrl._pendingTarget = ""
            if (ctrl.active)
                ctrl.applyEntry(Object.assign({}, entry, { path: path }), target)
        }
        function onFetchFailed(key: string): void {
            if (ctrl._pendingDownload && key === ctrl._pendingDownload.key) {
                ctrl._pendingDownload = null
                ctrl._pendingTarget = ""
            }
        }
    }

    onActiveChanged: {
        if (ctrl.active) {
            ctrl._appliedOnClose = false
            ctrl.applyTarget = SilkConfig.wallpaperTarget
            if (GlobalStates.wallpaperSelectionTarget === "backdrop" && ctrl.applyTarget !== "both")
                ctrl.applyTarget = "backdrop"
            else
                GlobalStates.wallpaperSelectionTarget = (ctrl.applyTarget === "backdrop") ? "backdrop" : "main"
            Wallpapers.generateThumbnail("large")
            if (ctrl.isOnline && ctrl.onlineImages.length === 0) ctrl.searchOnline(1, true)
            else if (ctrl.folderDirty || ctrl.libraryFiles.length === 0) ctrl.readFolder()
            else ctrl.schedulePreview()
        } else {
            previewTimer.stop()
            onlineSearchTimer.stop()
            folderPoll.stop()
            if (!ctrl._appliedOnClose) {
                Wallpapers.cancelWallpaperPreview()
                SilkStyle.previewAdaptiveOverride = false
            }
        }
    }
}
