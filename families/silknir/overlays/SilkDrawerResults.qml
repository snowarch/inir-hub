pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models
import qs.modules.silknir.core

// Search and prefix engine for SilkDrawer (`;` clipboard, `:` emojis, `$` terminal/shell, `?` web, apps).
// Reuses shared iNiR services strictly (Cliphist, Emojis, ShellExec, LauncherSearch, AppSearch); zero Process.
QtObject {
    id: root

    property string rawText: ""

    readonly property string clipPrefix: String(Config.options?.search?.prefix?.clipboard ?? ";")
    readonly property string emojiPrefix: String(Config.options?.search?.prefix?.emojis ?? ":")
    readonly property string termPrefix: String(Config.options?.search?.prefix?.shellCommand ?? "$")
    readonly property string webPrefix: String(Config.options?.search?.prefix?.webSearch ?? "?")

    readonly property string trimmedText: String(root.rawText ?? "").trim()
    readonly property string settledTrimmed: String(LauncherSearch.settledQuery ?? "").trim()

    readonly property string activeMode: {
        const raw = root.trimmedText
        if (root.clipPrefix.length > 0 && raw.startsWith(root.clipPrefix)) return "clipboard"
        if (root.emojiPrefix.length > 0 && raw.startsWith(root.emojiPrefix)) return "emoji"
        if (root.termPrefix.length > 0 && raw.startsWith(root.termPrefix)) return "command"
        if (root.webPrefix.length > 0 && raw.startsWith(root.webPrefix)) return "web"
        return "apps"
    }

    readonly property string modeTitle: {
        if (root.activeMode === "clipboard") return Translation.tr("Clipboard")
        if (root.activeMode === "emoji") return Translation.tr("Emojis")
        if (root.activeMode === "command") return Translation.tr("Command")
        if (root.activeMode === "web") return Translation.tr("Web Search")
        return Translation.tr("Apps")
    }

    readonly property string modeIcon: {
        if (root.activeMode === "clipboard") return "content_paste"
        if (root.activeMode === "emoji") return "mood"
        if (root.activeMode === "command") return "terminal"
        if (root.activeMode === "web") return "travel_explore"
        return "apps"
    }

    readonly property string emptyMessage: {
        if (root.activeMode === "clipboard") return Translation.tr("No clipboard entries")
        if (root.activeMode === "emoji") return Translation.tr("No matching emojis")
        if (root.activeMode === "command") return Translation.tr("Type a command to run")
        if (root.activeMode === "web") return Translation.tr("Type a query or URL")
        return Translation.tr("No matching applications")
    }

    function ensureModeLoaded(text: string): void {
        const raw = String(text ?? "").trim()
        if (root.clipPrefix.length > 0 && raw.startsWith(root.clipPrefix))
            Cliphist.refresh()
        if (root.emojiPrefix.length > 0 && raw.startsWith(root.emojiPrefix) && (Emojis.list?.length ?? 0) === 0)
            Emojis.load()
    }

    function applyModePrefix(currentText: string, targetPrefix: string): string {
        const prefixes = [root.clipPrefix, root.emojiPrefix, root.termPrefix, root.webPrefix]
            .filter(p => p.length > 0)
        let stripped = String(currentText ?? "").trimStart()
        for (let i = 0; i < prefixes.length; i++) {
            if (stripped.startsWith(prefixes[i])) {
                stripped = stripped.slice(prefixes[i].length).trimStart()
                break
            }
        }
        return targetPrefix + stripped
    }

    function _terminalArgs(cmd: string): var {
        const configured = String(Config.options?.apps?.terminal ?? "kitty").trim() || "kitty"
        const term = /^[A-Za-z0-9._+-]+$/.test(configured) ? configured : "kitty"
        if (cmd.length === 0) return [term]
        const shellBin = String(Quickshell.env("SHELL") ?? "").split("/").pop() || "fish"
        if (term === "wezterm") return [term, "start", "--", shellBin, "-lc", cmd]
        return [term, "-e", shellBin, "-lc", cmd]
    }

    // Fallback app list when query is empty (AppSearch.fuzzyQuery("") returns []; fall back to AppSearch.list).
    readonly property var defaultApps: {
        const fuzzy = AppSearch.fuzzyQuery("")
        const source = (fuzzy && fuzzy.length > 0) ? fuzzy : (AppSearch.list ?? [])
        const seen = new Set()
        const out = []
        for (let i = 0; i < source.length; i++) {
            const entry = source[i]
            const name = String(entry?.name ?? "").trim()
            if (name.length === 0) continue
            const key = name.toLowerCase()
            if (seen.has(key)) continue
            seen.add(key)
            out.push({
                id: String(entry?.id ?? name),
                name: name,
                iconName: String(entry?.iconName ?? entry?.icon ?? ""),
                iconType: LauncherSearchResult.IconType.System,
                type: Translation.tr("App"),
                verb: Translation.tr("Launch"),
                comment: String(entry?.comment ?? entry?.genericName ?? ""),
                execute: typeof entry?.execute === "function"
                    ? entry.execute
                    : () => { AppSearch.launchEntry(entry) }
            })
        }
        return out
    }

    readonly property var displayItems: {
        const raw = root.trimmedText

        if (root.activeMode === "clipboard") {
            void (Cliphist.entries?.length ?? 0)
            const sub = raw.slice(root.clipPrefix.length).trim()
            const hits = (Cliphist.fuzzyQuery(sub) ?? []).slice(0, 40)
            return hits.map(entry => {
                const isImg = Cliphist.entryIsImage(entry)
                const clean = StringUtils.cleanCliphistEntry(entry).replace(/\s+/g, " ").trim()
                return ({
                    id: "clip-" + Cliphist.entryId(entry),
                    name: isImg ? Translation.tr("[Image]") : (clean.length > 0 ? clean : Translation.tr("(empty)")),
                    comment: isImg ? Translation.tr("Binary image in clipboard history") : Translation.tr("Copy to clipboard"),
                    iconName: isImg ? "image" : "content_copy",
                    iconType: LauncherSearchResult.IconType.Material,
                    type: Translation.tr("Clipboard"),
                    verb: Translation.tr("Copy"),
                    execute: () => { Cliphist.copy(entry) }
                })
            })
        }

        if (root.activeMode === "emoji") {
            void (Emojis.list?.length ?? 0)
            const sub = raw.slice(root.emojiPrefix.length).trim()
            const hits = (sub.length > 0 ? (Emojis.fuzzyQuery(sub) ?? []) : Array.from(Emojis.list ?? [])).slice(0, 50)
            return hits.map((line, idx) => {
                const str = String(line ?? "").trim()
                const sp = str.indexOf(" ")
                const glyph = sp > 0 ? str.slice(0, sp) : str
                const label = sp > 0 ? str.slice(sp + 1).trim() : glyph
                return ({
                    id: "emoji-" + idx,
                    name: label,
                    comment: glyph,
                    iconName: glyph,
                    iconType: LauncherSearchResult.IconType.Text,
                    type: Translation.tr("Emoji"),
                    verb: Translation.tr("Copy"),
                    execute: () => { Quickshell.clipboardText = glyph }
                })
            })
        }

        if (root.activeMode === "command") {
            const cmd = raw.slice(root.termPrefix.length).replace("file://", "").trim()
            if (cmd.length === 0) {
                return [{
                    id: "cmd-open-term",
                    name: Translation.tr("Open terminal"),
                    comment: String(Config.options?.apps?.terminal ?? "kitty"),
                    iconName: "terminal",
                    iconType: LauncherSearchResult.IconType.Material,
                    type: Translation.tr("Terminal"),
                    verb: Translation.tr("Open"),
                    execute: () => { ShellExec.execDetachedArgs(root._terminalArgs(""), "Terminal") }
                }]
            }
            return [
                {
                    id: "cmd-term",
                    name: cmd,
                    comment: Translation.tr("Run in terminal"),
                    iconName: "terminal",
                    iconType: LauncherSearchResult.IconType.Material,
                    type: Translation.tr("Terminal"),
                    verb: Translation.tr("Run"),
                    execute: () => { ShellExec.execDetachedArgs(root._terminalArgs(cmd), "Terminal: " + cmd) }
                },
                {
                    id: "cmd-bg",
                    name: cmd,
                    comment: Translation.tr("Run shell command"),
                    iconName: "play_arrow",
                    iconType: LauncherSearchResult.IconType.Material,
                    type: Translation.tr("Shell"),
                    verb: Translation.tr("Exec"),
                    execute: () => { ShellExec.execCmd(cmd) }
                }
            ]
        }

        if (root.activeMode === "web") {
            const q = raw.slice(root.webPrefix.length).trim()
            const baseUrl = String(Config.options?.search?.engineBaseUrl ?? "https://www.google.com/search?q=")
            const isDirect = /^https?:\/\//i.test(q)
            const targetUrl = q.length === 0
                ? baseUrl.replace(/\?.*$/, "")
                : (isDirect ? q : baseUrl + encodeURIComponent(q))
            return [{
                id: "web-query",
                name: q.length > 0 ? q : Translation.tr("Open web search"),
                comment: targetUrl,
                iconName: "travel_explore",
                iconType: LauncherSearchResult.IconType.Material,
                type: Translation.tr("Web"),
                verb: Translation.tr("Search"),
                execute: () => { Qt.openUrlExternally(targetUrl) }
            }]
        }

        if (raw.length === 0 || root.settledTrimmed.length === 0)
            return SilkConfig.drawerShowDefaultApps ? root.defaultApps : []
        return LauncherSearch.results ?? []
    }

    function activateItem(item: var): void {
        if (!item) return
        if (typeof item.execute === "function") {
            item.execute()
        } else {
            AppSearch.launchEntry(item)
        }
        if (SilkConfig.drawerCloseOnLaunch)
            SilkState.close("drawer")
    }

    function activateSelected(selectedIdx: int): void {
        const pending = root.trimmedText
        if (root.activeMode === "apps" && pending.length > 0 && pending !== root.settledTrimmed) {
            const quick = AppSearch.fuzzyQuery(pending)
            if (quick && quick.length > 0) {
                root.activateItem(quick[0])
                return
            }
        }
        const list = root.displayItems
        if (!list || list.length === 0) return
        const safeIdx = Math.max(0, Math.min(selectedIdx, list.length - 1))
        root.activateItem(list[safeIdx])
    }
}
