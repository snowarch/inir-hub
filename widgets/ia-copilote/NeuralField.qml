pragma ComponentBehavior: Bound

import QtQuick

// The synaptic network drawn while the model works. Two shapes: "field" spreads the nodes over the whole area,
// "orb" puts them on a turning sphere. Pulses run along the synapses at the pace of the tokens per second.
// The canvas only repaints while `running`; at rest it keeps its last frame and costs nothing.
Item {
    id: field

    property string mode: "field"
    property string aiState: "frozen"           // collapsed, frozen, thinking, generating
    property real activity: 0                   // 0 at rest, 1 in full activity (eased by the widget)
    property real assemble: 1                   // 0: gathered in one point, 1: spread
    property real birthRings: 0
    property real birthPulse: 0
    property bool birthActive: false
    property bool deathActive: false
    property bool connecting: false             // request sent, no token yet
    property bool streaming: false              // tokens are arriving
    property real tokensPerSecond: 0
    property bool running: false
    property int nodeCount: 36
    property real scaleFactor: 1
    property real cornerRadius: 0
    property color nodeColor: "white"
    property color edgeColor: "white"
    property color thinkColor: "white"
    property color sparkColor: "white"

    readonly property bool thinking: field.aiState === "thinking"
    readonly property bool generating: field.aiState === "generating"
    readonly property bool orb: field.mode === "orb"

    // 30 frames per second in activity, 20 during the fades.
    readonly property int frameInterval: field.thinking || field.generating ? 33 : 50

    function initNetwork(): void { canvas.initNetwork() }
    function triggerBurst(): void { canvas.triggerBurst() }
    function resetClock(): void { canvas.lastTime = 0 }
    function repaint(): void { canvas.requestPaint() }

    onModeChanged: canvas.initNetwork()
    onNodeCountChanged: canvas.initNetwork()

    Timer {
        interval: field.frameInterval
        repeat: true
        running: field.running && field.visible && field.width > 0
        onRunningChanged: if (running) canvas.lastTime = 0
        onTriggered: {
            canvas.step()
            canvas.requestPaint()
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Threaded

        property var nodes: []
        property var pulses: []
        property var edges: []          // flat: a, b, length
        property var adjacency: []      // per node: neighbour indices
        property int maxPulses: 48
        property double lastTime: 0
        property int frame: 0
        property real spin: 0
        property real emitCarry: 0
        property real smoothTps: 0
        property real lastW: 0
        property real lastH: 0

        readonly property real w: field.width
        readonly property real h: field.height
        readonly property real maxDistance: field.orb
            ? Math.max(0.55, 1.9 / Math.sqrt(Math.max(12, field.nodeCount) / 4))   // on the unit sphere
            : Math.max(36.0, 115.0 * Math.sqrt(28.0 / Math.max(12, field.nodeCount))) * field.scaleFactor

        onWChanged: syncSize()
        onHChanged: syncSize()
        Component.onCompleted: syncSize()

        function prefix(c: color): string {
            return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + ","
        }

        function initNetwork(): void {
            if (w <= 0 || h <= 0) return
            const count = Math.max(12, Math.min(256, field.nodeCount))
            const cx = w / 2
            const cy = h / 2
            const maxD = Math.sqrt(cx * cx + cy * cy)
            const list = []
            for (let i = 0; i < count; i++) {
                const angle = Math.random() * Math.PI * 2
                const speed = 0.18 + Math.random() * 0.38
                const hub = i % 6 === 0
                const node = { vx: Math.cos(angle) * speed, vy: Math.sin(angle) * speed, phase: Math.random() * Math.PI * 2,
                    flash: 0, hub: hub, radius: hub ? 3.2 : 1.6 + Math.random() * 1.4 }
                if (field.orb) {
                    // Evenly spread on the sphere (golden spiral), a little loose so it breathes.
                    const y = 1 - (i + 0.5) * 2 / count
                    const r = Math.sqrt(1 - y * y)
                    const t = i * 2.399963
                    node.sx = Math.cos(t) * r
                    node.sy = y
                    node.sz = Math.sin(t) * r
                    node.distNorm = 0.5 + node.sz * 0.5
                    node.pz = 0
                } else {
                    node.x = 8 + Math.random() * (w - 16)
                    node.y = 8 + Math.random() * (h - 16)
                    node.distNorm = Math.min(1, Math.sqrt((node.x - cx) * (node.x - cx) + (node.y - cy) * (node.y - cy)) / maxD)
                }
                list.push(node)
            }
            nodes = list
            pulses = []
            lastW = w
            lastH = h
            rebuildEdges()
        }

        function syncSize(): void {
            if (w <= 0 || h <= 0) return
            if (nodes.length === 0 || lastW <= 0 || lastH <= 0) { initNetwork(); return }
            if (!field.orb) {
                const sx = w / lastW
                const sy = h / lastH
                for (const n of nodes) { n.x *= sx; n.y *= sy }
            }
            lastW = w
            lastH = h
            rebuildEdges()
        }

        // Neighbours within reach, found through a grid: each node only looks at the cells around it.
        function rebuildEdges(): void {
            const n = nodes.length
            const list = []
            const adj = []
            for (let i = 0; i < n; i++) adj.push([])
            const md = maxDistance
            const md2 = md * md
            if (field.orb) {
                for (let i = 0; i < n; i++) {
                    const a = nodes[i]
                    for (let j = i + 1; j < n; j++) {
                        const b = nodes[j]
                        const dx = a.sx - b.sx, dy = a.sy - b.sy, dz = a.sz - b.sz
                        const d2 = dx * dx + dy * dy + dz * dz
                        if (d2 < md2) { list.push(i, j, Math.sqrt(d2)); adj[i].push(j); adj[j].push(i) }
                    }
                }
            } else {
                const cols = Math.max(1, Math.ceil(w / md))
                const grid = {}
                for (let i = 0; i < n; i++) {
                    const key = Math.floor(nodes[i].y / md) * cols + Math.floor(nodes[i].x / md)
                    ;(grid[key] = grid[key] || []).push(i)
                }
                for (let i = 0; i < n; i++) {
                    const a = nodes[i]
                    const gx = Math.floor(a.x / md)
                    const gy = Math.floor(a.y / md)
                    for (let oy = -1; oy <= 1; oy++) {
                        for (let ox = -1; ox <= 1; ox++) {
                            const cell = grid[(gy + oy) * cols + gx + ox]
                            if (!cell) continue
                            for (const j of cell) {
                                if (j <= i) continue
                                const b = nodes[j]
                                const dx = a.x - b.x, dy = a.y - b.y
                                const d2 = dx * dx + dy * dy
                                if (d2 < md2) { list.push(i, j, Math.sqrt(d2)); adj[i].push(j); adj[j].push(i) }
                            }
                        }
                    }
                }
            }
            edges = list
            adjacency = adj
        }

        function addPulse(src: int, dst: int, gen: int, speed: real, kind: int, burst: bool): void {
            if (pulses.length < maxPulses) pulses.push({ src: src, dst: dst, progress: 0, speed: speed, gen: gen, kind: kind, burst: burst })
        }

        // Pulse speed follows the tokens per second on a log scale (1 t/s slow, 100 t/s fast).
        function pulseSpeed(kind: int): real {
            const base = kind === 1 ? 0.028 + Math.random() * 0.020 : 0.018 + Math.random() * 0.014
            const pace = Math.min(1, Math.max(0, Math.log2(1 + smoothTps) / Math.log2(101)))
            return base * (0.6 + 1.4 * pace)
        }

        function spawnPulse(kind: int): void {
            if (edges.length === 0) return
            const e = Math.floor(Math.random() * (edges.length / 3)) * 3
            let a = edges[e], b = edges[e + 1]
            if (Math.random() < 0.5) { const t = a; a = b; b = t }
            addPulse(a, b, 0, pulseSpeed(kind), kind, false)
            nodes[a].flash = Math.min(1, nodes[a].flash + 0.4)
        }

        function triggerBurst(): void {
            if (nodes.length === 0) return
            // From the nodes nearest the centre (in the orb: the ones facing us).
            const order = nodes.map((n, i) => i)
            if (field.orb) {
                order.sort((a, b) => nodes[b].pz - nodes[a].pz)
            } else {
                const d = i => (nodes[i].x - w / 2) * (nodes[i].x - w / 2) + (nodes[i].y - h / 2) * (nodes[i].y - h / 2)
                order.sort((a, b) => d(a) - d(b))
            }
            for (let k = 0; k < Math.min(3, order.length); k++) {
                const from = order[k]
                nodes[from].flash = 1
                for (const nb of adjacency[from] || [])
                    if (Math.random() < 0.7) addPulse(from, nb, 0, 0.045 + Math.random() * 0.04, 0, true)
            }
            requestPaint()
        }

        function step(): void {
            const now = Date.now()
            const dt = lastTime > 0 ? Math.min(3, (now - lastTime) / 16.667) : 1
            lastTime = now
            if (w <= 0 || h <= 0 || nodes.length === 0) return
            frame++

            // Tokens per second, eased so a burst of text events does not flood the network.
            smoothTps += (field.tokensPerSecond - smoothTps) * Math.min(1, 0.08 * dt)

            const speedMult = (field.thinking ? 1.6 : field.generating ? 0.35 : field.connecting ? 0.15 : 0) * field.activity
            const friction = Math.pow(0.985, dt)
            const flashDecay = Math.pow(0.90, dt)

            if (field.orb) {
                // The sphere turns faster with the tokens; slowly while it thinks or waits.
                spin += (0.004 + 0.02 * Math.min(1, smoothTps / 60) + (field.thinking ? 0.01 : 0)) * field.activity * dt
                for (const n of nodes) {
                    n.phase += 0.04 * Math.max(0.2, speedMult) * dt
                    n.flash = n.flash > 0.01 ? n.flash * flashDecay : 0
                }
            } else {
                const pad = 8
                for (const n of nodes) {
                    n.phase += (field.connecting ? 0.03 : 0.04 * Math.max(0.2, speedMult)) * dt
                    n.flash = n.flash > 0.01 ? n.flash * flashDecay : 0
                    if (speedMult <= 0.001) continue
                    n.x += n.vx * speedMult * dt
                    n.y += n.vy * speedMult * dt
                    n.vx *= friction
                    n.vy *= friction
                    if (Math.abs(n.vx) < 0.10) n.vx += (Math.random() - 0.5) * 0.07
                    if (Math.abs(n.vy) < 0.10) n.vy += (Math.random() - 0.5) * 0.07
                    if (n.x < pad) { n.x = pad; n.vx = Math.abs(n.vx) * 0.9 }
                    else if (n.x > w - pad) { n.x = w - pad; n.vx = -Math.abs(n.vx) * 0.9 }
                    if (n.y < pad) { n.y = pad; n.vy = Math.abs(n.vy) * 0.9 }
                    else if (n.y > h - pad) { n.y = h - pad; n.vy = -Math.abs(n.vy) * 0.9 }
                }
                // Nodes drift slowly: the synapses only need checking every third frame.
                if (speedMult > 0.001 && frame % 3 === 0) rebuildEdges()
            }

            // One pulse every few tokens, at the stream's own pace (25 t/s or less: one per token).
            if (field.streaming && smoothTps > 0.1) {
                const perPulse = Math.max(1, smoothTps / 25)
                emitCarry += smoothTps * (dt / 60) / perPulse
                let count = Math.min(4, Math.floor(emitCarry))
                emitCarry -= Math.floor(emitCarry)
                while (count-- > 0) spawnPulse(field.thinking ? 1 : 0)
            } else {
                emitCarry = 0
            }

            for (let p = pulses.length - 1; p >= 0; p--) {
                const pulse = pulses[p]
                pulse.progress += pulse.speed * dt
                if (pulse.progress < 1) continue
                const target = nodes[pulse.dst]
                if (target) {
                    target.flash = Math.min(1, target.flash + (field.thinking ? 0.7 : 0.35))
                    const chainBase = pulse.burst ? 0.60 : field.thinking ? 0.45 : field.generating ? 0.20 : 0.05
                    if (pulse.gen < 3 && Math.random() < chainBase * Math.pow(0.55, pulse.gen)) {
                        const cands = (adjacency[pulse.dst] || []).filter(j => j !== pulse.src)
                        if (cands.length > 0)
                            addPulse(pulse.dst, cands[Math.floor(Math.random() * cands.length)], pulse.gen + 1, pulse.speed, pulse.kind, pulse.burst)
                    }
                }
                pulses.splice(p, 1)
            }
        }

        // Where each node is drawn this frame, and how near it is (1 in the field; front of the orb brighter).
        function project(): var {
            const pos = []
            const cx = w / 2, cy = h / 2
            const a = assembleValue()
            if (field.orb) {
                const R = Math.min(w, h) * 0.40 * (0.15 + 0.85 * a)
                const cs = Math.cos(spin), sn = Math.sin(spin)
                const tilt = 0.35, ct = Math.cos(tilt), st = Math.sin(tilt)
                for (const n of nodes) {
                    const breath = 1 + Math.sin(n.phase) * 0.025
                    const x = (n.sx * cs + n.sz * sn) * breath
                    const z0 = (-n.sx * sn + n.sz * cs) * breath
                    const y = (n.sy * ct - z0 * st) * breath
                    const z = n.sy * st + z0 * ct
                    n.pz = z
                    pos.push(cx + x * R, cy + y * R, 0.35 + 0.65 * (z + 1) / 2)
                }
            } else {
                for (const n of nodes) {
                    if (a >= 0.999) { pos.push(n.x, n.y, 1); continue }
                    const delay = n.distNorm * 0.35
                    const prog = Math.max(0, Math.min(1, (a - delay) / (1 - delay)))
                    pos.push(cx + (n.x - cx) * prog, cy + (n.y - cy) * prog, 1)
                }
            }
            return pos
        }
        function assembleValue(): real { return field.assemble }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            if (w <= 0 || h <= 0 || nodes.length === 0) return
            ctx.beginPath()
            ctx.roundedRect(0, 0, w, h, field.cornerRadius, field.cornerRadius)
            ctx.clip()

            const thinking = field.thinking
            const nodeP = prefix(thinking ? field.thinkColor : field.nodeColor)
            const edgeP = prefix(thinking ? field.thinkColor : field.edgeColor)
            const thinkP = prefix(field.thinkColor)
            const inkP = prefix(field.sparkColor)
            const cx = w / 2, cy = h / 2
            const a = assembleValue()

            if (a <= 0.001) {
                ctx.fillStyle = nodeP + "0.45)"
                ctx.beginPath()
                ctx.arc(cx, cy, 3.5, 0, Math.PI * 2)
                ctx.fill()
                return
            }

            if ((field.birthActive || field.deathActive) && field.birthRings > 0.001) {
                const maxR = Math.min(w, h) * 0.45
                ctx.lineWidth = 1.4
                for (let ring = 1; ring <= 3; ring++) {
                    const prog = field.birthRings * 1.25 - ring * 0.20
                    if (prog <= 0 || prog > 1) continue
                    ctx.strokeStyle = nodeP + (Math.sin(prog * Math.PI) * 0.35).toFixed(2) + ")"
                    ctx.beginPath()
                    ctx.arc(cx, cy, maxR * prog, 0, Math.PI * 2)
                    ctx.stroke()
                }
            }
            if (field.birthActive && field.birthPulse > 0.001) {
                ctx.fillStyle = nodeP + (0.45 + field.birthPulse * 0.5).toFixed(2) + ")"
                ctx.beginPath()
                ctx.arc(cx, cy, 3.5 + field.birthPulse * 6.5, 0, Math.PI * 2)
                ctx.fill()
            }

            const pos = project()
            const md = maxDistance

            // Quiet synapses in five alpha batches (one stroke each); lit ones one by one.
            const buckets = [[], [], [], [], []]
            const hot = []
            const alphaScale = (thinking ? 0.48 : 0.22) * a
            for (let e = 0; e < edges.length; e += 3) {
                const na = nodes[edges[e]], nb = nodes[edges[e + 1]]
                if (Math.max(na.flash, nb.flash) > 0.1) { hot.push(e); continue }
                const depth = (pos[edges[e] * 3 + 2] + pos[edges[e + 1] * 3 + 2]) / 2
                const al = (1 - edges[e + 2] / md) * alphaScale * depth
                buckets[Math.min(4, Math.floor(al / 0.1))].push(e)
            }
            ctx.lineWidth = thinking ? 1.0 : 0.8
            for (let b = 0; b < buckets.length; b++) {
                if (buckets[b].length === 0) continue
                ctx.strokeStyle = edgeP + ((b + 0.5) * 0.1).toFixed(2) + ")"
                ctx.beginPath()
                for (const e of buckets[b]) {
                    const i = edges[e] * 3, j = edges[e + 1] * 3
                    ctx.moveTo(pos[i], pos[i + 1])
                    ctx.lineTo(pos[j], pos[j + 1])
                }
                ctx.stroke()
            }
            for (const e of hot) {
                const na = nodes[edges[e]], nb = nodes[edges[e + 1]]
                const i = edges[e] * 3, j = edges[e + 1] * 3
                ctx.strokeStyle = edgeP + Math.min(0.9, (1 - edges[e + 2] / md) * alphaScale + Math.max(na.flash, nb.flash) * 0.4).toFixed(2) + ")"
                ctx.lineWidth = (thinking ? 1.0 : 0.8) + (na.flash + nb.flash) * 0.5
                ctx.beginPath()
                ctx.moveTo(pos[i], pos[i + 1])
                ctx.lineTo(pos[j], pos[j + 1])
                ctx.stroke()
            }

            if (a > 0.3) {
                for (const pulse of pulses) {
                    const i = pulse.src * 3, j = pulse.dst * 3
                    const sx = pos[i], sy = pos[i + 1], tx = pos[j], ty = pos[j + 1]
                    if (sx === undefined || tx === undefined) continue
                    const px = sx + (tx - sx) * pulse.progress
                    const py = sy + (ty - sy) * pulse.progress
                    const tail = Math.max(0, pulse.progress - (thinking ? 0.12 : 0.08))
                    const sparkP = pulse.kind === 1 ? thinkP : inkP
                    ctx.strokeStyle = sparkP + (thinking ? "0.75)" : "0.45)")
                    ctx.lineWidth = thinking ? 2.0 : 1.2
                    ctx.beginPath()
                    ctx.moveTo(sx + (tx - sx) * tail, sy + (ty - sy) * tail)
                    ctx.lineTo(px, py)
                    ctx.stroke()
                    ctx.fillStyle = sparkP + "0.95)"
                    ctx.beginPath()
                    ctx.arc(px, py, thinking ? 2.5 : 2.0, 0, Math.PI * 2)
                    ctx.fill()
                }
            }

            // Halos only on hubs and lit nodes: one arc per node otherwise.
            for (let k = 0; k < nodes.length; k++) {
                const n = nodes[k]
                const x = pos[k * 3], y = pos[k * 3 + 1], depth = pos[k * 3 + 2]
                const wave = Math.sin(n.phase)
                const alpha = Math.min(1, (0.50 + wave * 0.35 + n.flash * 0.5) * a * depth)
                const r = (n.radius + (field.generating ? wave * 0.9 : 0) + n.flash * 1.5) * Math.min(1, a * 1.2) * (field.orb ? 0.6 + 0.5 * depth : 1)
                if (n.hub || n.flash > 0.2) {
                    ctx.fillStyle = nodeP + ((0.15 + n.flash * 0.35) * depth).toFixed(2) + ")"
                    ctx.beginPath()
                    ctx.arc(x, y, r * (1.8 + n.flash * 1.2), 0, Math.PI * 2)
                    ctx.fill()
                }
                ctx.fillStyle = n.flash > 0.3 ? inkP + "1)" : nodeP + alpha.toFixed(2) + ")"
                ctx.beginPath()
                ctx.arc(x, y, Math.max(1.2, r), 0, Math.PI * 2)
                ctx.fill()
            }
        }
    }
}
