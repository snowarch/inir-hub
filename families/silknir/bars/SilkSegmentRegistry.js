.pragma library

var SEGMENTS = {
    apps:          { id: "apps",          label: "Apps",          icon: "apps",             surfaceId: "",              capsule: false, component: "segments/AppsSegment.qml" },
    workspaces:    { id: "workspaces",    label: "Workspaces",    icon: "workspaces",       surfaceId: "",              capsule: false, component: "segments/WorkspacesSegment.qml" },
    utilities:     { id: "utilities",     label: "Utilities",     icon: "tune",             surfaceId: "utilities",     capsule: true,  component: "segments/UtilitiesSegment.qml" },
    notifications: { id: "notifications", label: "Notifications", icon: "notifications",    surfaceId: "notifications", capsule: true,  component: "segments/NotificationsSegment.qml" },
    weather:       { id: "weather",       label: "Weather",       icon: "partly_cloudy_day", surfaceId: "weather",      capsule: true,  component: "segments/WeatherSegment.qml" },
    clock:         { id: "clock",         label: "Clock",         icon: "schedule",         surfaceId: "clock",         capsule: true,  component: "segments/ClockSegment.qml" },
    music:         { id: "music",         label: "Music",         icon: "album",            surfaceId: "music",         capsule: true,  component: "segments/MusicSegment.qml" },
    resources:     { id: "resources",     label: "Resources",     icon: "memory",           surfaceId: "resources",     capsule: true,  component: "segments/ResourcesSegment.qml" },
    battery:       { id: "battery",       label: "Battery",       icon: "battery_full",     surfaceId: "",              capsule: false, component: "segments/BatterySegment.qml" },
    ram:           { id: "ram",           label: "RAM",           icon: "memory",           surfaceId: "",              capsule: false, component: "segments/RamSegment.qml" },
    cpu:           { id: "cpu",           label: "CPU",           icon: "speed",            surfaceId: "",              capsule: false, component: "segments/CpuSegment.qml" },
    network:       { id: "network",       label: "Network",       icon: "wifi",             surfaceId: "",              capsule: false, component: "segments/NetworkSegment.qml" },
    updates:       { id: "updates",       label: "Updates",       icon: "system_update",    surfaceId: "updates",       capsule: true,  component: "segments/UpdatesSegment.qml" },
    tray:          { id: "tray",          label: "Tray",          icon: "widgets",          surfaceId: "",              capsule: false, component: "segments/TraySegment.qml" },
    dockToggle:    { id: "dockToggle",    label: "Dock",          icon: "dock_to_bottom",   surfaceId: "",              capsule: false, component: "segments/DockToggleSegment.qml" },
    notes:         { id: "notes",         label: "Notes",         icon: "sticky_note_2",    surfaceId: "notes",         capsule: true,  component: "segments/NotesSegment.qml" },
    focus:         { id: "focus",         label: "Focus",         icon: "timer",            surfaceId: "focus",         capsule: true,  component: "segments/FocusSegment.qml" },
    ai:            { id: "ai",            label: "AI Chat",       icon: "auto_awesome",     surfaceId: "ai",            capsule: true,  component: "segments/AiSegment.qml" },
    anime:         { id: "anime",         label: "Anime",         icon: "live_tv",          surfaceId: "anime",         capsule: true,  component: "segments/AnimeSegment.qml" },
    shelf:         { id: "shelf",         label: "Shelf",         icon: "inventory_2",      surfaceId: "shelf",         capsule: true,  component: "segments/ShelfSegment.qml" },
    vpn:           { id: "vpn",           label: "VPN",           icon: "vpn_lock",         surfaceId: "vpn",           capsule: true,  component: "segments/VpnSegment.qml" },
    game2048:      { id: "game2048",      label: "2048",          icon: "grid_view",        surfaceId: "game2048",      capsule: true,  component: "segments/Game2048Segment.qml" }
}

var ORDERED_IDS = [
    "apps", "workspaces", "utilities", "notifications",
    "weather", "clock", "music", "resources",
    "battery", "ram", "cpu", "network",
    "updates", "tray", "dockToggle",
    "notes", "focus", "ai", "anime", "shelf", "vpn", "game2048"
]

function allIds() {
    return ORDERED_IDS.slice()
}

function allSpecs() {
    var out = []
    for (var i = 0; i < ORDERED_IDS.length; i++) {
        out.push(SEGMENTS[ORDERED_IDS[i]])
    }
    return out
}

function entryFor(id) {
    var key = String(id || "")
    return SEGMENTS[key] || null
}

function surfaceIdsFor(ids) {
    var out = []
    if (!ids || typeof ids.length !== "number") return out
    for (var i = 0; i < ids.length; i++) {
        var spec = SEGMENTS[String(ids[i])]
        if (spec && spec.surfaceId && spec.surfaceId.length > 0)
            out.push(spec.surfaceId)
    }
    return out
}
