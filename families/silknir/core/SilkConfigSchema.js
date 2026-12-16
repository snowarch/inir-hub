.pragma library

var VALID_FRAME_MODES = ["hidden", "ambient", "interactive"]
var VALID_BAR_OVERLAP_MODES = ["free", "dodge", "reserve"]
var VALID_THEME_PRESETS = ["silksong", "citadel", "abyss", "moss", "adaptive"]
var VALID_COLOR_SCHEMES = ["dark", "light", "auto"]
var VALID_SURFACE_DENSITIES = ["compact", "balanced", "spacious"]
var VALID_ORNAMENT_INTENSITIES = ["full", "subtle", "minimal"]
var VALID_TOAST_POSITIONS = ["bottomRight", "topRight", "bottomLeft", "topLeft"]

var VALID_SURFACE_EFFECTS = ["solid", "silkGlow", "crystal", "blurred", "liquid"]
var VALID_PANEL_MOTIONS = ["liquid", "silk", "none"]
var VALID_BAR_STYLES = ["capsules", "ribbon", "filigree", "hairline"]
var VALID_BAR_ALIGNS = ["start", "center", "end"]
var VALID_BAR_EDGES = ["top", "bottom"]
var VALID_DOCK_POSITIONS = ["bottom", "left", "right"]
var VALID_DOCK_OVERLAP_MODES = ["dodge", "reserve", "free"]
var VALID_DOCK_BEHAVIORS = ["toggle", "dodge", "always"]

var VALID_SEGMENT_IDS = [
    "apps", "workspaces", "utilities", "notifications",
    "weather", "clock", "music", "resources",
    "battery", "ram", "cpu", "network",
    "updates", "tray", "dockToggle",
    "notes", "focus", "ai", "anime", "shelf", "vpn", "game2048"
]

var VALID_ANIME_CLIS = ["anicli-esp", "ani-cli"]
var VALID_WALLPAPER_VIEW_MODES = ["skewed", "gallery", "grid"]
var VALID_LOCK_BG_MODES = ["desktop", "custom", "colour"]

var DEFAULT_TOP_SEGMENTS = ["utilities", "notifications", "weather", "clock"]
var DEFAULT_BOTTOM_SEGMENTS = ["music", "resources"]

var KEY_ALIASES = {
    topBarEnabled: "barTopEnabled",
    bottomBarEnabled: "barBottomEnabled",
    "wallpapers.viewMode": "wallpaperViewMode"
}

var DEFAULTS = {
    version: 1,
    themePreset: "silksong",
    customAccent: "",
    colorScheme: "dark",
    panelAlpha: 78,
    surfaceDensity: "balanced",
    ornamentIntensity: "full",
    halo: true,
    eco: false,
    surfaceEffect: "solid",
    effectIntensity: 60,
    panelMotion: "liquid",
    frameMode: "interactive",
    frameShowCorners: true,
    frameShowCrest: true,
    frameShowBorder: true,
    frameMarginScale: 100,
    desktopMenuEnabled: true,
    barOverlapMode: "dodge",
    barStyle: "capsules",
    barTopEnabled: true,
    barBottomEnabled: true,
    topBarAlign: "end",
    bottomBarAlign: "start",
    bottomBarEdge: "bottom",
    topSegments: DEFAULT_TOP_SEGMENTS,
    bottomSegments: DEFAULT_BOTTOM_SEGMENTS,
    railEnabled: true,
    tabEnabled: true,
    capsuleUtilities: true,
    capsuleNotifications: true,
    capsuleWeather: true,
    capsuleClock: true,
    capsuleMusic: true,
    capsuleResources: true,
    dockEnabled: false,
    dockPosition: "bottom",
    dockOverlapMode: "dodge",
    dockBehavior: "toggle",
    dockCloseOnActivate: true,
    dockIconSize: 32,
    dockTintIcons: false,
    quickShowPrivacy: true,
    quickShowConnections: true,
    quickShowToggles: true,
    quickShowTools: true,
    quickShowAudio: true,
    quickShowBrightness: true,
    quickShowWidgetShortcuts: true,
    widgets: true,
    backdropEnabled: true,
    backdropScrimOpacity: 42,
    syncAdaptiveOnWallpaper: false,
    wallpaperLivePreview: true,
    wallpaperTarget: "main",
    wallpaperViewMode: "skewed",
    drawerCloseOnLaunch: true,
    drawerShowModeChips: true,
    drawerShowFooterHints: true,
    drawerShowDefaultApps: true,
    customLock: false,
    lockBackgroundMode: "desktop",
    lockBackgroundPath: "",
    lockBlur: 24,
    lockScrim: 62,
    lockShowClock: true,
    lockShowMedia: true,
    lockShowLyrics: false,
    lockShowPowerActions: true,
    lockShowStatus: true,
    sessionConfirm: true,
    toastsEnabled: true,
    toastDurationMs: 7000,
    toastPosition: "bottomRight",
    osdEnabled: true,
    osdDurationMs: 1500,
    notesItems: [],
    animeFollowing: [],
    animeCli: "anicli-esp",
    game2048BestScore: 0
}

var ENUM_MAP = {
    frameMode: { list: VALID_FRAME_MODES, fallback: "interactive" },
    barOverlapMode: { list: VALID_BAR_OVERLAP_MODES, fallback: "dodge" },
    themePreset: { list: VALID_THEME_PRESETS, fallback: "silksong" },
    colorScheme: { list: VALID_COLOR_SCHEMES, fallback: "dark" },
    surfaceDensity: { list: VALID_SURFACE_DENSITIES, fallback: "balanced" },
    ornamentIntensity: { list: VALID_ORNAMENT_INTENSITIES, fallback: "full" },
    toastPosition: { list: VALID_TOAST_POSITIONS, fallback: "bottomRight" },
    surfaceEffect: { list: VALID_SURFACE_EFFECTS, fallback: "solid" },
    panelMotion: { list: VALID_PANEL_MOTIONS, fallback: "liquid" },
    barStyle: { list: VALID_BAR_STYLES, fallback: "capsules" },
    topBarAlign: { list: VALID_BAR_ALIGNS, fallback: "end" },
    bottomBarAlign: { list: VALID_BAR_ALIGNS, fallback: "start" },
    bottomBarEdge: { list: VALID_BAR_EDGES, fallback: "bottom" },
    dockPosition: { list: VALID_DOCK_POSITIONS, fallback: "bottom" },
    dockOverlapMode: { list: VALID_DOCK_OVERLAP_MODES, fallback: "dodge" },
    dockBehavior: { list: VALID_DOCK_BEHAVIORS, fallback: "toggle" },
    wallpaperTarget: { list: ["main", "backdrop", "both"], fallback: "main" },
    wallpaperViewMode: { list: VALID_WALLPAPER_VIEW_MODES, fallback: "skewed" },
    lockBackgroundMode: { list: VALID_LOCK_BG_MODES, fallback: "desktop" },
    animeCli: { list: VALID_ANIME_CLIS, fallback: "anicli-esp" }
}

var INT_MAP = {
    panelAlpha: { min: 45, max: 96, fallback: 78 },
    effectIntensity: { min: 0, max: 100, fallback: 60 },
    frameMarginScale: { min: 50, max: 140, fallback: 100 },
    backdropScrimOpacity: { min: 10, max: 85, fallback: 42 },
    toastDurationMs: { min: 3000, max: 15000, fallback: 7000 },
    osdDurationMs: { min: 800, max: 4000, fallback: 1500 },
    dockIconSize: { min: 24, max: 52, fallback: 32 },
    lockBlur: { min: 0, max: 100, fallback: 24 },
    lockScrim: { min: 0, max: 100, fallback: 62 },
    game2048BestScore: { min: 0, max: 9999999, fallback: 0 }
}

function resolveKey(key) {
    var k = String(key || "")
    return KEY_ALIASES[k] || k
}

function clampInt(value, minV, maxV, fallback) {
    var numeric = Number(value)
    if (!Number.isFinite(numeric)) return fallback
    return Math.max(minV, Math.min(maxV, Math.round(numeric)))
}

function normEnum(value, allowed, fallback) {
    var raw = String(value === undefined || value === null ? "" : value).trim()
    for (var i = 0; i < allowed.length; i++) {
        if (allowed[i] === raw) return raw
    }
    var low = raw.toLowerCase()
    for (var j = 0; j < allowed.length; j++) {
        if (String(allowed[j]).toLowerCase() === low)
            return String(allowed[j])
    }
    return fallback
}

function isValidHex(raw) {
    var s = String(raw === undefined || raw === null ? "" : raw).trim()
    if (s.length === 0) return true
    var p = s.charAt(0) === "#" ? s : ("#" + s)
    return /^#[0-9a-fA-F]{6}$/.test(p)
}

function normHex(raw) {
    var s = String(raw === undefined || raw === null ? "" : raw).trim()
    if (s.length === 0) return ""
    var p = s.charAt(0) === "#" ? s : ("#" + s)
    return /^#[0-9a-fA-F]{6}$/.test(p) ? p.toLowerCase() : ""
}

function isListLike(v) {
    return v !== null && v !== undefined && typeof v === "object" && typeof v.length === "number"
}

function cloneStringList(v) {
    if (!isListLike(v)) return []
    var out = []
    for (var i = 0; i < v.length; i++) {
        out.push(String(v[i]))
    }
    return out
}

function normSegmentList(val, fallback) {
    if (!isListLike(val)) return cloneStringList(fallback)
    var out = []
    var seen = {}
    for (var i = 0; i < val.length; i++) {
        var raw = String(val[i] || "").trim()
        var matched = ""
        for (var j = 0; j < VALID_SEGMENT_IDS.length; j++) {
            if (VALID_SEGMENT_IDS[j] === raw || VALID_SEGMENT_IDS[j].toLowerCase() === raw.toLowerCase()) {
                matched = VALID_SEGMENT_IDS[j]
                break
            }
        }
        if (matched.length > 0 && !seen[matched]) {
            seen[matched] = true
            out.push(matched)
        }
    }
    return out
}

function normalizeValue(key, val) {
    var k = resolveKey(key)
    if (ENUM_MAP[k]) {
        var e = ENUM_MAP[k]
        return normEnum(val, e.list, e.fallback)
    }
    if (INT_MAP[k]) {
        var r = INT_MAP[k]
        return clampInt(val, r.min, r.max, r.fallback)
    }
    if (k === "customAccent") return normHex(val)
    if (k === "lockBackgroundPath") return String(val === undefined || val === null ? "" : val).trim()
    if (k === "topSegments") return normSegmentList(val, DEFAULT_TOP_SEGMENTS)
    if (k === "bottomSegments") return normSegmentList(val, DEFAULT_BOTTOM_SEGMENTS)
    if (k === "notesItems") return cloneStringList(val).map(function (s) { return s.trim() }).filter(function (s) { return s.length > 0 })
    if (k === "animeFollowing") return cloneStringList(val).filter(function (s) { return s.trim().length > 0 })
    if (typeof DEFAULTS[k] === "boolean") return Boolean(val)
    return val
}

function defaultFor(key) {
    var k = resolveKey(key)
    var d = DEFAULTS[k]
    if (isListLike(d)) return cloneStringList(d)
    return d
}

function valuesEqual(a, b) {
    if (isListLike(a) || isListLike(b)) {
        if (!isListLike(a) || !isListLike(b)) return false
        if (a.length !== b.length) return false
        for (var i = 0; i < a.length; i++) {
            if (String(a[i]) !== String(b[i])) return false
        }
        return true
    }
    return a === b
}
