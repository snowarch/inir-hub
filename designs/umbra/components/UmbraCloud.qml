import QtQuick

// Umbra's matter, as in its poster: inside a wire frame drawn in depth, a woven funnel of light twists down, narrows,
// spreads into a sheet of points and breaks up into dust that falls out of the frame, dark grains eating into it where
// it breaks. Painted once for its size from a fixed seed (the same picture every time) and kept: nothing moves, nothing
// runs while it rests. `frame` places the frame in the canvas, as shares of its width and height.
Canvas {
    id: root
    property rect frame: Qt.rect(0.34, 0.06, 0.32, 0.88)
    property int seed: 1212
    // How much there is: 1 for a poster, less for a small picture (the grain of the dust stays the same size).
    property real density: 1
    readonly property var ink: ({
        light: "#ffffff",  // iris-literal: the matter's white
        shade: "#000000",  // iris-literal: the dark grains
        lilac: "#a99be6",  // iris-literal: dust lit by the sphere
        sky: "#86aef0",    // iris-literal: dust lit by the sphere
        gold: "#dcc28c",   // iris-literal: dust lit by the sphere
        rose: "#e7a9cf"    // iris-literal: dust lit by the sphere
    })

    onWidthChanged: root.requestPaint()
    onHeightChanged: root.requestPaint()
    onFrameChanged: root.requestPaint()

    onPaint: {
        const ctx = root.getContext("2d")
        ctx.reset()
        const W = root.width, H = root.height
        if (W < 8 || H < 8) return
        let state = root.seed >>> 0
        function rnd() { // mulberry32
            state = (state + 0x6D2B79F5) >>> 0
            let t = state
            t = Math.imul(t ^ (t >>> 15), t | 1)
            t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
            return ((t ^ (t >>> 14)) >>> 0) / 4294967296
        }
        function gauss() { return Math.sqrt(-2 * Math.log(rnd() + 1e-9)) * Math.cos(2 * Math.PI * rnd()) }
        const fx = root.frame.x * W, fy = root.frame.y * H, fw = root.frame.width * W, fh = root.frame.height * H
        const k = Math.max(0.4, fh / 760)
        const amount = Math.max(0.15, root.density) * Math.min(1.6, fw * fh / (400 * 700))
        const dot = Math.max(1, 1.15 * k)
        function speck(x, y, size, alpha) {
            ctx.globalAlpha = Math.max(0, Math.min(1, alpha))
            ctx.fillRect(x - size / 2, y - size / 2, size, size)
        }

        // The frame: an open box seen from in front, its edges doubled back in depth.
        ctx.strokeStyle = root.ink.light
        ctx.lineWidth = Math.max(0.6, 0.8 * k)
        for (let i = 0; i < 7; ++i) {
            const dx = i * 1.5 * k, dyTop = i * 2.6 * k, dyBottom = i * 3.4 * k
            ctx.globalAlpha = 0.62 - i * 0.075
            ctx.beginPath()
            ctx.moveTo(fx + dx, fy + fh - dyBottom)
            ctx.lineTo(fx + dx, fy + dyTop)
            ctx.lineTo(fx + fw - dx, fy + dyTop)
            ctx.lineTo(fx + fw - dx, fy + fh - dyBottom)
            ctx.stroke()
        }
        // Its floor: the bottom edges and the lines that run back to the far corners.
        const back = 6 * 1.5 * k, backY = fy + fh - 6 * 3.4 * k
        for (let i = 0; i < 4; ++i) {
            ctx.globalAlpha = 0.55 - i * 0.1
            ctx.beginPath()
            const y = fy + fh - i * 3.4 * k * 2
            ctx.moveTo(fx + i * 1.5 * k * 2, y)
            ctx.lineTo(fx + fw - i * 1.5 * k * 2, y)
            ctx.stroke()
        }
        ctx.globalAlpha = 0.4
        ctx.beginPath()
        ctx.moveTo(fx, fy + fh); ctx.lineTo(fx + back, backY)
        ctx.moveTo(fx + fw, fy + fh); ctx.lineTo(fx + fw - back, backY)
        ctx.stroke()

        // The funnel: a woven surface that twists as it falls, wide under the lid and narrow at its waist; its folds
        // read as close contour lines, its warp as fainter threads.
        const top = fy + 0.06 * fh, waist = fy + 0.4 * fh
        const cxOf = t => fx + fw * (0.5 + 0.06 * Math.sin(2.3 * t + 0.4))
        const radiusOf = t => fw * (0.42 - 0.31 * Math.sin(Math.min(1, t * 1.08) * Math.PI * 0.56))
        function at(t, theta) {
            const a = theta + 2.9 * t
            const rr = radiusOf(t) * (1 + 0.07 * Math.sin(4 * theta + 9 * t) + 0.03 * Math.sin(11 * theta - 5 * t))
            const z = Math.sin(a)
            return { x: cxOf(t) + rr * Math.cos(a), y: top + t * (waist - top) + rr * 0.2 * z, z: z }
        }
        function thread(points, alphaOf) {
            for (let s = 1; s < points.length; ++s) {
                ctx.globalAlpha = alphaOf(points[s], s / (points.length - 1))
                ctx.beginPath(); ctx.moveTo(points[s - 1].x, points[s - 1].y); ctx.lineTo(points[s].x, points[s].y); ctx.stroke()
            }
        }
        ctx.lineWidth = Math.max(0.45, 0.6 * k)
        const fade = t => t > 0.84 ? Math.max(0, (1 - t) / 0.16) : 1
        const folds = Math.round(54 * Math.min(1.2, 0.5 + amount))
        for (let row = 0; row <= folds; ++row) {
            const t = row / folds
            const points = []
            for (let s = 0; s <= 140; ++s) points.push(at(t, s / 140 * 2 * Math.PI))
            thread(points, q => (0.05 + 0.5 * Math.pow((q.z + 1) / 2, 2)) * fade(t))
        }
        const warp = 48
        for (let j = 0; j < warp; ++j) {
            const theta = j / warp * 2 * Math.PI
            const points = []
            for (let s = 0; s <= 40; ++s) points.push(at(s / 40, theta))
            thread(points, (q, t) => (0.03 + 0.16 * (q.z + 1) / 2) * fade(t))
        }

        // Below the waist it flares into a skirt: a ring of points in close rows that runs out of the frame, rippling
        // and fraying as it opens, hollow in its middle where the funnel pours through.
        ctx.fillStyle = root.ink.light
        const sx = fx + fw * 0.5, sy = waist + 0.03 * fh
        const inner = fw * 0.16, reach = fw * 1.75, tilt = -0.08
        const ringStep = 4.2 * k / Math.sqrt(Math.min(1, amount) + 0.001)
        for (let rho = inner; rho < reach; rho += ringStep) {
            const share = (rho - inner) / (reach - inner)
            const n = Math.round(2 * Math.PI * rho / (2.3 * k))
            const swell = Math.sin(Math.PI * Math.min(1, share * 1.25))
            for (let i = 0; i < n; ++i) {
                // The far edge frays: points thin out at random as the skirt opens.
                if (share > 0.45 && rnd() < (share - 0.45) * 1.9) continue
                const phi = (i + rnd() * 0.25) / n * 2 * Math.PI
                const ex = rho * Math.cos(phi), ey = rho * 0.2 * Math.sin(phi)
                const drop = 0.07 * fh * Math.pow(share, 1.4)
                const wave = 0.04 * fh * Math.sin(2.2 * phi + share * 6.5) * share
                const x = sx + ex * Math.cos(tilt) - ey * Math.sin(tilt) + gauss() * 0.3 * k
                const y = sy + ex * Math.sin(tilt) + ey * Math.cos(tilt) + drop + wave + gauss() * 0.3 * k
                const front = (Math.sin(phi) + 1) / 2
                speck(x, y, dot * 0.95, (0.12 + 0.78 * front * front) * (0.35 + 0.65 * swell))
            }
        }

        // The spray the turn throws out to the right, and the dust that falls from the skirt.
        for (let i = 0; i < 2000 * amount; ++i)
            speck(fx + fw * (0.86 + gauss() * 0.15), sy + fh * (0.06 + gauss() * 0.06), dot * (0.7 + rnd() * 0.5), 0.12 + rnd() * 0.45)
        const tints = [root.ink.lilac, root.ink.sky, root.ink.gold, root.ink.rose]
        for (let i = 0; i < 7000 * amount; ++i) {
            const fall = Math.abs(gauss()) * 0.22 * fh
            const y = sy + 0.14 * fh + fall
            const x = fx + fw * (0.56 + 0.05 * Math.sin(fall / fh * 9)) + gauss() * (0.12 * fw + 0.45 * fall)
            const tinted = rnd() < 0.3
            ctx.fillStyle = tinted ? tints[Math.floor(rnd() * tints.length)] : root.ink.light
            speck(x, y, dot * (0.7 + rnd() * 0.6), (tinted ? 0.6 : 0.42) * (1 - fall / (0.8 * fh)) * (0.3 + rnd() * 0.7))
        }

        // The dark grains: where the funnel breaks into the skirt, black eats into the white.
        ctx.fillStyle = root.ink.shade
        for (let i = 0; i < 1800 * amount; ++i)
            speck(fx + fw * (0.6 + gauss() * 0.11), waist + fh * (0.03 + gauss() * 0.045), dot * (1.2 + rnd() * 1.6), 0.55 + rnd() * 0.45)
        ctx.globalAlpha = 1
    }
}
