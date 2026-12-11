.pragma library
function toggle(key, label, note) { return { type: "switch", key: key, label: label, note: note || "" } }
function choice(key, label, options, note) { return { type: "choice", key: key, label: label, note: note || "", options: options.map(function (o) { return { value: o[0], label: o[1] } }) } }
function level(key, label, from, to, step, unit, note) { return { type: "level", key: key, label: label, note: note || "", from: from, to: to, step: step, unit: unit || "" } }
function text(key, label, placeholder, note) { return { type: "text", key: key, label: label, placeholder: placeholder || "", note: note || "" } }
function list(key, label, options, note) { return { type: "list", key: key, label: label, note: note || "", options: options.map(function (o) { return { value: o[0], label: o[1] } }) } }
function system(path, label, kind, fallback, more) { var r = { type: kind, base: true, key: path, label: label, note: "", fallback: fallback, options: [] }; for (var k in (more || {})) r[k] = more[k]; r.options = r.options.map(function (o) { return { value: o[0], label: o[1] } }); return r }
function action(act, label, button, note) { return { type: "action", act: act, label: label, button: button, note: note || "" } }
var allSegments = [["appsStuff", "APPS/STUFF"], ["workspaces", "WORKSPACES"], ["mainMenu", "MAIN MENU"], ["bat", "BATTERY"], ["ram", "RAM"], ["music", "MUSIC"], ["notes", "NOTES"], ["hour", "CLOCK"], ["dock", "DOCK"]]
var pages = [
  { id: "look", code: "A-01", tag: "LOOK", title: "Look & TUI Geometry", summary: "Classic sharp TUI, interlocking bar shapes, themes and typography", sections: [
    { title: "PALETTE & THEMES", rows: [choice("look.theme", "Theme preset", [["classic", "Classic Crimson"], ["retroHud", "Retro HUD Sand"], ["softEmber", "Soft Ember"], ["stealth", "Stealth Slate"], ["wallpaperSoft", "Wallpaper Soft"], ["wallpaperVivid", "Wallpaper Vivid"], ["custom", "Custom Hex"]]), text("look.accent", "Default crimson hex", "hex"), text("look.customAccent", "Custom accent hex", "hex"), choice("look.scheme", "Color scheme", [["dark", "Dark"], ["light", "Light"], ["auto", "Auto"]])] },
    { title: "SEGMENT INTERLOCK & BORDERS", rows: [choice("look.shape", "Segment shape", [["chevron", "Chevron"], ["puzzle", "Puzzle"], ["step", "Step / Lego"], ["link", "Node Link"], ["square", "Square"], ["round", "Round"]]), choice("look.labels", "Segment labels", [["glyph", "Glyph"], ["text", "Text"], ["none", "None"]]), level("look.notch", "Chevron / Tab depth", 6, 20, 1, "px"), level("look.overlap", "Segment overlap", 0, 16, 1, "px"), level("look.borderWidth", "Border width", 1, 3, 1, "px"), level("look.corners", "Corner radius", 0, 16, 1, "px"), toggle("look.doubleBorder", "Double TUI inner border"), toggle("look.glow", "Lightweight neon border glow"), toggle("look.blur", "Translucent panels & blur"), level("look.surfaceAlpha", "Panel opacity", 0.50, 1.00, 0.04, "percent"), level("look.borderAlpha", "Border contrast", 0.08, 0.80, 0.04, "percent")] },
    { title: "TYPOGRAPHY & MOTION", rows: [text("look.font", "UI monospace font", "Share Tech Mono"), text("look.displayFont", "Display clock font", "VT323"), level("look.fontScale", "Font scale", 0.85, 1.40, 0.05, "x"), level("look.motion", "Motion scale", 0.0, 2.0, 0.1, "x")] }
  ] },
  { id: "bars", code: "A-02", tag: "BARS", title: "Chevron Bars", summary: "Top and bottom bar layout, alignment, segments and collapsed state", sections: [
    { title: "GLOBAL BAR GEOMETRY", rows: [toggle("bars.reserveSpace", "Reserve compositor strut space"), level("bars.height", "Bar height", 26, 48, 1, "px"), level("bars.margin", "Screen edge margin", 0, 20, 1, "px"), list("bars.collapsedSegments", "Collapsed segments", allSegments)] },
    { title: "TOP BAR", rows: [toggle("bars.top.enabled", "Enable top bar"), choice("bars.top.edge", "Screen edge", [["top", "Top"], ["bottom", "Bottom"]]), choice("bars.top.align", "Horizontal alignment", [["start", "Start"], ["center", "Center"], ["end", "End"]]), list("bars.top.segments", "Active top segments", allSegments)] },
    { title: "BOTTOM BAR", rows: [toggle("bars.bottom.enabled", "Enable bottom bar"), choice("bars.bottom.edge", "Screen edge", [["bottom", "Bottom"], ["top", "Top"]]), choice("bars.bottom.align", "Horizontal alignment", [["start", "Start"], ["center", "Center"], ["end", "End"]]), list("bars.bottom.segments", "Active bottom segments", allSegments)] }
  ] },
  { id: "widgets", code: "A-03", tag: "WIDGETS", title: "Desktop TUI Widgets", summary: "Visibility, dimensions, layout mode and Cava visualizer", sections: [
    { title: "VISIBILITY & LAYOUT", rows: [toggle("widgets.enabled", "Enable desktop widgets"), toggle("widgets.grouped", "Group widgets in single HUD container"), toggle("widgets.showClock", "Show clock & date card"), toggle("widgets.showWeather", "Show weather telemetry card"), toggle("widgets.showMedia", "Show vinyl media card"), toggle("widgets.showVisualizer", "Show Cava audio visualizer"), toggle("widgets.vinylSpin", "Rotate vinyl disc during playback")] },
    { title: "CARD DIMENSIONS", rows: [level("widgets.clockW", "Clock card width", 190, 420, 10, "px"), level("widgets.weatherW", "Weather card width", 190, 420, 10, "px"), level("widgets.mediaW", "Media card width", 260, 640, 12, "px"), level("widgets.width", "Grouped HUD width", 320, 760, 20, "px"), action("resetWidgets", "Reset widget positions & sizes", "RESET POS")] }
  ] },
  { id: "core", code: "A-04", tag: "CORE", title: "TUI Core & Overview", summary: "Two-panel launcher and system overview behavior", sections: [
    { title: "CORE PANEL", rows: [choice("core.mode", "Core activation mode", [["onDemand", "On Demand"], ["pinned", "Pinned"], ["off", "Disabled"]]), toggle("core.adjacent", "Dock adjacent to active bar")] }
  ] },
  { id: "background", code: "A-05", tag: "BACKGND", title: "Wallpaper & Backdrop", summary: "Contrast dimming, overview backdrop and wallpaper selector", sections: [
    { title: "CONTRAST & BACKDROP", rows: [toggle("background.dimWallpaper", "Dim desktop wallpaper"), level("background.dimOpacity", "Wallpaper dim opacity", 0.0, 0.90, 0.05, "percent"), toggle("background.backdropEnable", "Enable overview backdrop"), level("background.backdropDim", "Backdrop dim opacity", 0.10, 0.85, 0.05, "percent")] },
    { title: "WALLPAPER SELECTOR", rows: [choice("background.wallpaperMode", "Selector layout", [["reel", "Reel"], ["gallery", "Gallery"], ["grid", "Grid"]]), choice("background.wallpaperTarget", "Apply target", [["main", "Main"], ["backdrop", "Backdrop"], ["both", "Both"]]), action("openWallpapers", "Open wallpaper selector", "OPEN")] }
  ] },
  { id: "performance", code: "A-06", tag: "PERF", title: "Performance & Telemetry", summary: "Low-power integration and resource polling cadence", sections: [
    { title: "RESOURCE BUDGET", rows: [toggle("performance.followShell", "Follow shell Low Power & reduced motion"), level("performance.metricsIntervalMs", "Telemetry update interval", 500, 5000, 100, "ms")] }
  ] },
  { id: "notes", code: "A-07", tag: "NOTES", title: "Scratchpad Notes", summary: "Manage persisted TUI notes", sections: [
    { title: "NOTES STORAGE", rows: [action("clearNotes", "Clear all saved notes", "CLEAR NOTES")] }
  ] },
  { id: "system", code: "A-08", tag: "SYSTEM", title: "Shell & Host Settings", summary: "Language, overlay mode, terminal command, clock format and weather", sections: [
    { title: "SETTINGS & SHELL", rows: [system("language.ui", "Interface language", "choice", "auto", { options: [["auto", "System Auto"], ["en_US", "English (en_US)"], ["es_ES", "Español (es_ES)"]] }), toggle("settings.overlay", "Open Settings as desktop overlay"), system("apps.terminal", "Default terminal command", "text", "kitty", { placeholder: "kitty / foot / wezterm" }), system("time.format", "Clock format", "choice", "hh:mm", { options: [["hh:mm", "24h"], ["h:mm ap", "12h"], ["h:mm AP", "12h AM/PM"]] }), system("weather.city", "Weather location", "text", "", { placeholder: "Tulua" }), system("weather.useUSCS", "Use Fahrenheit", "switch", false), system("performance.lowPower", "Global shell Low Power mode", "switch", false)] }
  ] },
  { id: "about", code: "A-09", tag: "ABOUT", title: "aRaWaTo // TUI Shell", summary: "Configuration state and factory reset", sections: [
    { title: "CONFIGURATION STATE", rows: [action("restoreAll", "Restore all aRaWaTo defaults", "RESTORE DEFAULTS")] }
  ] }
]
function allRows() { var out = []; for (var i = 0; i < pages.length; i++) { var p = pages[i]; for (var j = 0; j < p.sections.length; j++) { var s = p.sections[j]; for (var k = 0; k < s.rows.length; k++) out.push(Object.assign({ pageId: p.id, pageCode: p.code, pageTitle: p.title, sectionTitle: s.title }, s.rows[k])) } } return out }

