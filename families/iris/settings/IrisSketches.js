.pragma library

const desk = [
    { x: 0, y: 0, w: 1, h: 1, a: 0.07, r: 0.05 },
    { x: 0.16, y: 0.36, w: 0.68, h: 0.52, a: 0.1, r: 0.03 }
]

const layouts = {
    island: [{ x: 0.37, y: 0.05, w: 0.26, h: 0.12, r: 0.5, tone: "accent" }],
    left: [{ x: 0, y: 0, w: 0.36, h: 0.14, r: 0.05, tone: "accent" }],
    right: [{ x: 0.64, y: 0, w: 0.36, h: 0.14, r: 0.05, tone: "accent" }],
    full: [
        { x: 0, y: 0, w: 1, h: 0.1, a: 0.26 },
        { x: 0.04, y: 0.035, w: 0.1, h: 0.03, a: 0.45, r: 0.01 },
        { x: 0.82, y: 0.035, w: 0.14, h: 0.03, a: 0.45, r: 0.01 },
        { x: 0.37, y: 0, w: 0.26, h: 0.17, r: 0.05, tone: "accent" }
    ],
    pods: [
        { x: 0.03, y: 0.05, w: 0.26, h: 0.12, r: 0.5, a: 0.3 },
        { x: 0.33, y: 0.05, w: 0.34, h: 0.12, r: 0.5, tone: "accent" },
        { x: 0.71, y: 0.05, w: 0.26, h: 0.12, r: 0.5, a: 0.3 }
    ],
    menubar: [
        { x: 0, y: 0, w: 1, h: 0.07, a: 0.24 },
        { x: 0.03, y: 0.025, w: 0.05, h: 0.02, a: 0.5, r: 0.01 },
        { x: 0.1, y: 0.025, w: 0.12, h: 0.02, a: 0.35, r: 0.01 },
        { x: 0.8, y: 0.025, w: 0.17, h: 0.02, a: 0.35, r: 0.01 },
        { x: 0.41, y: 0, w: 0.18, h: 0.12, r: 0.04, tone: "accent" }
    ]
}

function onEdge(shape, edge) {
    if (edge === "bottom") return Object.assign({}, shape, { y: 1 - shape.y - shape.h })
    if (edge !== "left" && edge !== "right") return shape
    const w = shape.h * 0.6
    const x = edge === "left" ? shape.y * 0.6 : 1 - shape.y * 0.6 - w
    return Object.assign({}, shape, { x: x, y: shape.x, w: w, h: shape.w })
}

function islandLayout(value, edge) {
    return desk.concat((layouts[value] ?? layouts.island).map(shape => onEdge(shape, edge)))
}

const pieceWidth = { window: 0.12, time: 0.06, media: 0.11, visualizer: 0.06, workspaces: 0.09, "|": 0.004 }

function piece(id, x) {
    if (id === "workspaces") return [0, 1, 2].map(i => ({ x: x + i * 0.034, y: 0.14, w: 0.022, h: 0.065, r: 0.5, a: i === 0 ? 0.75 : 0.35 }))
    if (id === "visualizer") return [0.5, 0.9, 0.65, 0.35].map((level, i) => ({ x: x + i * 0.016, y: 0.29 - 0.2 * level, w: 0.009, h: 0.2 * level, r: 0.5, a: 0.55 }))
    if (id === "media") return [{ x: x, y: 0.1, w: 0.035, h: 0.14, r: 0.008, a: 0.5 }, { x: x + 0.045, y: 0.15, w: 0.065, h: 0.05, r: 0.01, a: 0.35 }]
    if (id === "window" || id === "time") return [{ x: x, y: 0.15, w: pieceWidth[id], h: 0.05, r: 0.01, a: 0.4 }]
    if (id === "|") return [{ x: x, y: 0.09, w: 0.004, h: 0.16, a: 0.3 }]
    return [{ x: x, y: 0.11, w: 0.036, h: 0.12, r: 0.01, a: 0.42 }]
}

function widthOf(id) { return id === "island" ? 0.22 : pieceWidth[id] ?? 0.036 }

function zone(ids, from, towards) {
    const gap = 0.014
    const out = []
    let x = from
    for (const id of towards > 0 ? ids : ids.slice().reverse()) {
        const w = widthOf(id)
        const left = towards > 0 ? x : x - w
        out.push(...(id === "island" ? [{ x: left, y: 0.04, w: w, h: 0.4, r: 0.5, tone: "accent" }] : piece(id, left)))
        x = towards > 0 ? x + w + gap : x - w - gap
    }
    return out
}

function barArrangement(zones) {
    const centre = zones[1] ?? []
    const span = centre.reduce((sum, id) => sum + widthOf(id), 0) + 0.014 * Math.max(0, centre.length - 1)
    return [
        { x: 0, y: 0, w: 1, h: 1, a: 0.07, r: 0.03 },
        { x: 0.1, y: 0.62, w: 0.8, h: 0.38, a: 0.1, r: 0.02 },
        { x: 0, y: 0, w: 1, h: 0.34, a: 0.2 }
    ].concat(zone(zones[0] ?? [], 0.025, 1), zone(centre, 0.5 - span / 2, 1), zone(zones[2] ?? [], 0.975, -1))
}
