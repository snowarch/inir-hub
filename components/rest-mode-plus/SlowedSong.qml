pragma ComponentBehavior: Bound

// A slowed or sped up copy of a song, from any player (Spotify, YouTube, Apple Music): its title or album says so
// ("Cradles (Slowed + Reverb)"). The shell finds no lyrics for it, or the original's played at the wrong speed.
// So this looks up the original's synced lyrics on LRCLIB, with the original's length, and the copy's speed is that
// length over the copy's (SpeedEdit.js). `lines` are in the original's time: the lyrics run `rate` original seconds
// for every second of the copy. Asked once a song; nothing is asked for a song that does not say it is a copy.

import QtQuick
import qs.services
import "root:modules/common/functions/LyricsMath.js" as LyricsMath
import "SpeedEdit.js" as SpeedEdit

Item {
    id: root
    visible: false

    property var player: null
    property bool wanted: true

    readonly property string title: MprisController.titleOf(root.player) ?? ""
    readonly property string artist: MprisController.artistOf(root.player) ?? ""
    readonly property string album: String(root.player?.trackAlbum ?? "")
    readonly property real length: MprisController.lengthOf(root.player)
    readonly property string kind: SpeedEdit.kindOf(root.title, root.album) // "slowed", "sped" or ""

    // What this song got: null while asking or for no copy, else { rate, duration, track, artist, lines } or
    // { none: true } when the original was not found
    property var found: null
    readonly property bool active: root.kind !== "" && (root.found?.lines?.length ?? 0) > 0
    readonly property bool looking: root.kind !== "" && root.found === null && root.wanted
    readonly property real rate: root.active ? root.found.rate : 1
    readonly property var lines: root.active ? root.found.lines : []
    // The original, for NetEase's word times
    readonly property string originalTitle: root.active ? root.found.track : ""
    readonly property string originalArtist: root.active ? root.found.artist : ""
    readonly property real originalLength: root.active ? root.found.duration : 0

    readonly property string key: root.kind === "" || root.length <= 0 ? ""
        : [root.title, root.artist, root.album, Math.round(root.length)].join("\n")
    property var known: ({})
    property string asking: ""

    onKeyChanged: root.look()
    onWantedChanged: root.look()
    Component.onCompleted: root.look()

    function look(): void {
        if (root.key in root.known) { root.found = root.known[root.key]; return }
        root.found = null
        if (!root.wanted || root.key === "" || root.asking === root.key) return
        root.asking = root.key
        root.tryEach(root.key, SpeedEdit.queries(root.title, root.artist), 0)
    }
    // Each way of reading the title in turn ("Artist - Song" either way round, then the player's artist)
    function tryEach(key: string, queries: var, i: int): void {
        if (key !== root.key) { root.letGo(key); return }
        if (i >= queries.length || i >= 3) { root.done(key, { none: true }); return }
        const q = queries[i]
        root.get("https://lrclib.net/api/search?track_name=" + encodeURIComponent(q.track)
                + "&artist_name=" + encodeURIComponent(q.artist), data => {
            if (key !== root.key) { root.letGo(key); return }
            if (data === null) { root.letGo(key); root.found = { none: true }; return } // offline: asked again next song
            const pick = SpeedEdit.pick(data, q, root.length, root.kind)
            if (!pick) { root.tryEach(key, queries, i + 1); return }
            const lines = SpeedEdit.parseLrc(pick.lyrics).map(l => {
                const words = LyricsMath.readWords(l.text)
                return { time: l.t, text: words.text, marks: words.marks }
            })
            if (lines.length === 0) { root.tryEach(key, queries, i + 1); return }
            root.done(key, { rate: pick.rate, duration: pick.duration, track: q.track, artist: q.artist, lines: lines })
        })
    }
    function letGo(key: string): void { if (root.asking === key) root.asking = "" }
    function done(key: string, result: var): void {
        const k = Object.keys(root.known).length < 64 ? Object.assign({}, root.known) : {}
        k[key] = result
        root.known = k
        if (root.asking === key) root.asking = ""
        if (key === root.key) root.found = result
        if (result.rate) console.log(`Rest Mode+: "${root.title}" plays at ${result.rate.toFixed(3)}x of "${result.track}" (${result.duration} s)`)
    }

    // One GET; `done` gets the JSON, or null when it failed, took too long or was not JSON
    function get(url: string, done: var): void {
        const xhr = new XMLHttpRequest()
        let settled = false
        const finish = data => { if (!settled && root) { settled = true; done(data) } }
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            let data = null
            try { data = xhr.status === 200 ? JSON.parse(xhr.responseText) : null } catch (e) { data = null }
            finish(data)
        }
        stall.createObject(root, { xhr: xhr, give: () => finish(null) })
        xhr.open("GET", url)
        xhr.send()
    }
    Component {
        id: stall
        Timer {
            property var xhr
            property var give
            interval: 10000
            running: true
            onTriggered: {
                if (xhr.readyState !== XMLHttpRequest.DONE) { xhr.abort(); give() }
                destroy()
            }
        }
    }
}
