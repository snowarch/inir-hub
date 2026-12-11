.pragma library

const SEGMENTS = {
    appsStuff:  { label: "APPS AND STUFF", glyph: "▣", component: "segments/AppsStuffSegment.qml",  defaultCollapsed: false, weight: 10, tier: "anchor" },
    workspaces: { label: "WORKSPACES",     glyph: "▥", component: "segments/WorkspacesSegment.qml", defaultCollapsed: false, weight: 20, tier: "core" },
    mainMenu:   { label: "MAIN MENU",      glyph: "≡", component: "segments/MainMenuSegment.qml",   defaultCollapsed: false, weight: 90, tier: "anchor" },
    bat:        { label: "BAT",            glyph: "▮", component: "segments/BatSegment.qml",        defaultCollapsed: false, weight: 10, tier: "anchor" },
    ram:        { label: "RAM",            glyph: "▤", component: "segments/RamSegment.qml",        defaultCollapsed: false, weight: 20, tier: "telemetry" },
    music:      { label: "MUSIC",          glyph: "♪", component: "segments/MusicSegment.qml",      defaultCollapsed: false, weight: 30, tier: "utility" },
    notes:      { label: "NOTES",          glyph: "≣", component: "segments/NotesSegment.qml",      defaultCollapsed: true,  weight: 40, tier: "utility" },
    hour:       { label: "HOUR",           glyph: "◷", component: "segments/HourSegment.qml",       defaultCollapsed: true,  weight: 50, tier: "utility" },
    dock:       { label: "DOCK",           glyph: "",  component: "segments/DockSegment.qml",       defaultCollapsed: false, weight: 90, tier: "anchor" }
}

function entryFor(id) {
    const key = String(id ?? "")
    return SEGMENTS[key] ?? {
        label: key.toUpperCase(),
        glyph: "",
        component: "segments/PlaceholderSegment.qml",
        defaultCollapsed: false,
        weight: 50,
        tier: "utility"
    }
}

function weightFor(id, overrides) {
    const key = String(id ?? "")
    if (overrides && typeof overrides === "object" && Object.prototype.hasOwnProperty.call(overrides, key)) {
        const custom = Number(overrides[key])
        if (Number.isFinite(custom))
            return custom
    }
    return entryFor(key).weight ?? 50
}

function sortByHierarchy(ids, overrides) {
    const list = ids ? Array.from(ids) : []
    return list
        .map((id, idx) => ({ id: String(id), idx: idx, weight: weightFor(id, overrides) }))
        .sort((a, b) => (a.weight !== b.weight) ? (a.weight - b.weight) : (a.idx - b.idx))
        .map(entry => entry.id)
}
