.pragma library

// Slowed and sped up copies of songs ("Cradles (Slowed + Reverb)", "Die For You - sped up", nightcore, daycore).
// Their lyrics are the original song's, played slower or faster: the copy lasts as much longer as it is slower.
// So the original's lyrics are looked up (LRCLIB) and the copy's speed is the original's length over the copy's.

var SPED = /\bsped\s*-?\s*up\b|\bspeed\s*-?\s*up\b|\bspedup\b|\bnightcore\b/i
// A slowed copy says so: "slowed", "slowed down", "slowed + reverb". "Slow" alone is usually a song's own name
// ("Slow Dancing in the Dark") or a slow version sung again, so only "slowed" counts, and daycore.
var SLOWED_WORD = /\b(super\s*|ultra\s*)?slowed(\s*down)?\b|\bdaycore\b/i

// Fancy letters ("𝑺𝒍𝒐𝒘𝒆𝒅", full width) as plain ones
function plainLetters(s) {
    s = String(s || "")
    try { return s.normalize("NFKC") } catch (e) { return s }
}

// What a copy is: "slowed", "sped" or "" from its title, else its album (Spotify: an album "Cradles (Slowed)")
function kindOf(title, album) {
    var texts = [plainLetters(title), plainLetters(album)]
    for (var i = 0; i < texts.length; i++) {
        if (SLOWED_WORD.test(texts[i])) return "slowed"
        if (SPED.test(texts[i])) return "sped"
    }
    return ""
}

// Bracketed parts and tails that are not the song's name
var EDIT_WORDS = /slowed|sped|speed\s*-?\s*up|spedup|nightcore|daycore|reverb|bass\s*boost|8d|lyrics?|official|audio|video|visuali[sz]er|tiktok|version|edit\b|extended|loop|1\s*hour/i
var NOISE = /\b(super\s*|ultra\s*)?slowed(\s*down)?\b|\bsped\s*-?\s*up\b|\bspeed\s*-?\s*up\b|\bspedup\b|\bnightcore\b|\bdaycore\b|\b(and|n|with|\+|&)?\s*reverb(ed)?\b|\bbass\s*boosted?\b|\b8d(\s*audio)?\b|\blyrics?\b|\bofficial\b|\btiktok\b/gi

// "Sub Urban - Cradles (Slowed + Reverb) [Lyrics] ✨" -> ["Sub Urban", "Cradles"]: the parts between separators
function partsOf(title) {
    var s = plainLetters(title)
    // Brackets that name the edit or the upload go; others ("(feat. X)", "(Remix)") stay for now
    s = s.replace(/\s*[\(\[\{【（][^\)\]\}】）]*[\)\]\}】）]/g, function (b) { return EDIT_WORDS.test(b) ? " " : b })
    var parts = s.split(/\s+[-–—|•~]\s+|\s*\|\s*|\s+[-–—]$|^[-–—]\s+/)
    var out = []
    for (var i = 0; i < parts.length; i++) {
        var p = keep(parts[i].replace(NOISE, " "), "'’&.,!?()[]$- ")
            .replace(/[\(\[]\s*[\)\]]/g, " ").replace(/\s*[+&]\s*$/, "").replace(/\s+/g, " ").trim()
        if (norm(p) !== "") out.push(p)
    }
    return out
}

// A player's artist that only names who uploaded it: "Sub Urban - Topic", "SubUrbanVEVO"
function cleanArtist(artist) {
    return String(artist || "").replace(/\s*-\s*topic$/i, "").replace(/vevo$/i, "").trim()
}

// A letter or digit of any script (the shell's JavaScript has no \p{L})
function wordChar(ch) {
    if (ch >= "0" && ch <= "9") return true
    if (ch.toLowerCase() !== ch.toUpperCase()) return true
    // Caseless scripts and their combining marks below the Japanese block.
    if (/[\u0300-\u036f\u0591-\u05f4\u0610-\u061a\u0620-\u06ff\u0710-\u1fff]/.test(ch)) return true
    var c = ch.codePointAt(0)
    return c >= 0x3040 && c !== 0x30fb && c !== 0x3000 && !(c >= 0xff00 && c <= 0xff0f) && !(c >= 0x1f000)
        && !(c >= 0x2000 && c < 0x3000) && !(c >= 0xfe00 && c <= 0xfe0f)
}
// Letters, digits, white space and the given marks; anything else (emoji, ✨, ♪) becomes a space
function keep(s, marks) {
    var out = "", src = Array.from(String(s || "").replace(/\s/g, " "))
    for (var i = 0; i < src.length; i++) out += wordChar(src[i]) || marks.indexOf(src[i]) >= 0 ? src[i] : " "
    return out
}
// Lower case letters and digits only
function norm(s) {
    return keep(s, "").toLowerCase().replace(/ /g, "")
}
// The title without featured artists and the like
function plain(s) {
    return String(s || "").replace(/\s*[\(\[][^\)\]]*(feat|ft\.|with|remaster)[^\)\]]*[\)\]]/gi, "")
        .replace(/\s+(feat\.?|ft\.?)\s+.*$/i, "").trim()
}
function artistsOf(s) {
    return String(s || "").split(/,|&| x | and | feat\.? | ft\.? |\/|;/i).map(norm).filter(function (a) { return a.length > 1 })
}

// What to ask LRCLIB, best first: [{track, artist}]
function queries(title, artist) {
    var parts = partsOf(title), who = cleanArtist(artist), out = []
    if (parts.length >= 2) {
        out.push({ track: parts[1], artist: parts[0] })
        out.push({ track: parts[0], artist: parts[1] })
    }
    if (parts.length >= 1 && who !== "") out.push({ track: parts[0], artist: who })
    var seen = {}
    return out.filter(function (q) {
        var k = norm(q.track) + "\n" + norm(q.artist)
        if (seen[k] || norm(q.track) === "") return false
        seen[k] = true
        return true
    })
}

// LRCLIB's answer to one query -> the original to follow: { duration, lyrics, rate } or null.
// Only synced lyrics of the same song and artist count, never another copy. Of the lengths the song comes in (an
// album cut, a longer video cut), the one most entries have is the song, and must make a believable speed.
function pick(results, query, length, kind) {
    if (!(length > 0)) return null
    var want = norm(plain(query.track)), artists = artistsOf(query.artist)
    var groups = []
    for (var i = 0; i < (results || []).length; i++) {
        var r = results[i]
        if (!r || !r.syncedLyrics || !(r.duration > 0) || r.instrumental) continue
        if (kindOf(r.trackName, r.albumName) !== "") continue
        // "Sub Urban - Cradles [Official Music Video]" names the same song as "Cradles"
        var names = partsOf(r.trackName).map(function (p) { return norm(plain(p)) })
        if (names.indexOf(want) < 0) continue
        var theirs = artistsOf(r.artistName)
        if (!theirs.some(function (a) { return artists.indexOf(a) >= 0 })) continue
        var g = null
        for (var j = 0; j < groups.length; j++) if (Math.abs(groups[j].duration - r.duration) <= 1.5) g = groups[j]
        if (!g) { g = { duration: r.duration, lyrics: r.syncedLyrics, n: 0, exact: false }; groups.push(g) }
        g.n++
        // An entry named exactly like the song gives the lyrics of its group
        if (!g.exact && norm(plain(r.trackName)) === want) { g.exact = true; g.lyrics = r.syncedLyrics; g.duration = r.duration }
    }
    var best = null
    for (var k = 0; k < groups.length; k++) {
        var rate = speed(groups[k].duration, length, kind)
        if (rate === null) continue
        if (!best || groups[k].n > best.n) best = { n: groups[k].n, duration: groups[k].duration, lyrics: groups[k].lyrics, rate: rate }
    }
    return best ? { duration: best.duration, lyrics: best.lyrics, rate: best.rate } : null
}

// How fast the copy plays, original seconds a second; null when it is not believable for this kind of copy.
// Copies are mostly made at a round speed (0.8, 0.85): a speed within 0.01 of one is taken as it, since the copy's
// length is a little off (a reverb tail, a second cut).
function speed(duration, length, kind) {
    var rate = duration / length
    if (kind === "slowed" ? !(rate >= 0.55 && rate <= 0.97) : kind === "sped" ? !(rate >= 1.03 && rate <= 1.7)
            : !(rate >= 0.55 && rate <= 1.7) || Math.abs(rate - 1) < 0.03) return null
    var round = Math.round(rate * 20) / 20
    return Math.abs(rate - round) <= 0.01 ? round : rate
}

// "[01:02.34]words" lines -> [{t, text}] in time order; several stamps on one line each take it
function parseLrc(lrc) {
    var out = [], rows = String(lrc || "").split(/\r?\n/)
    var stamp = /\[(\d+):(\d{1,2}(?:[.:]\d{1,3})?)\]/g
    for (var i = 0; i < rows.length; i++) {
        var row = rows[i], times = [], m, last = 0
        stamp.lastIndex = 0
        while ((m = stamp.exec(row)) !== null && m.index === last) {
            times.push(Number(m[1]) * 60 + Number(m[2].replace(":", ".")))
            last = stamp.lastIndex
        }
        if (times.length === 0) continue
        var text = row.slice(last).trim()
        for (var j = 0; j < times.length; j++) out.push({ t: times[j], text: text })
    }
    out.sort(function (a, b) { return a.t - b.t })
    return out
}
