.pragma library

function chevronPoints(w, h, notch, pointSide, flatStart, flatEnd, inset) {
    const pad = inset || 0
    const left = pad
    const right = Math.max(left + 2, w - pad)
    const top = pad
    const bottom = Math.max(top + 2, h - pad)
    const midY = (top + bottom) * 0.5
    const n = Math.min(notch, (right - left) * 0.35)
    if (pointSide === "left") {
        const tipX = flatStart ? left : left + n
        const notchX = flatEnd ? right : right - n
        return [{ x: tipX, y: top }, { x: right, y: top }, { x: notchX, y: midY }, { x: right, y: bottom }, { x: tipX, y: bottom }, { x: left, y: midY }]
    }
    const notchX = flatStart ? left : left + n
    const tipX = flatEnd ? right : right - n
    return [{ x: left, y: top }, { x: tipX, y: top }, { x: right, y: midY }, { x: tipX, y: bottom }, { x: left, y: bottom }, { x: notchX, y: midY }]
}

function _roundPoly(pts, radius, steps) {
    const n = pts.length
    const out = []
    for (let i = 0; i < n; i++) {
        const prev = pts[(i - 1 + n) % n]
        const curr = pts[i]
        const next = pts[(i + 1) % n]
        const v1x = prev.x - curr.x, v1y = prev.y - curr.y
        const v2x = next.x - curr.x, v2y = next.y - curr.y
        const l1 = Math.hypot(v1x, v1y) || 1
        const l2 = Math.hypot(v2x, v2y) || 1
        const r = Math.min(radius, l1 * 0.38, l2 * 0.38)
        const p1 = { x: curr.x + (v1x / l1) * r, y: curr.y + (v1y / l1) * r }
        const p2 = { x: curr.x + (v2x / l2) * r, y: curr.y + (v2y / l2) * r }
        for (let s = 0; s <= steps; s++) {
            const t = s / steps
            const mt = 1 - t
            out.push({
                x: mt * mt * p1.x + 2 * mt * t * curr.x + t * t * p2.x,
                y: mt * mt * p1.y + 2 * mt * t * curr.y + t * t * p2.y
            })
        }
    }
    return out
}

function roundPoints(w, h, notch, pointSide, flatStart, flatEnd, inset) {
    const base = chevronPoints(w, h, notch, pointSide, flatStart, flatEnd, inset)
    const r = Math.max(4, Math.min(8, h * 0.24))
    return _roundPoly(base, r, 6)
}

function _puzzleArc(cx, midY, r, degStart, degEnd, steps) {
    const pts = []
    for (let i = 0; i <= steps; i++) {
        const rad = (degStart + (degEnd - degStart) * (i / steps)) * Math.PI / 180
        pts.push({ x: cx + r * Math.cos(rad), y: midY + r * Math.sin(rad) })
    }
    return pts
}

function _puzzleMetrics(h, notch, inset) {
    const pad = inset || 0
    const spanY = Math.max(10, h - pad * 2)
    const tab = Math.max(6, Math.min(notch, 14))
    const r = Math.max(3.0, Math.min(tab * 0.48, spanY * 0.21))
    const neck = r * 0.56
    const dx = Math.sqrt(Math.max(0.25, r * r - neck * neck))
    const alpha = Math.asin(Math.min(0.95, neck / r)) * 180 / Math.PI
    return { r: r, neck: neck, dx: dx, depth: dx + r, alpha: alpha }
}

function puzzlePoints(w, h, notch, pointSide, flatStart, flatEnd, inset) {
    const pad = inset || 0
    const left = pad
    const right = Math.max(left + 12, w - pad)
    const top = pad
    const bottom = Math.max(top + 10, h - pad)
    const midY = (top + bottom) * 0.5
    const m = _puzzleMetrics(h, notch, pad)
    if (pointSide === "left") {
        const baseL = flatStart ? left : left + m.depth
        const baseR = right
        const pts = [{ x: baseL, y: top }, { x: baseR, y: top }]
        if (!flatEnd) {
            pts.push({ x: baseR, y: midY - m.neck })
            pts.push.apply(pts, _puzzleArc(baseR - m.dx, midY, m.r, 360 - m.alpha, m.alpha, 16))
            pts.push({ x: baseR, y: midY + m.neck })
        }
        pts.push({ x: baseR, y: bottom }, { x: baseL, y: bottom })
        if (!flatStart) {
            pts.push({ x: baseL, y: midY + m.neck })
            pts.push.apply(pts, _puzzleArc(baseL - m.dx, midY, m.r, m.alpha, 360 - m.alpha, 16))
            pts.push({ x: baseL, y: midY - m.neck })
        }
        return pts
    }
    const baseL = left
    const baseR = flatEnd ? right : right - m.depth
    const pts = [{ x: baseL, y: top }, { x: baseR, y: top }]
    if (!flatEnd) {
        pts.push({ x: baseR, y: midY - m.neck })
        pts.push.apply(pts, _puzzleArc(baseR + m.dx, midY, m.r, -(180 - m.alpha), 180 - m.alpha, 16))
        pts.push({ x: baseR, y: midY + m.neck })
    }
    pts.push({ x: baseR, y: bottom }, { x: baseL, y: bottom })
    if (!flatStart) {
        pts.push({ x: baseL, y: midY + m.neck })
        pts.push.apply(pts, _puzzleArc(baseL + m.dx, midY, m.r, 180 - m.alpha, -(180 - m.alpha), 16))
        pts.push({ x: baseL, y: midY - m.neck })
    }
    return pts
}

function stepPoints(w, h, notch, pointSide, flatStart, flatEnd, inset) {
    const pad = inset || 0
    const left = pad
    const right = Math.max(left + 10, w - pad)
    const top = pad
    const bottom = Math.max(top + 8, h - pad)
    const spanY = bottom - top
    const midY = (top + bottom) * 0.5
    const studHalf = Math.max(4, spanY * 0.24)
    const y1 = midY - studHalf
    const y2 = midY + studHalf
    const step = Math.max(5, Math.min(notch, 12))
    if (pointSide === "left") {
        const baseL = flatStart ? left : left + step
        const baseR = right
        const pts = [{ x: baseL, y: top }, { x: baseR, y: top }]
        if (!flatEnd) {
            pts.push({ x: baseR, y: y1 }, { x: baseR - step, y: y1 }, { x: baseR - step, y: y2 }, { x: baseR, y: y2 })
        }
        pts.push({ x: baseR, y: bottom }, { x: baseL, y: bottom })
        if (!flatStart) {
            pts.push({ x: baseL, y: y2 }, { x: baseL - step, y: y2 }, { x: baseL - step, y: y1 }, { x: baseL, y: y1 })
        }
        return pts
    }
    const baseL = left
    const baseR = flatEnd ? right : right - step
    const pts = [{ x: baseL, y: top }, { x: baseR, y: top }]
    if (!flatEnd) {
        pts.push({ x: baseR, y: y1 }, { x: baseR + step, y: y1 }, { x: baseR + step, y: y2 }, { x: baseR, y: y2 })
    }
    pts.push({ x: baseR, y: bottom }, { x: baseL, y: bottom })
    if (!flatStart) {
        pts.push({ x: baseL, y: y2 }, { x: baseL + step, y: y2 }, { x: baseL + step, y: y1 }, { x: baseL, y: y1 })
    }
    return pts
}

function shapePoints(mode, w, h, notch, pointSide, flatStart, flatEnd, inset) {
    if (mode === "round") return roundPoints(w, h, notch, pointSide, flatStart, flatEnd, inset)
    if (mode === "puzzle") return puzzlePoints(w, h, notch, pointSide, flatStart, flatEnd, inset)
    if (mode === "step") return stepPoints(w, h, notch, pointSide, flatStart, flatEnd, inset)
    return chevronPoints(w, h, notch, pointSide, flatStart, flatEnd, inset)
}

function interlockSpacing(mode, notch, overlap, h) {
    if (mode === "link") return Math.max(14, notch + 4)
    if (mode === "square") return Math.max(3, 12 - overlap)
    if (mode === "puzzle") {
        const m = _puzzleMetrics(h || 34, notch, 0.5)
        return -Math.max(3, Math.round(m.depth) - 2)
    }
    if (mode === "step") {
        const step = Math.max(5, Math.min(notch, 12))
        return -Math.max(3, step - 2)
    }
    return -Math.min(Math.max(0, notch - 1), Math.max(0, overlap))
}
