pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import "versions.js" as Versions

// The speed every face shows and sets. PipeWire resamples an app's stream at the rate it is given, so the app plays
// slower or faster with its pitch, as a record does. Nothing polls: it acts on a new stream or a new speed.
Singleton {
    id: root

    readonly property real least: 0.5
    readonly property real most: 1.5

    // ── The app the current player sounds through ──
    readonly property var player: MprisController.activePlayer
    readonly property string streamApp: root.appOf(MprisController.streamNodeForPlayer(root.player))
    // Held while paused: a browser drops its stream then, and the faces would empty with it.
    property string app: ""
    function follow(): void { if (root.streamApp.length > 0) root.app = root.streamApp }
    onStreamAppChanged: root.follow()
    onPlayerChanged: { root.app = ""; root.follow() }
    readonly property bool usable: root.player !== null && root.app.length > 0
    readonly property string title: String(MprisController.titleOf(root.player) ?? "")
    function appOf(node: var): string { return String(node?.properties?.["application.name"] ?? "") }

    // ── Speeds, one per app; an app at normal speed is not listed ──
    property var rates: root.saved()
    onRatesChanged: root.sync()
    readonly property real rate: root.rateOf(root.app)
    function saved(): var {
        const kept = CustomWidgets.getConfigValue("music-speed", "rates", null)
        return kept && typeof kept === "object" ? Object.assign({}, kept) : {}
    }
    function rateOf(app: string): real {
        if (app === root.app && root.asIs) return 1
        const rate = Number(root.rates[app] ?? 1)
        return rate >= root.least && rate <= root.most ? rate : 1
    }
    // Whole percents, catching at normal speed.
    function snap(rate: real): real {
        const whole = Math.round(Math.max(root.least, Math.min(root.most, rate)) * 100) / 100
        return Math.abs(whole - 1) < 0.035 ? 1 : whole
    }
    function choose(rate: real): void {
        if (!root.usable) return
        root.moved = root.title
        root.problem = ""
        root.give(rate)
        look.restart()
    }
    function give(rate: real): void {
        const next = Object.assign({}, root.rates)
        const snapped = root.snap(rate)
        if (snapped === 1) delete next[root.app]
        else next[root.app] = snapped
        root.rates = next
        root.sync()
        keep.restart()
    }
    Timer { id: keep; interval: 600; onTriggered: CustomWidgets.setConfigValue("music-speed", "rates", root.rates) }

    // ── The popular version's speed (the "auto" option) ──
    // Below normal speed a song gets the speed of its most viewed slowed version on YouTube, above it that of its most
    // viewed sped up one. At normal speed nothing is asked. With no version found the speed stays as it was.
    readonly property bool auto: Quickshell.screens.some(screen =>
        DesktopWidgetLayout.value(screen.name, "custom.music-speed", "auto", false) === true)
    readonly property string artist: String(MprisController.artistOf(root.player) ?? "")
    readonly property real length: MprisController.lengthOf(root.player)
    // A song that is such a version already plays as it is, until the slider is moved.
    property string moved: ""
    readonly property bool asIs: root.auto && root.moved !== root.title && Versions.kindOf(root.title).length > 0
    onAsIsChanged: root.sync()
    readonly property string side: root.rate < 1 ? "slowed" : root.rate > 1 ? "sped" : ""
    // The song and side to ask for; empty when there is nothing to ask. Past ten minutes it is a mix or a video.
    readonly property string question: root.auto && root.usable && !root.retired && root.side.length > 0
        && root.length > 30 && root.length < 600 && Versions.kindOf(root.title).length === 0
        ? [root.side, Math.round(root.length), root.title, root.artist].join("\n") : ""
    property var answers: ({}) // question -> its version's speed, 0 for none
    onQuestionChanged: look.restart()
    // Waits for the slider to rest and for a new song's details to arrive.
    Timer { id: look; interval: 700; onTriggered: root.ask() }
    function ask(): void {
        if (root.question.length === 0 || finder.running) return
        const known = root.answers[root.question]
        if (known !== undefined) {
            if (known > 0 && known !== root.rate) root.give(known)
            return
        }
        finder.question = root.question
        finder.title = root.title
        finder.length = root.length
        finder.side = root.side
        finder.words = root.artist + " " + Versions.nameOf(root.title) + (root.side === "slowed" ? " slowed" : " sped up")
        finder.running = true
    }
    Process {
        id: finder
        property string question: ""
        property string title: ""
        property real length: 0
        property string side: ""
        property string words: ""
        command: ["timeout", "20", "yt-dlp", "--ignore-config", "--no-warnings", "--flat-playlist", "-J", "ytsearch15:" + finder.words]
        stdout: StdioCollector { id: found }
        onExited: code => {
            let answer = 0
            root.searchProblem = code === 127 ? Translation.tr("yt-dlp isn't installed. Popular speeds need it")
                : code !== 0 ? Translation.tr("Couldn't look up the popular speed") : ""
            if (code === 0) {
                try { answer = Versions.pick(JSON.parse(found.text).entries, finder.title, finder.length, finder.side) } catch (e) {}
                const next = Object.keys(root.answers).length < 100 ? Object.assign({}, root.answers) : {}
                next[finder.question] = answer
                root.answers = next
            }
            // Asked again only for another song: a failed search is not repeated for this one.
            if (code === 0 || finder.question !== root.question) look.restart()
        }
    }
    property string searchProblem: ""

    // ── In words ──
    property string problem: ""
    function percent(rate: real): string { return Math.round(rate * 100) + "%" }
    function word(rate: real): string {
        return rate < 1 ? Translation.tr("Slowed") : rate > 1 ? Translation.tr("Sped up") : Translation.tr("Normal speed")
    }
    readonly property string line: root.problem.length > 0 ? root.problem
        : !root.usable ? Translation.tr("Play something to change its speed")
        : finder.running ? Translation.tr("Finding the popular speed…")
        : root.question.length > 0 && root.searchProblem.length > 0 ? root.searchProblem
        : root.question.length > 0 && root.answers[root.question] === 0 ? Translation.tr("No popular version found")
        : root.title.length > 0 ? root.title : root.app

    // ── On the streams ──
    readonly property var streams: (Audio.outputAppNodes ?? []).map(node => ({ id: Number(node?.id ?? 0), app: root.appOf(node) }))
        .filter(stream => stream.id > 0 && stream.app.length > 0)
    property var applied: ({}) // stream id -> the rate it was given
    onStreamsChanged: root.sync()
    // Sets the first stream that is not at its app's speed; the process calls again until none is left.
    function sync(): void {
        if (setter.running || root.retired || root.problem.length > 0) return
        const known = {}
        for (const stream of root.streams) if (root.applied[stream.id] !== undefined) known[stream.id] = root.applied[stream.id]
        root.applied = known
        const next = root.streams.find(stream => (root.applied[stream.id] ?? 1) !== root.wanted(stream.app))
        if (!next) return
        setter.stream = next.id
        setter.rate = root.wanted(next.app)
        setter.running = true
    }
    function wanted(app: string): real { return root.leaving ? 1 : root.rateOf(app) }
    Process {
        id: setter
        property int stream: 0
        property real rate: 1
        command: ["pw-cli", "set-param", String(setter.stream), "Props", "{ rate: " + setter.rate.toFixed(4) + " }"]
        onExited: code => {
            const next = Object.assign({}, root.applied)
            next[setter.stream] = setter.rate
            root.applied = next
            if (code === 127) root.problem = Translation.tr("pw-cli isn't installed. It comes with PipeWire")
            else if (code !== 0 && root.streams.some(stream => stream.id === setter.stream))
                root.problem = Translation.tr("PipeWire refused the new speed")
            again.restart()
        }
    }
    Timer { id: again; interval: 0; onTriggered: root.sync() }

    // Replaced by a newer copy (an update, a reload), this one goes quiet; removed, it puts every app back to normal.
    readonly property string folder: String(Qt.resolvedUrl("."))
    readonly property var copies: CustomWidgets.ready ? CustomWidgets.widgets.filter(widget => widget.id === "music-speed") : null
    readonly property bool present: root.copies === null
        || root.copies.some(widget => String(widget.qmlPath).indexOf(root.folder) === 0)
    property bool retired: false
    property bool leaving: false
    onPresentChanged: leave.restart()
    Timer {
        id: leave
        interval: 0
        onTriggered: {
            root.leaving = !root.present && root.copies.length === 0
            root.retired = !root.present && !root.leaving
            root.sync()
        }
    }
}
