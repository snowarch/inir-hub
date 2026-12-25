pragma ComponentBehavior: Bound

// The lyrics as they are sung, the way Apple Music shows them: one column of bold lines beside the cover, the sung one
// lit and the others faint and softly out of focus. When the sung line changes every line springs to its new place,
// each a moment after the one above it, so the column moves as a wave. The shell's LyricsService finds the lyrics
// and keeps the song's clock; its LyricsMath says when each word is sung.

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "root:modules/common/functions/LyricsMath.js" as LyricsMath

Item {
    id: root

    property real d: 1
    property bool wanted: false
    property bool classic: false // centred in the middle of the screen, not beside the cover
    property real previewAt: -1 // while the song's bar is dragged
    property var clock: null    // SlowedClock: where a slowed copy of a song really is
    property var copy: null     // SlowedSong: a slowed or sped up copy of a song, sung with the original's lyrics

    // A copy plays the original's lyrics `rate` original seconds for each of its own: songTime is the original's
    readonly property bool copied: (root.copy?.active ?? false) && root.copy.player === LyricsService.activePlayer
    readonly property real rate: root.copied ? root.copy.rate : 1
    // Where in the track a time of the lyrics is (a click on a line seeks there)
    function trackTime(t: real): real { return t / root.rate }

    onWantedChanged: root.wanted ? LyricsService.subscribe(root) : LyricsService.unsubscribe(root)
    Component.onCompleted: if (root.wanted) LyricsService.subscribe(root)
    Component.onDestruction: LyricsService.unsubscribe(root)

    readonly property string song: (MprisController.titleOf(MprisController.activePlayer) ?? "") + "\n"
        + (MprisController.artistOf(MprisController.activePlayer) ?? "")
    // The lyrics service looks again when the player names another track. On YouTube, iNiR holds the video a page opened
    // while hover previews play, and lets go of it later: the song then changes with no word from the player, and the
    // lyrics would stay the first video's. So it is asked to look again whenever the song shown here changes.
    Connections {
        target: root
        function onSongChanged(): void {
            if (root.wanted) LyricsService.scheduleRefresh()
        }
    }
    readonly property string status: root.copied ? "ok"
        : (root.copy?.looking ?? false) && root.copy.player === LyricsService.activePlayer ? "loading" : LyricsService.status
    readonly property var lines: root.copied ? root.copy.lines : root.status === "ok" ? LyricsService.lyricsLines : []
    readonly property bool instrumental: root.lines.length > 0 && LyricsMath.isNotice(root.lines)
    readonly property var stageLines: root.instrumental ? [] : root.pace(LyricsMath.stage(root.lines))

    readonly property bool singing: root.stageLines.length > 0
    readonly property bool nothing: root.instrumental || ["not_found", "no_info", "error", "offline"].includes(root.status)

    // When every word is sung, and where the pauses are.
    // Most lyrics only say when a line starts, and LyricsMath guesses its words at the song's usual pace from there.
    // A singer mostly takes more of the line's time than that, so the words spread over up to 80 % of it, but at
    // most half again the guess (against real word times this is the closest). A line followed by a pause is sung
    // at its own pace and then stops: stretched, or its last word held into the pause, it dragged on and swelled
    // slowly into the break.
    // Pauses are worked out from where each line really ends: two seconds or more without singing show three dots,
    // an intro too. Lines with word stamps of their own keep them.
    readonly property real pause: 2
    function pace(stage: var): var {
        const sung = stage.filter(l => !l.gap && l.words && l.words.length > 0)
        for (let i = 0; i < sung.length; i++) {
            const l = sung[i], next = sung[i + 1]
            const raw = root.lines.find(x => x.time === l.time && x.text === l.text)
            if (!(raw?.marks?.length > 0)) {
                const room = (next ? next.time : l.until + 2) - l.time, guess = l.until - l.time
                const span = room * 0.8 > guess * 1.5 ? Math.min(room * 0.92, guess * 1.15)
                    : Math.min(room * 0.92, Math.max(guess, Math.min(room * 0.8, guess * 1.5)))
                // Backing vocals (in brackets) where they stand in the line, as they are sung: at its end, after it
                l.words = LyricsMath.wordTimes(l.text, [], l.time, span)
                l.until = l.time + span
            }
        }
        const out = []
        if (sung.length > 0 && sung[0].time >= root.pause + 0.5) out.push({ time: 0, text: "", gap: true, until: sung[0].time })
        for (let i = 0; i < sung.length; i++) {
            const l = sung[i], next = sung[i + 1]
            out.push(l)
            if (next && next.time - l.until >= root.pause)
                out.push({ time: l.until + 0.3, text: "", gap: true, until: next.time })
        }
        return out
    }

    readonly property bool slowed: (root.clock?.own ?? false) && root.clock.player === LyricsService.activePlayer
    property real songTime: 0
    FrameAnimation {
        running: root.visible && root.singing
        onTriggered: root.songTime = root.rate * (root.previewAt >= 0 ? root.previewAt
            : root.slowed ? root.clock.at(Date.now()) : LyricsService.clockAt(Date.now()))
    }
    // The sung line; the column moves a little before it starts, as the singer breathes in
    readonly property int active: root.singing ? Math.max(0, LyricsMath.indexAt(root.stageLines, root.songTime + 0.2)) : -1

    readonly property int pixel: Math.round(58 * root.d)
    readonly property real spacing: Math.round(0.42 * root.pixel)
    readonly property real columnWidth: root.classic ? Math.min(root.width, Math.round(1180 * root.d)) : root.width
    readonly property real anchor: Math.round(root.height * (root.classic ? 0.3 : 0.4)) // where the sung line's top rests

    // The line under a point of this item, which a click plays from; -1 beside the lines
    property int hovered: -1
    function lineAt(x: real, y: real): int {
        if (!root.singing || !root.visible) return -1
        for (let i = 0; i < column.count; i++) {
            const one = column.itemAt(i)
            if (!one || !one.visible || one.opacity < 0.3) continue
            const p = one.mapFromItem(root, x, y)
            if (one.hits(p.x, p.y)) return i
        }
        return -1
    }
    // When that line starts, in the song; -1 beside the lines
    function timeAt(x: real, y: real): real {
        const i = root.lineAt(x, y)
        return i >= 0 ? root.stageLines[i].time : -1
    }

    // ── Scrolling through the lyrics: the column follows the wheel, every line in focus; five seconds after the
    // last turn it springs back to the sung line ──
    property bool browsing: false
    property int viewLine: 0   // the line at the anchor while scrolling
    property real viewShift: 0 // and how far past it, in pixels
    readonly property int view: root.browsing ? root.viewLine : root.active
    readonly property real notch: 2 * (root.pixel * 1.25 + root.spacing) // a turn of the wheel: about two lines
    function scroll(dy: real): void {
        if (!root.singing || column.count === 0) return
        if (!root.browsing) {
            root.viewLine = Math.max(0, root.active)
            root.viewShift = 0
            root.browsing = true
        }
        const last = column.count - 1
        let v = Math.min(root.viewLine, last), s = root.viewShift + dy
        while (s > 0 && v < last && s >= root.step(v)) { s -= root.step(v); v++ }
        while (s < 0 && v > 0) { v--; s += root.step(v) }
        if ((v === 0 && s < 0) || (v === last && s > 0)) s = 0
        root.viewLine = v
        root.viewShift = s
        back.restart()
    }
    // Back to the sung line now (after a click on a line, or another song)
    function follow(): void {
        back.stop()
        root.browsing = false
    }
    Timer {
        id: back
        interval: 5000
        onTriggered: root.browsing = false
    }
    onSongChanged: root.follow()

    // The room line j takes, with the space under it
    function step(j: int): real {
        const e = column.itemAt(j)?.extent ?? root.pixel * 1.25
        return e > 0.5 ? e + root.spacing : e
    }
    // Where line i belongs now: the sung line (or the one scrolled to) at the anchor, the others stacked above and
    // below it
    function placeOf(i: int): real {
        void column.count // again once every line is there
        const a = root.view
        if (a < 0 || Math.abs(i - a) > 10) return i < a ? -root.height : root.height * 2
        let y = root.anchor - (root.browsing ? root.viewShift : 0)
        if (i > a) for (let j = a; j < i; j++) y += root.step(j)
        else for (let j = i; j < a; j++) y -= root.step(j)
        return y
    }

    Item {
        anchors.fill: parent
        visible: root.singing
        opacity: LyricsService.playing || root.previewAt >= 0 ? 1 : 0.55
        Behavior on opacity { NumberAnimation { duration: FamilyStyle.revealDuration } }
        // Keeps the words readable over a bright part of the picture
        layer.enabled: root.visible && root.singing
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: FamilyStyle.inkOnLight
            shadowOpacity: 0.5
            shadowBlur: 1
            blurMax: 24
            shadowVerticalOffset: 3 * root.d
        }

        Repeater {
            id: column
            model: root.stageLines
            WordLine {
                id: one
                required property int index
                required property var modelData
                d: root.d
                classic: root.classic
                x: Math.round((root.width - root.columnWidth) / 2)
                width: root.columnWidth
                entry: one.modelData
                distance: one.index - root.active
                readonly property int seen: one.index - root.view // from the line in view
                near: one.seen >= -4 && one.seen <= 8
                browsing: root.browsing
                pixel: root.pixel
                songTime: root.songTime
                hovered: one.index === root.hovered
                targetY: root.placeOf(one.index)
                // The line that leaves goes first, each line under it a little later
                delay: 0.045 * Math.max(0, Math.min(8, one.distance + 1))
                opacity: {
                    if (!one.near) return 0
                    const room = Math.min(one.y + one.extent, root.height - one.y) / (70 * root.d)
                    return LyricsMath.smooth(room) * (one.distance < 0 && !one.singing ? 0.8 : 1)
                }
                visible: opacity > 0.01
            }
        }
    }

    Text {
        y: root.classic ? Math.round((root.height - height) / 2) : root.anchor
        width: root.width
        horizontalAlignment: root.classic ? Text.AlignHCenter : Text.AlignLeft
        wrapMode: Text.Wrap
        visible: !root.singing
        text: root.instrumental ? Translation.tr("Instrumental")
            : root.status === "offline" ? Translation.tr("Lyrics need an internet connection")
            : root.status === "error" ? Translation.tr("Could not get the lyrics")
            : root.nothing ? Translation.tr("No lyrics for this song") : Translation.tr("Looking for lyrics")
        color: FamilyStyle.onMedia
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round(34 * root.d)
        font.weight: FamilyStyle.weight(Font.DemiBold)
    }
}
