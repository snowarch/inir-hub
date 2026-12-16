.pragma library

var pages = [
    {
        id: "look",
        icon: "palette",
        label: "Look & Style",
        subtitle: "Palettes, custom accent, color scheme, surface effects, density, ornaments and power",
        file: "SilkSettingsLookPage.qml",
        keys: ["themePreset", "customAccent", "colorScheme", "surfaceEffect", "effectIntensity", "panelAlpha", "surfaceDensity", "ornamentIntensity", "halo", "eco"]
    },
    {
        id: "bars",
        icon: "view_agenda",
        label: "Bars & Capsules",
        subtitle: "Bar silhouettes, configurable segments, SilkDock, workspace rail and overlap",
        file: "SilkSettingsBarsPage.qml",
        keys: ["barStyle", "barOverlapMode", "barTopEnabled", "topBarAlign", "topSegments", "barBottomEnabled", "bottomBarEdge", "bottomBarAlign", "bottomSegments", "dockEnabled", "dockPosition", "dockOverlapMode", "dockBehavior", "dockCloseOnActivate", "dockIconSize", "dockTintIcons", "railEnabled", "tabEnabled"]
    },
    {
        id: "quick",
        icon: "tune",
        label: "Quick Panel",
        subtitle: "Visible modules and sections inside the Utilities quick panel",
        file: "SilkSettingsQuickPage.qml",
        keys: ["quickShowPrivacy", "quickShowConnections", "quickShowToggles", "quickShowTools", "quickShowAudio", "quickShowBrightness", "quickShowWidgetShortcuts"]
    },
    {
        id: "widgets",
        icon: "widgets",
        label: "Desktop Widgets",
        subtitle: "Shared desktop widgets, per-family toggles, design and layout reset",
        file: "SilkSettingsWidgetsPage.qml",
        keys: ["widgets"]
    },
    {
        id: "wallpapers",
        icon: "wallpaper",
        label: "Wallpapers & Backdrop",
        subtitle: "Wallpaper picker, Niri overview backdrop, scrim veil and palette sync",
        file: "SilkSettingsWallpapersPage.qml",
        keys: ["backdropEnabled", "backdropScrimOpacity", "syncAdaptiveOnWallpaper"]
    },
    {
        id: "drawer",
        icon: "apps",
        label: "Overview & Drawer",
        subtitle: "App drawer behavior, prefix chips, search prefixes and web engine",
        file: "SilkSettingsDrawerPage.qml",
        keys: ["drawerCloseOnLaunch", "drawerShowModeChips", "drawerShowFooterHints", "drawerShowDefaultApps"]
    },
    {
        id: "frame",
        icon: "crop_free",
        label: "Frame & Corners",
        subtitle: "Silk perimeter frame mode, corner filigree, crest and frame margins",
        file: "SilkSettingsFramePage.qml",
        keys: ["frameMode", "frameShowCorners", "frameShowCrest", "frameShowBorder", "frameMarginScale", "desktopMenuEnabled"]
    },
    {
        id: "compositor",
        icon: "space_dashboard",
        label: "Compositor",
        subtitle: "Live Niri, Umbriel and Hyprland layout, borders, input and keybinds",
        file: "SilkSettingsCompositorPage.qml",
        keys: []
    },
    {
        id: "lock",
        icon: "lock",
        label: "Lock & Session",
        subtitle: "Custom Silksong lock surface, lockscreen controls, lyrics, idle and session confirm",
        file: "SilkSettingsLockPage.qml",
        keys: ["customLock", "lockShowClock", "lockShowMedia", "lockShowLyrics", "lockShowPowerActions", "sessionConfirm"]
    },
    {
        id: "notifications",
        icon: "notifications",
        label: "Notifications & OSD",
        subtitle: "Toast popups, safe position, Silk-Spool OSD duration and Do Not Disturb",
        file: "SilkSettingsNotifPage.qml",
        keys: ["toastsEnabled", "toastDurationMs", "toastPosition", "osdEnabled", "osdDurationMs"]
    },
    {
        id: "system",
        icon: "settings_applications",
        label: "System & Hub",
        subtitle: "Panel family switcher, language, updates, diagnostics and full reset",
        file: "SilkSettingsSystemPage.qml",
        keys: []
    }
]

var searchItems = [
    { pageId: "look", label: "Menu style", keywords: "theme preset silksong citadel abyss moss adaptive palette color" },
    { pageId: "look", label: "Custom accent", keywords: "hex accent color override amber" },
    { pageId: "look", label: "Color scheme", keywords: "dark light auto parchment theme mode" },
    { pageId: "look", label: "Surface effect", keywords: "solid silkglow crystal blurred liquid glass blur shader opt-in" },
    { pageId: "look", label: "Effect intensity", keywords: "glow translucency blur liquid intensity slider" },
    { pageId: "look", label: "Panel opacity", keywords: "alpha transparency surface glass" },
    { pageId: "look", label: "Surface density", keywords: "compact balanced spacious spacing padding" },
    { pageId: "look", label: "Ornament intensity", keywords: "filigree crest corner opacity decoration" },
    { pageId: "look", label: "Silk halo", keywords: "outline border 2px glow" },
    { pageId: "look", label: "Silk Eco", keywords: "low power eco motion battery n100" },
    { pageId: "look", label: "Reduce animations", keywords: "motion animations performance" },
    { pageId: "look", label: "Shell Low Power mode", keywords: "low power performance global" },

    { pageId: "bars", label: "Live bar silhouette preview", keywords: "bar style capsules ribbon filigree hairline silhouette preview" },
    { pageId: "bars", label: "Window overlap", keywords: "free dodge reserve strut exclusivezone insets" },
    { pageId: "bars", label: "Top capsule bar", keywords: "top bar panels capsules alignment start center end" },
    { pageId: "bars", label: "Active top segments", keywords: "segments reorder apps workspaces utilities notifications weather clock tray updates" },
    { pageId: "bars", label: "Bottom capsule bar", keywords: "bottom bar edge top alignment music resources" },
    { pageId: "bars", label: "Active bottom segments", keywords: "segments reorder music resources battery ram cpu network dock" },
    { pageId: "bars", label: "Enable Dock", keywords: "silkdock dock pinned apps running windows position bottom left right icon size tint" },
    { pageId: "bars", label: "Workspace rail", keywords: "rail right workspaces windows" },
    { pageId: "bars", label: "Drawer tab", keywords: "tab left apps trigger" },

    { pageId: "quick", label: "Privacy indicator", keywords: "mic camera screen share privacy banner" },
    { pageId: "quick", label: "Connections & energy", keywords: "wifi bluetooth power profiles saver performance" },
    { pageId: "quick", label: "Quick toggles", keywords: "gamemode silent dnd night light awake eco hud" },
    { pageId: "quick", label: "Utilities & tools", keywords: "screenshot osk keyboard clipboard cheatsheet lock" },
    { pageId: "quick", label: "Audio & microphone", keywords: "volume mute output input sink source mixer" },
    { pageId: "quick", label: "Display brightness", keywords: "backlight brightness slider monitor" },
    { pageId: "quick", label: "Quick widget shortcuts", keywords: "clock weather media reset quick panel" },

    { pageId: "widgets", label: "Desktop widgets", keywords: "master toggle shared desktop plated widgets" },
    { pageId: "widgets", label: "Edit widgets", keywords: "editor drag arrange desktop layout" },
    { pageId: "widgets", label: "Widget design", keywords: "individual instrument readout plate style" },
    { pageId: "widgets", label: "Per-widget toggles", keywords: "clock weather media battery vitals todo notes custom" },
    { pageId: "widgets", label: "Reset widget positions", keywords: "clear output reset layout coordinates" },

    { pageId: "wallpapers", label: "Wallpapers picker", keywords: "browse library favorites main backdrop" },
    { pageId: "wallpapers", label: "Overview backdrop", keywords: "niri backdrop overview umbriel hyprland" },
    { pageId: "wallpapers", label: "Backdrop scrim opacity", keywords: "veil dim dark opacity backdrop" },
    { pageId: "wallpapers", label: "Sync adaptive palette on wallpaper", keywords: "adaptive theme auto wallpaper color" },
    { pageId: "wallpapers", label: "Scaling mode", keywords: "fill fit stretch tile wallpaper" },
    { pageId: "wallpapers", label: "Multi-monitor wallpapers", keywords: "independent monitor output" },
    { pageId: "wallpapers", label: "Animated wallpapers", keywords: "gif video battery pause transition" },
    { pageId: "wallpapers", label: "Sync apps with wallpaper", keywords: "gtk qt terminal palette theming" },

    { pageId: "drawer", label: "Close drawer on launch", keywords: "auto close app launcher" },
    { pageId: "drawer", label: "Mode prefix chips", keywords: "clipboard emoji cmd web chips" },
    { pageId: "drawer", label: "Keyboard hints footer", keywords: "footer hints navigate esc" },
    { pageId: "drawer", label: "Show default apps list", keywords: "empty search apps list" },
    { pageId: "drawer", label: "Search prefixes", keywords: "clipboard emoji shell command web prefix url" },

    { pageId: "frame", label: "Frame mode", keywords: "interactive ambient static hidden off frame" },
    { pageId: "frame", label: "Corner filigree", keywords: "silkcorner corners ornaments" },
    { pageId: "frame", label: "Top silk crest", keywords: "silkcrest crest emblem" },
    { pageId: "frame", label: "Perimeter silk border", keywords: "thread border workspace accent" },
    { pageId: "frame", label: "Frame margin scale", keywords: "margins spacing inset border" },
    { pageId: "frame", label: "Desktop context menu", keywords: "right click menu desktop" },

    { pageId: "lock", label: "SiLKNiR lock screen", keywords: "customlock lockscreen fallback locksurface" },
    { pageId: "lock", label: "Lockscreen clock", keywords: "time date lock display" },
    { pageId: "lock", label: "Lockscreen media controls", keywords: "mpris music pill lock" },
    { pageId: "lock", label: "Lockscreen power actions", keywords: "suspend reboot poweroff lock" },
    { pageId: "lock", label: "Two-step session confirmation", keywords: "confirm destructive session power menu" },
    { pageId: "lock", label: "Idle & sleep lock", keywords: "lock before sleep timeout suspend screen off password" },

    { pageId: "notifications", label: "Notification toasts", keywords: "popup toasts banner alerts" },
    { pageId: "notifications", label: "Toast position", keywords: "bottomRight topRight bottomLeft topLeft rail safe" },
    { pageId: "notifications", label: "Toast duration", keywords: "timeout lifetime ms silk thread" },
    { pageId: "notifications", label: "Do Not Disturb", keywords: "silent dnd quiet hours mute notifications" },
    { pageId: "notifications", label: "Silk-Spool OSD", keywords: "osd volume brightness mic duration" },

    { pageId: "system", label: "Active panel family", keywords: "switch family silknir arawato ii iris waffle" },
    { pageId: "system", label: "Interface language", keywords: "locale english spanish auto translation" },
    { pageId: "system", label: "Clock format", keywords: "24h 12h time format" },
    { pageId: "system", label: "Weather & GameMode", keywords: "weather telemetry gamemode fullscreen" },
    { pageId: "system", label: "Plugin & Shell updates", keywords: "hub version shellupdates check updates" },
    { pageId: "look", label: "Color profile & harmony", keywords: "material palette type tonal expressive fidelity harmony swap accents auto dark light" },
    { pageId: "bars", label: "Live Edit Mode", keywords: "live edit bars segments reorder notes focus ai anime shelf vpn" },
    { pageId: "widgets", label: "Dynamic widget opacity", keywords: "dim widgets windows covered dynamicopacity opacity" },
    { pageId: "wallpapers", label: "Wallpaper transition effect", keywords: "crossfade wipe grow wave outer duration video pause" },
    { pageId: "compositor", label: "Compositor & Keybinds", keywords: "niri umbriel hyprland gaps borders layout keyboard mouse trackpad keybinds cheatsheet" },
    { pageId: "lock", label: "Lockscreen synced lyrics", keywords: "lyrics lrc music lockscreen mpris" },
    { pageId: "system", label: "Diagnostics & Reset all", keywords: "compositor monitors config path reset defaults factory" }
]

function findPage(pageId) {
    for (var i = 0; i < pages.length; i++) {
        if (pages[i].id === pageId)
            return pages[i]
    }
    return pages[0]
}

function search(query) {
    var q = String(query || "").trim().toLowerCase()
    if (q.length === 0) return []
    var words = q.split(/\s+/).filter(function (w) { return w.length > 0 })
    var out = []
    for (var i = 0; i < searchItems.length; i++) {
        var it = searchItems[i]
        var page = findPage(it.pageId)
        var hay = (it.label + " " + it.keywords + " " + page.label + " " + page.subtitle).toLowerCase()
        var ok = true
        for (var j = 0; j < words.length; j++) {
            if (hay.indexOf(words[j]) < 0) {
                ok = false
                break
            }
        }
        if (ok) {
            out.push({
                pageId: it.pageId,
                pageLabel: page.label,
                pageIcon: page.icon,
                label: it.label
            })
        }
    }
    return out
}
