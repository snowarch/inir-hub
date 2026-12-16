.pragma library

function toggle(key, label, note, more) {
    var r = { type: "switch", key: key, label: label, note: note || "" }
    for (var k in (more || {})) r[k] = more[k]
    return r
}
function choice(key, label, options, note, more) {
    var r = { type: "choice", key: key, label: label, note: note || "", options: (options || []).map(function (o) { return { value: o[0], label: o[1] } }) }
    for (var k in (more || {})) r[k] = more[k]
    return r
}
function level(key, label, from, to, step, unit, note, more) {
    var r = { type: "level", key: key, label: label, note: note || "", from: from, to: to, step: step, unit: unit || "" }
    for (var k in (more || {})) r[k] = more[k]
    return r
}
function text(key, label, placeholder, note, more) {
    var r = { type: "text", key: key, label: label, placeholder: placeholder || "", note: note || "" }
    for (var k in (more || {})) r[k] = more[k]
    return r
}
function list(key, label, options, note) {
    return { type: "list", key: key, label: label, note: note || "", options: (options || []).map(function (o) { return { value: o[0], label: o[1] } }) }
}
function system(path, label, kind, fallback, more) {
    var r = { type: kind, base: true, key: path, label: label, note: "", fallback: fallback, options: [] }
    for (var k in (more || {})) r[k] = more[k]
    r.options = (r.options || []).map(function (o) { return Array.isArray(o) ? { value: o[0], label: o[1] } : o })
    return r
}
function action(act, label, button, note) {
    return { type: "action", act: act, label: label, button: button, note: note || "" }
}

var allSegments = [
    ["appsStuff", "APPS/STUFF"], ["workspaces", "WORKSPACES"], ["mainMenu", "MAIN MENU"],
    ["bat", "BATTERY"], ["ram", "RAM"], ["cpu", "CPU"], ["net", "NETWORK"],
    ["music", "MUSIC"], ["weather", "WEATHER"], ["notes", "NOTES"],
    ["ai", "AI CHAT"], ["anime", "ANIME"], ["focus", "FOCUS/TODO"],
    ["shelf", "SHELF"], ["updates", "UPDATES"], ["vpn", "VPN"], ["hour", "CLOCK"], ["dock", "DOCK"]
]
var cornerActions = [
    ["none", "Disabled"], ["overview", "Overview"], ["quickpanel", "Quick Panel"],
    ["wallpaper", "Wallpapers"], ["screenshot", "Screenshot"], ["lock", "Lock Screen"], ["settings", "Settings"]
]
var idleTimes = [[0, "Never"], [60, "1 min"], [180, "3 min"], [300, "5 min"], [600, "10 min"], [900, "15 min"], [1800, "30 min"]]

var pages = [
    { id: "look", code: "A-01", tag: "LOOK", title: "Look, Style & Effects", summary: "Paleta TUI, estilo de paneles, efectos opcionales (apagados por defecto) y tipografía", preview: true, sections: [
        { title: "PALETTE & THEMES", rows: [
            choice("look.theme", "Theme preset", [["classic", "Classic Crimson"], ["wallpaperSoft", "Wallpaper Soft"], ["wallpaperVivid", "Wallpaper Vivid"], ["retroHud", "Retro HUD Sand"], ["softEmber", "Soft Ember"], ["stealth", "Stealth Slate"], ["custom", "Custom Hex"]], "wallpaperSoft es el modo dinámico por defecto al sincronizar fondo"),
            choice("look.panelStyle", "Panel surface style", [["tui", "TUI Sharp"], ["materialGlass", "Material Glass"], ["retroHud", "Retro HUD"], ["minimal", "Minimal Hairline"]], "Material Glass activa paneles translúcidos con blur (se apaga en Low Power)"),
            text("look.accent", "Default crimson hex", "hex"),
            text("look.customAccent", "Custom accent hex", "hex"),
            choice("look.scheme", "Color scheme", [["dark", "Dark"], ["light", "Light"], ["auto", "Auto"]]),
            system("appearance.palette.type", "Material / Color profile scheme", "choice", "auto", { options: [["auto", "Auto"], ["scheme-tonal-spot", "Tonal Spot"], ["scheme-expressive", "Expressive"], ["scheme-content", "Content"], ["scheme-fidelity", "Fidelity"], ["scheme-neutral", "Neutral"], ["scheme-monochrome", "Monochrome"], ["scheme-rainbow", "Rainbow"]] }),
            system("appearance.palette.harmony", "Accent harmony", "choice", "accent", { options: [["accent", "Beside Accent"], ["scheme", "Full Scheme"]] }),
            system("appearance.wallpaperTheming.autoDarkLightMode", "Auto dark/light from wallpaper", "switch", false),
            system("appearance.wallpaperTheming.colorStrength", "Wallpaper color strength", "level", 1.0, { from: 0.4, to: 1.5, step: 0.1, unit: "x" })
        ] },
        { title: "OPTIONAL EFFECTS (OFF BY DEFAULT)", rows: [
            toggle("look.blur", "Translucent panels & blur", "Opcional; desactivado automáticamente con Low Power"),
            toggle("look.backdropBlur", "Blur wallpaper behind Overview & Picker", "Opcional; sin costo mientras permanece apagado"),
            toggle("look.glow", "Neon border glow", "Halo sutil en bordes activos"),
            toggle("look.scanlines", "CRT TUI scanlines", "Líneas horizontales pintadas una vez sobre el fondo"),
            toggle("look.vignette", "Perimeter HUD vignette", "Marco perimetral sin shaders"),
            toggle("look.doubleBorder", "Double TUI inner border"),
            level("look.surfaceAlpha", "Panel opacity", 0.50, 1.00, 0.04, "percent"),
            level("look.borderAlpha", "Border contrast", 0.08, 0.80, 0.04, "percent"),
            level("look.corners", "Corner radius", 0, 16, 1, "px")
        ] },
        { title: "TYPOGRAPHY & MOTION", rows: [
            text("look.font", "UI monospace font", "Share Tech Mono"),
            text("look.displayFont", "Display clock font", "VT323"),
            level("look.fontScale", "Font scale", 0.85, 1.40, 0.05, "x"),
            level("look.motion", "Motion scale", 0.0, 2.0, 0.1, "x"),
            toggle("animations.panelTransitions", "TUI panel transitions", "Apertura y cierre seco estilo terminal en popups y overlays")
        ] }
    ] },
    { id: "bars", code: "A-02", tag: "BARS", title: "Chevron Bars & Dock", summary: "Conexiones de geometría, barras superior/inferior, Dock y segmentos colapsados", preview: true, sections: [
        { title: "SEGMENT INTERLOCK & GEOMETRY", rows: [
            choice("look.shape", "Segment shape", [["chevron", "Chevron"], ["round", "Round"], ["puzzle", "Puzzle"], ["step", "Step / Lego"], ["link", "Node Link"], ["square", "Square"]], "Vista previa en vivo arriba"),
            choice("look.labels", "Segment labels", [["glyph", "Glyph"], ["text", "Text"], ["none", "None"]]),
            level("look.notch", "Interlock / Tab depth", 6, 18, 1, "px"),
            level("look.overlap", "Chevron overlap", 0, 16, 1, "px"),
            level("look.borderWidth", "Border width", 1, 3, 1, "px")
        ] },
        { title: "GLOBAL BAR & DOCK", rows: [
            action("openEditWidgets", "Open Live Edit Mode (Bars & Widgets)", "LIVE EDIT"),
            toggle("bars.reserveSpace", "Reserve compositor strut space"),
            level("bars.height", "Bar height", 26, 48, 1, "px"),
            level("bars.margin", "Screen edge margin", 0, 20, 1, "px"),
            toggle("bars.dockPaletteTint", "Adapt dock icons to active palette", "Se desactiva automáticamente en modo Low Power"),
            list("bars.collapsedSegments", "Collapsed segments", allSegments)
        ] },
        { title: "TOP BAR", rows: [
            toggle("bars.top.enabled", "Enable top bar"),
            choice("bars.top.edge", "Screen edge", [["top", "Top"], ["bottom", "Bottom"]]),
            choice("bars.top.align", "Horizontal alignment", [["start", "Start"], ["center", "Center"], ["end", "End"]]),
            list("bars.top.segments", "Active top segments", allSegments)
        ] },
        { title: "BOTTOM BAR", rows: [
            toggle("bars.bottom.enabled", "Enable bottom bar"),
            choice("bars.bottom.edge", "Screen edge", [["bottom", "Bottom"], ["top", "Top"]]),
            choice("bars.bottom.align", "Horizontal alignment", [["start", "Start"], ["center", "Center"], ["end", "End"]]),
            list("bars.bottom.segments", "Active bottom segments", allSegments)
        ] }
    ] },
    { id: "quick", code: "A-03", tag: "QUICK", title: "Quick Panel & Utilities", summary: "Personaliza las secciones visibles del panel rápido e historial de notificaciones", sections: [
        { title: "VISIBLE MODULES", rows: [
            toggle("quickPanel.showConnections", "Show Wi-Fi & Bluetooth connections"),
            toggle("quickPanel.showEnergy", "Show Power Profiles (Saver / Balanced / Performance)"),
            toggle("quickPanel.showToggles", "Show Quick Toggles (GameMode, DND, Night Light, Widgets)"),
            toggle("quickPanel.showUtilities", "Show Utilities Panel (Screenshot, OSK, Clipboard, Cheatsheet)"),
            toggle("quickPanel.showAudio", "Show Audio volume & output mixer"),
            toggle("quickPanel.showBrightness", "Show Display Backlight sliders"),
            toggle("quickPanel.showNotifications", "Show Full Notifications History"),
            level("quickPanel.maxNotifsHistory", "Max notifications in history", 5, 100, 5, "")
        ] }
    ] },
    { id: "widgets", code: "A-04", tag: "WIDGT", title: "Desktop TUI Widgets", summary: "Widgets compartidos con ii/iRiS, variantes TUI, modo edición y dimensiones", sections: [
        { title: "SHELL WIDGETS & EDIT MODE", rows: [
            action("openEditWidgets", "Open Live Edit Mode (Widgets & Bars)", "EDIT MODE"),
            choice("widgets.variant", "Desktop widgets variant", [["tui", "JetBrains TUI"], ["instrument", "iNstrument"], ["readout", "Readout"], ["standard", "aRaWaTo Standard"]], "Tipografía JetBrainsMono Nerd Font y placas TUI"),
            choice("widgets.lyricsVariant", "Lyrics widget mode", [["floating", "Floating (No box)"], ["tui", "aRaWaTo TUI Terminal"]]),
            system("background.widgets.dynamicOpacity", "Dim widgets when windows are open", "level", 0, { from: 0, to: 85, step: 5, unit: "pct" }),
            system("background.widgets.adaptColorsToWallpaperPosition", "Adapt shared widget colors to wallpaper", "switch", true),
            action("applyWidgetVariant", "Sync variant to shared SHELL widgets", "SYNC")
        ] },
        { title: "VISIBILITY & LAYOUT", rows: [
            toggle("widgets.enabled", "Enable native aRaWaTo widgets"),
            toggle("widgets.grouped", "Group widgets in single HUD container"),
            toggle("widgets.showClock", "Show clock & date card"),
            toggle("widgets.showWeather", "Show weather telemetry card"),
            toggle("widgets.showMedia", "Show vinyl media card"),
            toggle("widgets.showVisualizer", "Show Cava audio visualizer"),
            toggle("widgets.vinylSpin", "Rotate vinyl disc during playback")
        ] },
        { title: "CARD DIMENSIONS", rows: [
            level("widgets.clockW", "Clock card width", 190, 420, 10, "px"),
            level("widgets.weatherW", "Weather card width", 190, 420, 10, "px"),
            level("widgets.mediaW", "Media card width", 260, 640, 12, "px"),
            level("widgets.width", "Grouped HUD width", 320, 760, 20, "px"),
            action("resetWidgets", "Reset widget positions & sizes", "RESET POS")
        ] }
    ] },
    { id: "background", code: "A-05", tag: "WALLP", title: "Wallpaper, Desktop & Palette", summary: "Selector compacto, fondo animado, menú contextual y colores en aplicaciones", sections: [
        { title: "SELECTOR & DESKTOP SURFACE", rows: [
            action("openWallpapers", "Open compact Wallpaper Picker", "OPEN PICKER"),
            choice("background.wallpaperMode", "Picker layout", [["reel", "Reel"], ["gallery", "Gallery"], ["grid", "Grid"]]),
            choice("background.wallpaperTarget", "Apply target", [["main", "Main"], ["backdrop", "Backdrop"], ["both", "Both"]]),
            toggle("background.livePreview", "Live desktop preview while browsing"),
            toggle("background.syncPalette", "Auto-sync palette on wallpaper apply", "Aplica wallpaperSoft automáticamente"),
            toggle("background.desktopMenu", "Enable right-click Desktop Context Menu"),
            toggle("background.dimWallpaper", "Dim desktop wallpaper"),
            level("background.dimOpacity", "Wallpaper dim opacity", 0.0, 0.90, 0.05, "percent"),
            toggle("background.backdropEnable", "Enable overview backdrop"),
            level("background.backdropDim", "Backdrop dim opacity", 0.10, 0.85, 0.05, "percent")
        ] },
        { title: "WALLPAPER ENGINE & ANIMATION", rows: [
            system("wallpapers.directory", "Wallpapers folder", "text", "", { placeholder: "~/Pictures/Wallpapers" }),
            system("background.fillMode", "Scaling mode", "choice", "fill", { options: [["fill", "Fill"], ["fit", "Fit"], ["stretch", "Stretch"], ["tile", "Tile"]] }),
            system("background.multiMonitor.enable", "Independent wallpaper per monitor", "switch", false),
            system("background.enableAnimation", "Play live GIF / Video wallpapers", "switch", true),
            system("background.videoPause", "Pause live wallpapers", "choice", "covered", { options: [["never", "Never"], ["fullscreen", "Fullscreen"], ["covered", "When covered"]] }),
            system("background.pauseAnimationOnBattery", "Pause animated wallpapers on battery", "switch", true),
            system("background.transition.enable", "Animate wallpaper transition", "switch", true),
            system("background.transition.type", "Transition effect", "choice", "crossfade", { options: [["crossfade", "Crossfade"], ["wipe", "Wipe"], ["grow", "Grow"], ["wave", "Wave"], ["outer", "Outer"], ["simple", "Simple"], ["none", "None"]], when: "background.transition.enable" }),
            system("background.transition.direction", "Transition direction", "choice", "right", { options: [["left", "Left"], ["right", "Right"], ["top", "Top"], ["bottom", "Bottom"]], when: "background.transition.enable" }),
            system("background.transition.duration", "Transition duration", "level", 800, { from: 200, to: 2500, step: 100, unit: "ms", when: "background.transition.enable" }),
            system("background.autoWallpaper.enable", "Auto-shuffle wallpapers", "switch", false),
            system("background.autoWallpaper.intervalMinutes", "Shuffle interval", "level", 30, { from: 5, to: 240, step: 5, unit: "min", when: "background.autoWallpaper.enable" })
        ] },
        { title: "APPS PALETTE SYNC", rows: [
            system("appearance.wallpaperTheming.enableAppsAndShell", "Sync GTK & KDE apps", "switch", true),
            system("appearance.wallpaperTheming.enableQtApps", "Sync Qt apps", "switch", true, { when: "appearance.wallpaperTheming.enableAppsAndShell" }),
            system("appearance.wallpaperTheming.enableTerminal", "Sync terminals", "switch", true),
            system("appearance.wallpaperTheming.enableFirefox", "Sync Firefox", "switch", true),
            system("appearance.wallpaperTheming.enableChrome", "Sync Chrome / Chromium", "switch", true),
            system("appearance.wallpaperTheming.enableVSCode", "Sync VS Code", "switch", true),
            system("appearance.wallpaperTheming.enableCava", "Sync Cava visualizer", "switch", true)
        ] }
    ] },
    { id: "overview", code: "A-06", tag: "OVERV", title: "Compact Overview & Search", summary: "Lanzador compacto 1/3, prefijos de búsqueda y motor web", sections: [
        { title: "OVERVIEW BEHAVIOR", rows: [
            choice("core.mode", "Core activation mode", [["onDemand", "On Demand"], ["pinned", "Pinned"], ["off", "Disabled"]]),
            toggle("core.adjacent", "Dock adjacent to active bar")
        ] },
        { title: "SEARCH PREFIXES & ENGINE", rows: [
            system("search.prefix.clipboard", "Clipboard prefix", "text", ";", { placeholder: ";" }),
            system("search.prefix.emojis", "Emoji picker prefix", "text", ":", { placeholder: ":" }),
            system("search.prefix.webSearch", "Web search prefix", "text", "?", { placeholder: "?" }),
            system("search.prefix.shellCommand", "Terminal command prefix", "text", "$", { placeholder: "$" }),
            system("search.engineBaseUrl", "Web search base URL", "text", "https://www.google.com/search?q=", { placeholder: "https://duckduckgo.com/?q=" })
        ] }
    ] },
    { id: "compositor", code: "A-07", tag: "COMP", title: "Compositor (Niri / Umbriel / Hyprland)", summary: "Layout, gaps, bordes, animaciones y dispositivos del compositor activo", compositorView: true, sections: [] },
    { id: "corners", code: "A-08", tag: "CORNR", title: "Screen Corners & Windows", summary: "Esquinas activas configurables, redondeo de pantalla y confirmación de cierre", sections: [
        { title: "ARAWATO HOT CORNERS", rows: [
            choice("corners.topLeft", "Top-left corner action", cornerActions),
            choice("corners.topRight", "Top-right corner action", cornerActions),
            choice("corners.bottomLeft", "Bottom-left corner action", cornerActions),
            choice("corners.bottomRight", "Bottom-right corner action", cornerActions)
        ] },
        { title: "SHELL CORNERS & CLOSING", rows: [
            system("cornerOpen.enable", "Enable base corner trigger", "switch", false),
            system("cornerOpen.bottom", "Trigger at bottom edge", "switch", false, { when: "cornerOpen.enable" }),
            system("appearance.fakeScreenRounding", "Fake screen rounding", "choice", 0, { options: [[0, "Off"], [1, "Always"], [2, "Except Fullscreen"]] }),
            system("closeConfirm.enabled", "Confirm before closing windows", "switch", false, { note: "Muestra diálogo TUI antes de cerrar con el atajo de ventana" })
        ] }
    ] },
    { id: "lock", code: "A-09", tag: "LOCK", title: "Lockscreen, OSD & Idle", summary: "Pantalla de bloqueo TUI, letras sincronizadas opcionales, OSD y tiempos de reposo", sections: [
        { title: "TUI LOCKSCREEN", rows: [
            toggle("lock.enabled", "Enable aRaWaTo TUI lockscreen", "Usa el lockscreen por defecto de iNiR al desactivar"),
            toggle("lock.vinylSpin", "Spin vinyl album disc during playback"),
            toggle("lock.showVisualizer", "Show Cava visualizer on lockscreen"),
            toggle("lock.showLyrics", "Show synced lyrics on lockscreen", "Apagado por defecto para ahorrar recursos; usa LyricsService solo al reproducir"),
            system("lock.launchOnStartup", "Lock when session starts", "switch", false),
            system("lock.security.unlockKeyring", "Unlock keyring on login", "switch", true),
            system("lock.enableAnimation", "Play live wallpapers on lockscreen", "switch", false)
        ] },
        { title: "OSD & IDLE TIMERS", rows: [
            toggle("osd.powerProfile", "Show Power Mode OSD", "Opcional; muestra banner TUI al cambiar perfil de energía"),
            system("idle.screenOffTimeout", "Turn screen off after", "choice", 300, { options: idleTimes }),
            system("idle.lockTimeout", "Lock screen after", "choice", 600, { options: idleTimes }),
            system("idle.suspendTimeout", "Suspend after", "choice", 0, { options: idleTimes }),
            system("idle.lockBeforeSleep", "Lock before sleeping", "switch", true)
        ] }
    ] },
    { id: "notifs", code: "A-10", tag: "NOTIF", title: "Notifications & Sound", summary: "No molestar, horas de silencio, sonidos del sistema y protección auditiva", sections: [
        { title: "NOTIFICATIONS", rows: [
            system("notifications.silent", "Do Not Disturb (DND)", "switch", false),
            system("notifications.quietHours.enable", "Scheduled quiet hours", "switch", false),
            system("notifications.quietHours.start", "Quiet hours from", "text", "22:00", { placeholder: "22:00", when: "notifications.quietHours.enable" }),
            system("notifications.quietHours.end", "Quiet hours until", "text", "08:00", { placeholder: "08:00", when: "notifications.quietHours.enable" }),
            system("notifications.ignoreAppTimeout", "Ignore app banner timeout", "switch", false),
            system("notifications.maxPopupLifetime", "Max banner lifetime", "level", 10000, { from: 3000, to: 30000, step: 1000, unit: "ms" })
        ] },
        { title: "SOUNDS & AUDIO PROTECTION", rows: [
            system("sounds.session", "Session & lock sounds", "switch", true),
            system("sounds.notification", "Notification alert sound", "switch", false),
            system("audio.protection.enable", "Ear protection (volume cap)", "switch", false),
            system("audio.protection.maxAllowed", "Max allowed volume", "level", 90, { from: 50, to: 100, step: 5, unit: "pct", when: "audio.protection.enable" })
        ] }
    ] },
    { id: "system", code: "A-11", tag: "SYSTM", title: "System, Power & Display", summary: "Idioma, familia activa, clima, Night Light, rendimiento Intel N100, GameMode y actualizaciones", sections: [
        { title: "SHELL, LANGUAGE & CLOCK", rows: [
            system("panelFamily", "Active panel family", "choice", "arawato", { source: "families", note: "Cambia la familia activa del escritorio" }),
            system("familyTransitionAnimation", "Animate family switch", "switch", true),
            toggle("settings.overlay", "Open Settings as desktop overlay"),
            system("language.ui", "Interface language", "choice", "auto", { options: [["auto", "System Auto"], ["en_US", "English (en_US)"], ["es_ES", "Español (es_ES)"]] }),
            system("apps.terminal", "Default terminal", "text", "kitty", { placeholder: "kitty / foot / wezterm" }),
            choice("anime.cli", "Anime terminal CLI", [["anicli-esp", "anicli-esp (ES)"], ["ani-cli", "ani-cli (EN)"]], "Motor usado desde el panel chevrón de Anime"),
            system("time.format", "Clock format", "choice", "hh:mm", { options: [["hh:mm", "24h"], ["h:mm ap", "12h"], ["h:mm AP", "12h AM/PM"]] }),
            system("time.secondPrecision", "Show exact seconds", "switch", false)
        ] },
        { title: "WEATHER & NIGHT LIGHT", rows: [
            system("weather.enable", "Enable weather telemetry", "switch", true),
            system("weather.city", "Weather location", "text", "", { placeholder: "Tulua", when: "weather.enable" }),
            system("weather.enableGPS", "Use GPS location", "switch", false, { when: "weather.enable" }),
            system("weather.useUSCS", "Use Fahrenheit (°F)", "switch", false, { when: "weather.enable" }),
            system("light.night.automatic", "Night Light on schedule", "switch", false),
            system("light.night.enabled", "Night Light now", "switch", false, { when: "!light.night.automatic" }),
            system("light.night.colorTemperature", "Night Light warmth", "level", 4500, { from: 2500, to: 6500, step: 100, unit: "K" }),
            system("light.antiFlashbang.enable", "Anti-flashbang protection", "switch", false)
        ] },
        { title: "PERFORMANCE, BATTERY & GAMEMODE", rows: [
            system("performance.lowPower", "Global shell Low Power mode", "switch", false, { note: "Apaga efectos, blur y reduce animaciones (ideal Intel N100)" }),
            toggle("performance.followShell", "Follow shell Low Power & reduced motion"),
            level("performance.metricsIntervalMs", "Telemetry polling interval", 500, 5000, 100, "ms"),
            system("battery.chargeLimit.enable", "Battery charge limit", "switch", false),
            system("battery.chargeLimit.threshold", "Stop charging at", "level", 80, { from: 50, to: 100, step: 5, unit: "pct", when: "battery.chargeLimit.enable" }),
            system("gameMode.autoDetect", "Auto GameMode on fullscreen", "switch", true),
            system("gameMode.disableEffects", "Disable effects in GameMode", "switch", true),
            system("gameMode.suppressNotifications", "Hold notifications in GameMode", "switch", true)
        ] },
        { title: "UPDATES", rows: [
            system("shellUpdates.enabled", "Watch for new iNiR versions", "switch", true),
            system("shellUpdates.openTerminalOnUpdate", "Update inside terminal", "switch", true, { when: "shellUpdates.enabled" })
        ] }
    ] },
    { id: "hub", code: "A-12", tag: "HUB", title: "iNiR Community Hub", summary: "Explora, instala, actualiza y añade fuentes externas de iNiR Hub dentro de aRaWaTo", hubView: true, sections: [] },
    { id: "about", code: "A-13", tag: "ABOUT", title: "aRaWaTo // Hub & System", summary: "Accesos a Hub, atajos, recarga, notas y restauración de fábrica", sections: [
        { title: "SHELL TOOLS & RECOVERY", rows: [
            action("openHub", "Open iNiR Community Hub", "OPEN HUB"),
            action("openCheatsheet", "Open Keybinds Cheatsheet", "CHEATSHEET"),
            action("reloadShell", "Restart iNiR shell", "RESTART"),
            action("clearNotes", "Clear all saved scratchpad notes", "CLEAR NOTES"),
            action("restoreAll", "Restore all aRaWaTo defaults", "RESTORE DEFAULTS")
        ] }
    ] }
]

function allRows() {
    var out = []
    for (var i = 0; i < pages.length; i++) {
        var p = pages[i]
        for (var j = 0; j < p.sections.length; j++) {
            var s = p.sections[j]
            for (var k = 0; k < s.rows.length; k++) {
                out.push(Object.assign({ pageId: p.id, pageCode: p.code, pageTitle: p.title, sectionTitle: s.title }, s.rows[k]))
            }
        }
    }
    return out
}
