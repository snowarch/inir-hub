// Sound in, plate out. `points` are cava's bars; mirrored means the bass sits in the middle, one side per ear.
export function hear(points, mirrored) {
    const n = mirrored ? Math.floor(points.length / 2) : points.length
    if (n < 6) return { loud: 0, pitch: 0.4, low: 0, high: 0 }
    let sum = 0, at = 0, low = 0, high = 0, best = [-1, -1]
    const cut = Math.floor(n * 0.4)
    for (let i = 0; i < n; ++i) {
        const v = mirrored ? (points[n - 1 - i] + points[n + i]) / 2 : points[i], e = v * v
        sum += e; at += e * i
        const half = i < cut ? 0 : 1
        if (v > best[half]) { best[half] = v; if (half) high = (i - cut) / (n - cut); else low = i / cut }
    }
    return { loud: Math.max(best[0], best[1], 0), pitch: sum > 0 ? at / sum / (n - 1) : 0.4, low: low, high: high }
}
// The deepest strong note picks one side of the shape, the strongest high note the other. A higher sound overall
// makes finer lines (7 = about the octaves cava spans), so slowing a song opens the pattern up.
export function shape(h) {
    const m = 1 + Math.min(3, Math.floor(h.low * 4)), n = m + 2 + Math.min(3, Math.floor(h.high * 6))
    const zoom = Math.max(0.6, Math.min(1.35, Math.pow(2, (h.pitch - 0.52) * 7)))
    return { m: m, n: n, sign: (m + n) % 2 ? 0.6 : -0.6, zoom: Math.round(zoom * 20) / 20 }
}

// A drawing is text: the pad's width over its height, then strokes, each its thickness and its points.
// "2.091|28:120,300 140,310;50:700,500", all in thousandths of the pad's height. A stroke without a thickness is 28.
export function strokes(text) {
    const cut = String(text ?? "").split("|"), aspect = Number(cut[0])
    if (cut.length !== 2 || !(aspect > 0)) return { aspect: 1, lines: [] }
    const lines = []
    for (const piece of cut[1].split(";")) {
        const at = piece.indexOf(":"), w = at < 0 ? 28 : Number(piece.slice(0, at)), p = []
        for (const pair of piece.slice(at + 1).split(" ")) {
            const v = pair.split(","), x = Number(v[0]) / 1000, y = Number(v[1]) / 1000
            if (v.length === 2 && isFinite(x) && isFinite(y)) p.push([x, y])
        }
        if (p.length > 0 && w > 0) lines.push({ w: w / 1000, p: p })
    }
    return { aspect: aspect, lines: lines }
}
export function write(aspect, lines) {
    return lines.length === 0 ? "" : aspect.toFixed(3) + "|" + lines.map(l => Math.round(l.w * 1000) + ":"
        + l.p.map(p => Math.round(p[0] * 1000) + "," + Math.round(p[1] * 1000)).join(" ")).join(";")
}
// The saved drawings with this one in them: a name already there keeps its place and gets the new drawing.
export function kept(saved, name, drawing) {
    const one = { name: name, drawing: drawing }
    return saved.some(old => old.name === name) ? saved.map(old => old.name === name ? one : old) : saved.concat([one])
}
// The strokes on a plate of another shape: whole, centred, never stretched.
export function fitted(drawing, aspect) {
    const f = Math.min(1, aspect / drawing.aspect)
    return drawing.lines.map(l => ({ w: l.w * f, p: l.p.map(p => [(p[0] - drawing.aspect / 2) * f + aspect / 2, (p[1] - 0.5) * f + 0.5]) }))
}
// The strokes without what an eraser of radius r touches between two places; a stroke cut in the middle becomes two.
export function erased(lines, a, b, r) {
    const out = [], dx = b[0] - a[0], dy = b[1] - a[1], len = dx * dx + dy * dy
    const hit = (p, reach) => {
        const t = len > 0 ? Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len)) : 0
        return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy) < reach
    }
    for (const line of lines) {
        const reach = r + line.w / 2, fine = [line.p[0]]
        for (let i = 1; i < line.p.length; ++i) {
            const p = line.p[i - 1], q = line.p[i], n = Math.ceil(Math.hypot(q[0] - p[0], q[1] - p[1]) / 0.015)
            for (let k = 1; k <= n; ++k) fine.push([p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n])
        }
        if (!fine.some(p => hit(p, reach))) { out.push(line); continue }
        let run = []
        for (const p of fine) {
            if (!hit(p, reach)) { run.push(p); continue }
            if (run.length > 0) out.push({ w: line.w, p: run })
            run = []
        }
        if (run.length > 0) out.push({ w: line.w, p: run })
    }
    return out
}
// A map of the plate for the sand: 0 in the middle of a stroke, rising to its edge and on with the distance from it.
// `share` is how much of the plate the strokes cover. Slow on a big drawing, so chart.mjs runs it off the shell's thread.
export function chart(text, columns, rows) {
    const unit = 128 / Math.max(columns, rows), w = Math.max(8, Math.round(columns * unit)), h = Math.max(8, Math.round(rows * unit))
    const size = Math.sqrt(w * h), least = 2.2 * unit, ax = [], ay = [], bx = [], by = [], half = []
    const far = new Float32Array(w * h).fill(1e9), who = new Int32Array(w * h).fill(-1)
    function offer(x, y, s) {
        const dx = bx[s] - ax[s], dy = by[s] - ay[s], px = x + 0.5 - ax[s], py = y + 0.5 - ay[s], len = dx * dx + dy * dy
        const t = len > 0 ? Math.max(0, Math.min(1, (px * dx + py * dy) / len)) : 0, ex = px - t * dx, ey = py - t * dy
        const d = Math.sqrt(ex * ex + ey * ey) - half[s], i = y * w + x
        if (d < far[i]) { far[i] = d; who[i] = s }
    }
    for (const line of fitted(strokes(text), w / h)) for (let i = 0; i < line.p.length; ++i) {
        const a = line.p[Math.max(0, i - 1)], b = line.p[i], s = half.length
        ax.push(a[0] * h); ay.push(a[1] * h); bx.push(b[0] * h); by.push(b[1] * h); half.push(Math.max(least, line.w * h / 2))
        const steps = Math.ceil(Math.max(Math.abs(bx[s] - ax[s]), Math.abs(by[s] - ay[s])) * 2) + 1
        for (let k = 0; k <= steps; ++k) {
            const x = Math.floor(ax[s] + (bx[s] - ax[s]) * k / steps), y = Math.floor(ay[s] + (by[s] - ay[s]) * k / steps)
            if (x >= 0 && y >= 0 && x < w && y < h) offer(x, y, s)
        }
    }
    // The nearest stroke is handed from neighbour to neighbour, down the map and back up.
    function pass(x, y, s) {
        const row = (y - s) * w, up = y - s >= 0 && y - s < h, i = y * w + x
        const side = x - s >= 0 && x - s < w ? who[i - s] : -1
        if (side >= 0 && side !== who[i]) offer(x, y, side)
        if (!up) return
        for (let nx = Math.max(0, x - 1); nx <= Math.min(w - 1, x + 1); ++nx) { const n = who[row + nx]; if (n >= 0 && n !== who[i]) offer(x, y, n) }
    }
    for (let y = 0; y < h; ++y) { for (let x = 0; x < w; ++x) pass(x, y, 1); for (let x = w - 2; x >= 0; --x) { const n = who[y * w + x + 1]; if (n >= 0) offer(x, y, n) } }
    for (let y = h - 1; y >= 0; --y) { for (let x = w - 1; x >= 0; --x) pass(x, y, -1); for (let x = 1; x < w; ++x) { const n = who[y * w + x - 1]; if (n >= 0) offer(x, y, n) } }
    let inside = 0; const shades = new Array(far.length)
    for (let i = 0; i < far.length; ++i) {
        const d = far[i]; if (d < 0) inside++
        const e = d < 0 ? 0.02 * (1 + d / half[who[i]]) : 0.02 + d / size
        shades[i] = Math.round(255 * Math.min(1, Math.sqrt(e / 1.6)))
    }
    // A plain-text grey picture (PGM), which an Image reads by itself.
    return { share: inside / far.length, picture: "data:image/x-portable-graymap,P2%20" + w + "%20" + h + "%20255%20" + shades.join("%20") }
}
