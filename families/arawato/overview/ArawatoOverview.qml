pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.arawato.style
import qs.modules.arawato.state

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: ovWin
        required property ShellScreen modelData

        readonly property bool isOpen: GlobalStates.overviewOpen
        readonly property bool isTargetScreen: (GlobalStates.focusedScreen ?? Quickshell.screens[0]) === modelData
        readonly property int panelWidth: Math.min(600, Math.max(460, Math.round((screen?.width ?? 1366) * 0.44)))
        readonly property int panelHeight: Math.min(360, Math.max(296, Math.round((screen?.height ?? 768) * 0.44)))
        readonly property int topOffset: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 6

        readonly property string clipPrefix: Config.options?.search?.prefix?.clipboard ?? ";"
        readonly property string emojiPrefix: Config.options?.search?.prefix?.emojis ?? ":"
        readonly property string webPrefix: Config.options?.search?.prefix?.webSearch ?? "?"
        readonly property string termPrefix: Config.options?.search?.prefix?.shellCommand ?? "$"

        property real reveal: 0.0
        NumberAnimation {
            id: openAnim
            target: ovWin
            property: "reveal"
            from: 0.0
            to: 1.0
            duration: ArawatoStyle.panelTransitionDuration
            easing.type: Easing.OutCubic
        }

        screen: modelData
        visible: isTargetScreen && isOpen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:arawato-overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: (isTargetScreen && isOpen && !PolkitService.active) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onIsOpenChanged: {
            openAnim.stop()
            if (isOpen && isTargetScreen) {
                ArawatoState.closePopups()
                searchInput.text = GlobalStates.overviewSearchPrefix ?? ""
                selectedIndex = 0
                if (searchInput.text.startsWith(clipPrefix)) Cliphist.refresh()
                if (searchInput.text.startsWith(emojiPrefix) && Emojis.list.length === 0) Emojis.load()
                if (ArawatoStyle.panelTransitionsEnabled) {
                    reveal = 0.0
                    openAnim.start()
                } else {
                    reveal = 1.0
                }
                searchInput.forceActiveFocus()
            } else {
                reveal = 0.0
            }
        }

        property int selectedIndex: 0

        readonly property string activeMode: {
            const raw = searchInput.text.trim()
            if (clipPrefix.length > 0 && raw.startsWith(clipPrefix)) return "clipboard"
            if (emojiPrefix.length > 0 && raw.startsWith(emojiPrefix)) return "emoji"
            if (webPrefix.length > 0 && raw.startsWith(webPrefix)) return "web"
            if ((termPrefix.length > 0 && raw.startsWith(termPrefix)) || raw.startsWith(">") || raw.startsWith("!")) return "terminal"
            return "apps"
        }

        function setModePrefix(prefix: string): void {
            const cur = searchInput.text.trim()
            const allPrefixes = [clipPrefix, emojiPrefix, webPrefix, termPrefix, ">", "!"].filter(p => p.length > 0)
            let stripped = cur
            for (const p of allPrefixes) {
                if (stripped.startsWith(p)) {
                    stripped = stripped.slice(p.length).trimStart()
                    break
                }
            }
            searchInput.text = prefix + stripped
            searchInput.forceActiveFocus()
            if (prefix === clipPrefix) Cliphist.refresh()
            if (prefix === emojiPrefix && Emojis.list.length === 0) Emojis.load()
        }

        function terminalCommandArgs(cmd: string): var {
            const configured = String(Config.options?.apps?.terminal ?? "kitty").trim() || "kitty"
            const term = /^[A-Za-z0-9._+-]+$/.test(configured) ? configured : "kitty"
            const shellBin = String(Quickshell.env("SHELL") ?? "").split("/").pop() || "fish"
            if (term === "wezterm") return [term, "start", "--", shellBin, "-lc", cmd]
            return [term, "-e", shellBin, "-lc", cmd]
        }

        readonly property var results: {
            const raw = searchInput.text.trim()

            if (activeMode === "clipboard") {
                const _depClip = Cliphist.entries.length
                const q = raw.slice(clipPrefix.length).trim()
                const hits = Cliphist.fuzzyQuery(q).slice(0, 35)
                return hits.map(entry => {
                    const isImg = Cliphist.entryIsImage(entry)
                    const clean = String(entry).replace(/^\s*\d+\s+/, "").replace(/\s+/g, " ").trim()
                    return {
                        kind: "clipboard",
                        rawEntry: entry,
                        isImage: isImg,
                        name: isImg ? "[IMAGE DATA]" : (clean.length > 0 ? clean : "(empty)"),
                        comment: isImg ? "Binary image in clipboard history" : "Enter: copy to clipboard",
                        execString: "cliphist decode " + Cliphist.entryId(entry),
                        icon: "edit-paste",
                        id: "clip-" + Cliphist.entryId(entry)
                    }
                })
            }

            if (activeMode === "emoji") {
                const _depEmoji = Emojis.list.length
                const q = raw.slice(emojiPrefix.length).trim()
                const hits = (q.length > 0 ? Emojis.fuzzyQuery(q) : Array.from(Emojis.list)).slice(0, 45)
                return hits.map((line, idx) => {
                    const str = String(line).trim()
                    const sp = str.indexOf(" ")
                    const glyph = sp > 0 ? str.slice(0, sp) : str
                    const label = sp > 0 ? str.slice(sp + 1).trim() : "emoji"
                    return {
                        kind: "emoji",
                        emojiChar: glyph,
                        name: glyph + "  " + label,
                        comment: "Enter: copy emoji to clipboard",
                        execString: glyph,
                        icon: "face-smile",
                        id: "emoji-" + idx
                    }
                })
            }

            if (activeMode === "web") {
                const q = raw.slice(webPrefix.length).trim()
                const engine = String(Config.options?.search?.engineBaseUrl ?? "https://www.google.com/search?q=")
                const isDirectUrl = /^https?:\/\//i.test(q)
                const targetUrl = q.length === 0
                    ? "https://www.google.com"
                    : (isDirectUrl ? q : engine + encodeURIComponent(q))
                return [{
                    kind: "web",
                    url: targetUrl,
                    name: q.length > 0 ? ("WEB: " + q) : "OPEN BROWSER",
                    comment: targetUrl,
                    execString: targetUrl,
                    icon: "web-browser",
                    id: "web-search"
                }]
            }

            const hasTermPrefix = raw.startsWith(termPrefix) || raw.startsWith(">")
            const hasBgPrefix = raw.startsWith("!")
            const q = (hasTermPrefix || hasBgPrefix) ? raw.slice(1).trim() : raw
            const appList = q.length > 0 ? AppSearch.fuzzyQuery(q) : AppSearch.list.map(e => AppSearch._decorateEntry(e))
            const base = Array.isArray(appList) ? appList.slice(0, 17).map(e => Object.assign({ kind: "app" }, e)) : []
            if (q.length === 0) return base

            const termItem = {
                kind: "command",
                silent: hasBgPrefix,
                name: (hasBgPrefix ? "EXEC: " : "TERM: ") + q,
                comment: hasBgPrefix ? "Run background shell command" : "Run command in terminal",
                execString: q,
                icon: "utilities-terminal",
                id: "terminal-cmd"
            }
            const engine = String(Config.options?.search?.engineBaseUrl ?? "https://www.google.com/search?q=")
            const webFallback = {
                kind: "web",
                url: engine + encodeURIComponent(q),
                name: "WEB: " + q,
                comment: "Search on web",
                execString: engine + encodeURIComponent(q),
                icon: "web-browser",
                id: "web-fallback"
            }
            if (hasTermPrefix || hasBgPrefix || base.length === 0)
                return [termItem, webFallback].concat(base)
            return base.concat([termItem, webFallback])
        }

        readonly property var selectedEntry: results[selectedIndex] ?? null

        function isEntryRunning(entry): bool {
            if (!entry || (entry.kind && entry.kind !== "app")) return false
            const idLow = String(entry.id ?? "").toLowerCase().replace(/\.desktop$/, "")
            const nameLow = String(entry.name ?? "").toLowerCase()
            const wins = ArawatoState.windows
            for (let j = 0; j < wins.length; j++) {
                const w = wins[j]
                const appId = String(w?.appId ?? "").toLowerCase()
                if (appId.length > 0 && (appId === idLow || appId.includes(idLow) || (nameLow.length > 2 && appId.includes(nameLow))))
                    return true
            }
            return false
        }

        function launchSelected(): void {
            const entry = results[selectedIndex]
            if (!entry) return

            if (entry.kind === "clipboard") {
                const dec = Cliphist.decodeCommand(entry.rawEntry, 1)
                Quickshell.execDetached(["bash", "-c", dec.script + " | wl-copy", "_"].concat(dec.args))
                GlobalStates.overviewOpen = false
                return
            }

            if (entry.kind === "emoji") {
                Quickshell.clipboardText = String(entry.emojiChar ?? "")
                GlobalStates.overviewOpen = false
                return
            }

            if (entry.kind === "web") {
                const target = String(entry.url ?? "").trim()
                if (target.length > 0)
                    Quickshell.execDetached(["xdg-open", target])
                GlobalStates.overviewOpen = false
                return
            }

            if (entry.kind === "command" || entry.isCommand) {
                const cmd = String(entry.execString ?? "").trim()
                if (cmd.length > 0) {
                    if (entry.silent) Quickshell.execDetached(["bash", "-c", cmd])
                    else Quickshell.execDetached(ovWin.terminalCommandArgs(cmd))
                }
                GlobalStates.overviewOpen = false
                return
            }

            if (typeof entry.execute === "function")
                entry.execute()
            GlobalStates.overviewOpen = false
        }

        MouseArea {
            anchors.fill: parent
            enabled: ovWin.isOpen
            onClicked: GlobalStates.overviewOpen = false
        }

        Rectangle {
            id: drawer
            width: ovWin.panelWidth
            height: ovWin.panelHeight
            x: ArawatoStyle.barMargin + 4
            y: ovWin.topOffset
            opacity: ovWin.reveal
            color: ArawatoStyle.panelSurface
            border.width: ArawatoStyle.borderWidth
            border.color: ArawatoStyle.crimson
            transform: Translate {
                y: (1.0 - ovWin.reveal) * -8
            }

            Rectangle {
                visible: ArawatoStyle.glowEnabled
                anchors.fill: parent
                anchors.margins: -2
                color: "transparent"
                border.width: 3
                border.color: ArawatoStyle.neonGlowStrong
            }

            MouseArea { anchors.fill: parent }

            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: -9
                anchors.left: parent.left
                anchors.leftMargin: 12
                width: ovHeader.implicitWidth + 10
                height: 18
                color: ArawatoStyle.carbon
                Text {
                    id: ovHeader
                    anchors.centerIn: parent
                    text: "┤ " + Translation.tr("OVERVIEW: LAUNCHER & TELEMETRY") + " ├"
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                anchors.topMargin: 13
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.crimson

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: "[>]"
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textUi
                            font.bold: true
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: Translation.tr("APPS, ; CLIP, : EMOJI, ? WEB, $ TERM_")
                                color: ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textUi
                                clip: true
                                onTextChanged: {
                                    ovWin.selectedIndex = 0
                                    if (text.startsWith(ovWin.clipPrefix)) Cliphist.refresh()
                                    if (text.startsWith(ovWin.emojiPrefix) && Emojis.list.length === 0) Emojis.load()
                                }
                                Keys.onEscapePressed: GlobalStates.overviewOpen = false
                                Keys.onDownPressed: ovWin.selectedIndex = Math.min(Math.max(0, ovWin.results.length - 1), ovWin.selectedIndex + 1)
                                Keys.onUpPressed: ovWin.selectedIndex = Math.max(0, ovWin.selectedIndex - 1)
                                Keys.onReturnPressed: ovWin.launchSelected()
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: [
                            { mode: "apps", prefix: "", label: "[APPS]" },
                            { mode: "clipboard", prefix: ovWin.clipPrefix, label: "[" + ovWin.clipPrefix + " CLIP]" },
                            { mode: "emoji", prefix: ovWin.emojiPrefix, label: "[" + ovWin.emojiPrefix + " EMOJI]" },
                            { mode: "web", prefix: ovWin.webPrefix, label: "[" + ovWin.webPrefix + " WEB]" },
                            { mode: "terminal", prefix: ovWin.termPrefix, label: "[" + ovWin.termPrefix + " TERM]" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool activeChip: ovWin.activeMode === modelData.mode
                            Layout.fillWidth: true
                            implicitHeight: 18
                            color: activeChip ? ArawatoStyle.crimson : (chipMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                            border.width: 1
                            border.color: activeChip ? ArawatoStyle.crimson : ArawatoStyle.dim

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: activeChip ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textMicro
                                font.bold: activeChip
                            }

                            MouseArea {
                                id: chipMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ovWin.setModePrefix(modelData.prefix)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    OverviewResultsPanel {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        activeMode: ovWin.activeMode
                        results: ovWin.results
                        selectedIndex: ovWin.selectedIndex
                        onIndexSelected: idx => ovWin.selectedIndex = idx
                        onIndexActivated: idx => {
                            ovWin.selectedIndex = idx
                            ovWin.launchSelected()
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        spacing: 8

                        OverviewPreviewPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            selectedEntry: ovWin.selectedEntry
                            entryRunning: ovWin.isEntryRunning(ovWin.selectedEntry)
                        }

                        OverviewTelemetryPanel {
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
    }
}
