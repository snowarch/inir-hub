.pragma library

// Where Niri shows each tiled window. Niri 26.04 tells the shell every tile's size, column and row, but a tiled
// window's place on the screen only from the release after it; until then it is worked out here, the way Niri's own
// scrolling layout does (src/layout/scrolling.rs, compute_new_view_offset): the strip scrolls just far enough to show
// the active column. Every number is a logical pixel, `x` of a column counted from the start of the strip.
//
// `look` is { gap, center: "never" | "on-overflow" | "always", centerSingle, area: { x, y, w, h }, screen: { w, h } },
// `area` being what the bars leave of the screen.

// The tiled windows of one workspace as columns, left to right.
function columnsOf(windows, look) {
    const byIndex = {}
    for (const window of windows) {
        const at = window.layout ? window.layout.pos_in_scrolling_layout : null
        const size = window.layout ? window.layout.tile_size : null
        if (window.is_floating || !at || !size) continue
        const column = byIndex[at[0]] || (byIndex[at[0]] = { index: at[0], w: 0, tiles: [] })
        column.w = Math.max(column.w, size[0])
        column.tiles.push({ id: window.id, row: at[1], w: size[0], h: size[1] })
    }
    const columns = Object.keys(byIndex).map(key => byIndex[key]).sort((a, b) => a.index - b.index)
    let x = 0
    for (const column of columns) {
        column.tiles.sort((a, b) => a.row - b.row)
        const tall = column.tiles[0].h
        column.mode = column.tiles.length > 1 ? "normal"
            : tall >= look.screen.h - 0.5 && column.w >= look.screen.w - 0.5 ? "fullscreen"
            : tall >= look.area.h - 0.5 ? "maximized" : "normal"
        column.x = x
        x += column.w + look.gap
    }
    return columns
}

function paddingOf(column, look) {
    return Math.max(0, Math.min(look.gap, (look.area.w - column.w) / 2)) * (column.mode === "normal" ? 1 : 0)
}

// How far the view starts from the active column's left edge once Niri has scrolled to it from `from`.
function fitOffset(from, column, look) {
    if (column.mode === "fullscreen") return 0
    const area = look.area
    if (area.w <= column.w) return -area.x
    const padding = paddingOf(column, look)
    const start = from + area.x
    const left = column.x - padding
    const right = column.x + column.w + padding
    if (start <= left && right <= start + area.w) return from - column.x
    const toLeft = Math.abs(start - left)
    const toRight = Math.abs(start + area.w - right)
    return (toLeft <= toRight ? -padding : -(area.w - padding - column.w)) - area.x
}

function centredOffset(from, column, look) {
    if (column.mode === "fullscreen" || look.area.w <= column.w) return fitOffset(from, column, look)
    return -(look.area.w - column.w) / 2 - look.area.x
}

function offsetFor(from, columns, at, previous, look) {
    const column = columns[at]
    if (look.center === "always" || (look.centerSingle && columns.length === 1)) return centredOffset(from, column, look)
    if (look.center !== "on-overflow" || previous < 0 || previous === at) return fitOffset(from, column, look)
    const beside = columns[previous > at ? Math.min(at + 1, columns.length - 1) : Math.max(0, at - 1)]
    const first = beside.x < column.x ? beside : column
    const last = first === column ? beside : column
    return last.x + last.w - first.x + look.gap * 2 <= look.area.w
        ? fitOffset(from, column, look) : centredOffset(from, column, look)
}

// One place only fits what is on screen, whatever came before: a centred column, one as wide as the view, the first
// column, or a strip that is not wider than the view.
function certain(columns, at, look) {
    if (look.center === "always" || columns.length === 1 || at === 0) return true
    const column = columns[at]
    if (column.mode === "fullscreen" || look.area.w - column.w - 2 * paddingOf(column, look) < 2) return true
    const last = columns[columns.length - 1]
    return last.x + last.w + 2 * look.gap <= look.area.w + 2
}

function columnOf(columns, id) {
    return columns.findIndex(column => column.tiles.some(tile => tile.id === id))
}

// The view after a change: `state` is what this returned before (null at first), `activeId` the workspace's active
// window. A floating window takes the focus without moving the view, so the last tiled one stays the active one.
// `known` is false while the shell came up in the middle of a long strip and the view could be in two places.
function advance(state, columns, activeId, look) {
    if (columns.length === 0) return null
    const wanted = columnOf(columns, activeId)
    const before = state ? state.ids.map(id => columnOf(columns, id)).find(at => at >= 0) : undefined
    const held = before === undefined ? -1 : before
    const at = wanted >= 0 ? wanted : held >= 0 ? held : 0
    let from = -look.gap - look.area.x
    if (state) from = held >= 0 ? columns[held].x + state.offset : state.view

    // Closing a column opened right after the active one puts the view back where it was before it opened.
    let restore = null
    if (state && held >= 0 && at === held + 1 && !state.all.includes(columns[at].tiles[0].id))
        restore = { id: columns[at].tiles[0].id, back: columns[held].tiles[0].id, offset: state.offset }
    else if (state && state.restore && held === at && columnOf(columns, state.restore.id) === at)
        restore = state.restore
    else if (state && state.restore && columnOf(columns, state.restore.id) < 0 && columnOf(columns, state.restore.back) === at)
        from = columns[at].x + state.restore.offset

    const offset = offsetFor(from, columns, at, held, look)
    return {
        ids: columns[at].tiles.map(tile => tile.id),
        all: columns.reduce((ids, column) => ids.concat(column.tiles.map(tile => tile.id)), []),
        offset: offset,
        view: columns[at].x + offset,
        known: certain(columns, at, look) || Boolean(state && state.known),
        restore: restore
    }
}

// Each tile's rectangle on the screen.
function place(columns, state, look) {
    const rects = {}
    if (!state) return rects
    for (const column of columns) {
        const area = column.mode === "fullscreen" ? { x: 0, y: 0 } : look.area
        let y = area.y + (column.mode === "normal" ? look.gap : 0)
        for (const tile of column.tiles) {
            rects[tile.id] = { x: column.x - state.view, y: y, w: tile.w, h: tile.h }
            y += tile.h + look.gap
        }
    }
    return rects
}

// Where a window itself stands, inside its tile: Niri's own word when it gives one, which it does for every floating
// window at rest, else the place worked out for its tile. Null while neither is certain, as when the mouse carries it.
function stand(window, place, view) {
    const layout = window.layout || {}
    const told = layout.tile_pos_in_workspace_view
    const size = layout.window_size
    if (!size || (!told && (!place || !view || !view.known))) return null
    const inTile = layout.window_offset_in_tile || [0, 0]
    return { x: (told ? told[0] : place.x) + inTile[0], y: (told ? told[1] : place.y) + inTile[1], w: size[0], h: size[1] }
}

function meet(a, b) {
    return Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x) > 2 && Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) > 2
}

// Which windows keep their pane in the overview, where one layer is seen on every workspace. `spots` are all of them,
// { id, at }, the ones to be sure of first. A pane has to be wholly on the screen and may not lie over another's; two
// windows in one and the same place share it. Gives the ids that keep one, and which of them have it drawn.
function shareable(spots, screen) {
    const kept = [], drawn = []
    for (const spot of spots) {
        const at = spot.at
        if (!at || at.x < -1 || at.y < -1 || at.x + at.w > screen.w + 1 || at.y + at.h > screen.h + 1) continue
        const same = drawn.some(other => ["x", "y", "w", "h"].every(side => Math.abs(other.at[side] - at[side]) <= 2))
        if (!same && drawn.some(other => meet(other.at, at))) continue
        kept.push(spot.id)
        if (!same) drawn.push(spot)
    }
    return { kept: kept, drawn: drawn }
}

// Whether a floating window has other windows under it. `spots` is every window of its workspace, { id, floating, at },
// with `at` null where its place is not certain: that counts as under it. The active window is the topmost floating one;
// which of two others is on top Niri does not tell, so they count as under each other.
function covers(id, at, spots, activeId) {
    return spots.some(spot => spot.id !== id && !(spot.floating && spot.id === activeId) && (!spot.at || meet(at, spot.at)))
}

// What two opposite sides hold: `near` and `far` are what the family tells, `both` what Niri keeps free of windows in all.
// The side it knows less of has the difference.
function settle(near, far, both, farHasRest) {
    if (both < 0) return { near: near, far: far }
    return farHasRest ? { near: Math.min(near, both), far: both - Math.min(near, both) }
        : { near: both - Math.min(far, both), far: Math.min(far, both) }
}

// Whether iNiR's desktop lies over the panes on `output`: `text` is what Niri lists, the lowest of a layer first.
function under(text, output) {
    let layers = []
    try { layers = JSON.parse(text) } catch (error) { return false }
    const names = layers.filter(layer => layer.output === output && layer.layer === "Bottom").map(layer => layer.namespace)
    const own = names.indexOf("quickshell:zen-surface")
    return own >= 0 && names.some((name, at) => at > own && /^quickshell:w?background$/i.test(name))
}
