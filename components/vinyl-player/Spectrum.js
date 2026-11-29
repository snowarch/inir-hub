.pragma library

// Resample cava's raw points to `count` levels between 0 and 1.
function levels(points, count, ceiling) {
    const out = new Array(count)
    const n = points ? points.length : 0
    const top = Math.max(1, ceiling || 100)
    for (let i = 0; i < count; i++) {
        if (n === 0) { out[i] = 0; continue }
        const v = points[Math.min(n - 1, Math.floor(i * n / count))] || 0
        out[i] = Math.max(0, Math.min(1, v / top))
    }
    return out
}
