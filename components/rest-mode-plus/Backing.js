.pragma library

// Words in brackets are backing vocals, sung alongside the line by other voices: "I look better with no hair (walk
// on by)". They take a smaller row of their own under the line and are sung at the same time as it, not after it.

// [[start, end)] of each bracketed part of a line's text. None when nothing but brackets is sung: then they are the line.
function parts(text) {
    const s = String(text || ""), out = []
    let depth = 0, start = -1
    for (let i = 0; i < s.length; i++) {
        const ch = s.charAt(i)
        if (ch === "(" || ch === "\uff08") {
            if (depth++ === 0) start = i
        } else if ((ch === ")" || ch === "\uff09") && depth > 0) {
            if (--depth === 0) out.push([start, i + 1])
        }
    }
    if (depth > 0) out.push([start, s.length])
    let rest = s
    for (let k = out.length - 1; k >= 0; k--) rest = rest.slice(0, out[k][0]) + rest.slice(out[k][1])
    return /[^\s.,!?'"\-\u2013\u2014\u2026:;]/.test(rest) ? out : []
}

// Whether the character at `i` is in one of them
function inside(ranges, i) {
    return ranges.some(r => i >= r[0] && i < r[1])
}

// Where the text of a word that starts at `i` has to stop: a backing word at its closing bracket, a word of the line
// where the next backing part opens
function edge(ranges, i, length) {
    for (const r of ranges) {
        if (i >= r[0] && i < r[1]) return r[1]
        if (r[0] > i) return r[0]
    }
    return length
}

// The text with only the backing (backing true) or only the line left, the rest blanked out. It keeps its length,
// so a word's place in it is its place in the line.
function only(text, ranges, backing) {
    return String(text).split("").map((ch, i) => inside(ranges, i) === backing ? ch : " ").join("")
}
