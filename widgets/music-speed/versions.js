.pragma library

// Slowed and sped up versions of a song among search results, and the speed they were made at: the song's length over
// the version's.
var KINDS = {
    slowed: /\bslowed\b|\bdaycore\b/i,
    sped: /\bsped\s*-?\s*up\b|\bspeed\s*-?\s*up\b|\bnightcore\b/i
}
// Another song, or a length that says nothing about the speed.
var OTHER = /\bremix|\bcover\b|\bmashup|\bloop|\bhours?\b|\blive\b|\bplaylist\b|\binstrumental\b|\bkaraoke\b|\s[x×]\s/i

// Fancy letters and accents as plain ones.
function plain(text) { return String(text || "").normalize("NFKD").replace(/[\u0300-\u036f]/g, "") }
function key(text) {
    return plain(text).toLowerCase().replace(/[\s!-\/:-@\[-`{-~\u2010-\u2027\u3000-\u3003]/g, "")
}

// "slowed" or "sped" when the title says it is such a version, else "".
function kindOf(title) {
    return KINDS.slowed.test(plain(title)) ? "slowed" : KINDS.sped.test(plain(title)) ? "sped" : ""
}
// "Song (feat. X) - Remastered 2011" -> "Song"
function nameOf(title) {
    return String(title || "").replace(/\s*[\(\[][^\)\]]*(feat|ft\.|with |remaster|official|lyric|video|audio)[^\)\]]*[\)\]]/gi, "")
        .replace(/\s+[-–]\s+[^-–]*(remaster|version|edit|mono|stereo)[^-–]*$/i, "").replace(/\s+(feat\.|ft\.)\s.*$/i, "").trim()
}

// The speed of the most viewed version of that kind, or 0.
function pick(entries, title, length, kind) {
    var name = nameOf(title), wanted = key(name), other = kind === "slowed" ? "sped" : "slowed"
    var best = 0, views = -1
    if (wanted.length === 0 || !(length > 0)) return 0
    for (var i = 0; i < (entries || []).length; i++) {
        var entry = entries[i] || {}, said = plain(entry.title), seen = Number(entry.view_count) || 0
        if (!KINDS[kind].test(said) || KINDS[other].test(said) || key(said).indexOf(wanted) < 0) continue
        if (OTHER.test(said) && !OTHER.test(name)) continue
        var rate = Math.round(length / Number(entry.duration) * 100) / 100
        // Nearer to 1 it is the song itself, further out another cut.
        if (kind === "slowed" ? !(rate >= 0.5 && rate <= 0.96) : !(rate >= 1.04 && rate <= 1.5)) continue
        if (seen > views) { views = seen; best = rate }
    }
    return best
}
