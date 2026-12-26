.pragma library
.import "Rows.js" as Rows

// The pages of the computer itself: the same settings whichever family is worn.
var toggle = Rows.toggle
var choice = Rows.choice
var level = Rows.level
var drawn = Rows.drawn
var when = Rows.when
var system = Rows.system
var action = Rows.action
var compositorGroup = Rows.compositorGroup

var idleTimes = [[0, "Never"], [60, "1 min"], [120, "2 min"], [300, "5 min"], [600, "10 min"], [900, "15 min"],
                 [1800, "30 min"], [3600, "1 hour"]]

var pages = [
    {
        id: "screens", heading: "This computer", summary: "Resolution, refresh, rotation, colour and Night Light", title: "Screens",
        sections: [
            { title: "Screen", screenPicker: true, group: "Screen", rows: [] },
            compositorGroup("Colour", "Colour"),
            compositorGroup("Graphics", "Graphics"),
            { title: "Night Light", rows: [
                system("light.night.automatic", "On a schedule", "switch", false),
                system("light.night.from", "From", "text", "19:00", { when: "light.night.automatic", placeholder: "19:00" }),
                system("light.night.to", "Until", "text", "06:30", { when: "light.night.automatic", placeholder: "06:30" }),
                system("light.night.enabled", "Night Light now", "switch", false, { when: "!light.night.automatic" }),
                system("light.night.colorTemperature", "Warmth", "level", 6000, { from: 2500, to: 6500, step: 100, unit: "K" }),
                system("light.antiFlashbang.enable", "Soften bright flashes", "switch", false,
                       { note: "A white page opening in the dark comes in dimmed" })
            ] },
            { title: "Several screens", rows: [
                system("display.primaryMonitor", "Main screen for the shell", "choice", "", { source: "screens", when: "#screens" })
            ] }
        ]
    },
    {
        id: "windows", summary: "Layout, borders, corners, tabs and motion", title: "Windows",
        sections: [
            compositorGroup("Arrangement", "Arrangement"),
            compositorGroup("Layout", "Layout"),
            compositorGroup("Borders", "Borders"),
            compositorGroup("Shape", "Shape"),
            compositorGroup("Tabs", "Tabs"),
            compositorGroup("Title bars", "Title bars"),
            compositorGroup("Glass behind apps", "Glass behind apps"),
            compositorGroup("Movement", "Movement"),
            compositorGroup("Hot corners", "Hot corners"),
            { title: "Closing", rows: [
                system("closeConfirm.enabled", "Confirm before closing windows", "switch", false)
            ] }
        ]
    },
    {
        id: "input", summary: "Keyboard layout, mouse, trackpad and pointer", title: "Keyboard and mouse",
        sections: [
            compositorGroup("Keyboard", "Keyboard"),
            compositorGroup("Mouse", "Mouse"),
            compositorGroup("Trackpad", "Trackpad"),
            compositorGroup("Pointer", "Pointer"),
            compositorGroup("Tablet", "Tablet"),
            compositorGroup("Touch screen", "Touch screen")
        ]
    },
    {
        id: "sound", summary: "Do Not Disturb, alerts and ear protection", title: "Sound and alerts",
        sections: [
            { title: "Notifications", rows: [
                system("notifications.silent", "Do Not Disturb", "switch", false),
                system("notifications.quietHours.enable", "Quiet hours", "switch", false, { note: "Do Not Disturb by itself, every day" }),
                system("notifications.quietHours.start", "From", "text", "22:00", { when: "notifications.quietHours.enable", placeholder: "22:00" }),
                system("notifications.quietHours.end", "Until", "text", "08:00", { when: "notifications.quietHours.enable", placeholder: "08:00" }),
                system("notifications.ignoreAppTimeout", "Ignore how long apps ask", "switch", false),
                system("notifications.timeoutCritical", "Urgent banners stay", "level", 0,
                       { from: 0, to: 60000, step: 5000, unit: "s", fit: 0, fitLabel: "Until dismissed" }),
                system("notifications.maxPopupLifetime", "Longest a banner stays", "level", 30000,
                       { from: 0, to: 120000, step: 5000, unit: "s", fit: 0, fitLabel: "No limit" })
            ] },
            { title: "Sound pack", rows: [
                system("sounds.pack", "Sound pack", "choice", "orbit", { source: "soundPacks" }),
                action("previewSoundPack", "Preview", "", "Preview"),
                system("sounds.session", "Startup and lock", "switch", false),
                system("sounds.ui", "Interface sounds", "switch", false),
                system("sounds.uiVolume", "Interface volume", "level", 0.6, { from: 0, to: 1, step: 0.05, unit: "percent", when: "sounds.ui" })
            ] },
            { title: "Sounds", rows: [
                system("sounds.notifications", "Play a sound for notifications", "switch", false),
                system("sounds.volume", "Alert volume", "level", 0.5, { from: 0, to: 1, step: 0.05, unit: "percent" }),
                system("sounds.timer", "Timers", "switch", false),
                system("sounds.pomodoro", "Focus sessions", "switch", false),
                system("sounds.battery", "Battery warnings", "switch", false)
            ] },
            { title: "Event sounds", soundEvents: true, rows: [] },
            { title: "Ear protection", rows: [
                system("audio.protection.enable", "Ear protection", "switch", true, { note: "Holds back sudden jumps in volume" }),
                system("audio.protection.maxAllowedIncrease", "Largest jump", "level", 10, { from: 2, to: 50, step: 2, unit: "share", when: "audio.protection.enable" }),
                system("audio.protection.maxAllowed", "Volume limit", "level", 100, { from: 50, to: 154, step: 2, unit: "share", when: "audio.protection.enable" })
            ] }
        ]
    },
    {
        id: "power", summary: "Battery, sleep, lock and game mode", title: "Power and lock",
        sections: [
            { title: "Login screen", rows: [
                action("editLogin", "Edit login screen (experimental)", "Early experimental feature. Changes may affect sign-in. Keep your working SDDM theme and a recovery method; not recommended for everyday use.", "Edit"),
                system("lock.loginScreen", "Login screen", "choice", "auto", {
                    options: [["auto", "Automatic"], ["classic", "Classic"], ["iris", "iRiS"], ["waffle", "Waffle"], ["nihil", "NiHiL"], ["ansi", "ANSi"]],
                    keywords: ["SDDM", "greeter", "login", "boot"],
                    note: "Where you sign in after starting the computer. Automatic wears the look of the family you use."
                }),
                system("lock.loginStyle", "Login style", "choice", "lens", {
                    options: [["cover", "Cover"], ["frame", "Frame"], ["lens", "Lens"]],
                    when: "lock.loginScreen=iris", keywords: ["SDDM", "greeter"]
                })
            ] },
            { title: "Lock screen", rows: [
                system("lock.launchOnStartup", "Lock when the session starts", "switch", false),
                system("lock.security.requirePasswordToPower", "Require password to power off/restart", "switch", false),
                system("lock.security.unlockKeyring", "Unlock the keyring", "switch", true, { note: "Your password also opens the keyring" }),
                system("lock.useHyprlock", "Lock with Hyprlock", "switch", false),
                when(drawn("picture", choice("lock.picture", "Written in", [["letters", "Letters"], ["halves", "Half blocks"], ["braille", "Braille"], ["shades", "Shades"], ["picture", "Picture"], ["look", "As everywhere"]])), "!lock.useHyprlock"),
                when(drawn("scene", choice("lock.scene", "Background", [["none", "Wallpaper"], ["rain", "Rain"], ["fire", "Fire"], ["stars", "Stars"], ["plasma", "Plasma"], ["ring", "Ring"], ["globe", "World"], ["lava", "Lava"], ["sea", "Ocean"]])), "!lock.useHyprlock"),
                when(level("lock.dim", "Dim the wallpaper", 0, 1, 0.05, "percent"), "!lock.useHyprlock"),
                when(toggle("lock.facts", "Battery, network and keyboard layout"), "!lock.useHyprlock"),
                system("lock.enableAnimation", "Play live wallpapers on the lock screen", "switch", false, { when: "!lock.useHyprlock" })
            ] },
            { title: "Battery", rows: [
                system("battery.low", "Low battery", "level", 20, { from: 5, to: 50, step: 5, unit: "share" }),
                system("battery.critical", "Critical battery", "level", 5, { from: 1, to: 20, step: 1, unit: "share" }),
                system("battery.full", "Charged notice", "choice", 101, { options: [[101, "Never"], [80, "80%"], [90, "90%"], [100, "Full"]] }),
                system("battery.automaticSuspend", "Suspend when almost empty", "switch", false),
                system("battery.suspend", "At", "level", 3, { from: 1, to: 10, step: 1, unit: "share", when: "battery.automaticSuspend" }),
                system("battery.chargeLimit.enable", "Limit charging", "switch", false, { note: "Keeps the battery healthy on a laptop that stays plugged in" }),
                system("battery.chargeLimit.threshold", "Stop at", "level", 80, { from: 50, to: 100, step: 5, unit: "share", when: "battery.chargeLimit.enable" }),
                system("performance.lowPower", "Low power", "switch", false, { note: "Fewer effects and slower updates" })
            ] },
            { title: "When idle", rows: [
                system("idle.restTimeout", "Rest screen after", "choice", 120, { options: idleTimes }),
                system("idle.restMedia", "Show media on the rest screen", "switch", true),
                drawn("scene", choice("lock.rest", "Background", [["none", "Wallpaper"], ["rain", "Rain"], ["fire", "Fire"], ["stars", "Stars"], ["plasma", "Plasma"], ["ring", "Ring"], ["globe", "World"], ["lava", "Lava"], ["sea", "Ocean"]])),
                action("previewRest", "See the rest screen", "", "Preview"),
                system("idle.screenOffTimeout", "Turn the screen off after", "choice", 300, { options: idleTimes }),
                system("idle.lockTimeout", "Lock after", "choice", 600, { options: idleTimes }),
                system("idle.suspendTimeout", "Suspend after", "choice", 0, { options: idleTimes }),
                system("idle.lockBeforeSleep", "Lock before sleeping", "switch", true),
                system("idle.onBattery.enable", "Shorter times on battery", "switch", false),
                system("idle.onBattery.screenOffTimeout", "On battery, screen off after", "choice", 120, { options: idleTimes, when: "idle.onBattery.enable" }),
                system("idle.onBattery.lockTimeout", "On battery, lock after", "choice", 300, { options: idleTimes, when: "idle.onBattery.enable" }),
                system("idle.onBattery.suspendTimeout", "On battery, suspend after", "choice", 600, { options: idleTimes, when: "idle.onBattery.enable" })
            ] },
            { title: "Game mode", rows: [
                system("gameMode.autoDetect", "Turn on for fullscreen apps", "switch", true),
                system("gameMode.disableAnimations", "Stop shell animations", "switch", false),
                system("gameMode.disableEffects", "Stop glass and blur", "switch", false),
                system("gameMode.disableNiriAnimations", "Stop window animations", "switch", false),
                system("gameMode.suppressNotifications", "Hold notifications", "switch", true),
                system("gameMode.disableVisualizers", "Stop audio visualizers", "switch", true),
                system("gameMode.disableReloadToasts", "Hide reload notices", "switch", true)
            ] }
        ]
    },
    {
        id: "wallpaper", summary: "The picture, how it changes and which apps take its colours", title: "Wallpaper and themes",
        sections: [
            { title: "Wallpaper", rows: [
                action("wallpapers", "Choose a wallpaper", "", "Open"),
                action("nextWallpaper", "Next wallpaper", "From the same folder", "Next"),
                system("wallpapers.directory", "Wallpapers folder", "text", "", { placeholder: "~/Pictures/Wallpapers" }),
                system("background.fillMode", "Scaling", "choice", "fill", { options: [["fill", "Fill"], ["fit", "Fit"], ["stretch", "Stretch"], ["tile", "Tile"]] }),
                system("background.parallax.enable", "Parallax", "switch", false, { when: "background.fillMode=fill", note: "It drifts a little as you change workspace" }),
                system("background.multiMonitor.enable", "A wallpaper per screen", "switch", false, { when: "#screens" })
            ] },
            { title: "From the web", rows: [
                system("wallhaven.enable", "Wallpapers from the web", "switch", true, { keywords: ["online", "download", "live", "wallhaven"] }),
                system("wallhaven.sources", "Sources", "pieces", ["wallhaven", "live"], { when: "wallhaven.enable",
                    note: "The catalogs beside your wallpapers. Live ones are videos.",
                    options: [["wallhaven", "Wallhaven"], ["commons", "Wikimedia Commons"], ["konachan", "Konachan"], ["yandere", "yande.re"],
                              ["live", "MotionBGs"], ["moewalls", "MoeWalls"], ["lw4f", "LiveWallpapers4Free"], ["safebooru", "Safebooru"], ["danbooru", "Danbooru"], ["desktophut", "DesktopHut"], ["sakuga", "Sakugabooru"], ["commonsvideo", "Commons Video"]],
                    keywords: ["online", "provider", "catalog", "motionbgs", "moewalls", "livewallpapers4free", "commons", "konachan", "yandere", "live"] })
            ] },
            { title: "Shuffle", rows: [
                system("background.autoWallpaper.enable", "Shuffle wallpapers", "switch", false),
                system("background.autoWallpaper.intervalMinutes", "Every", "level", 30, { from: 1, to: 240, step: 1, unit: "min", when: "background.autoWallpaper.enable" }),
                system("background.autoWallpaper.folder", "From the folder", "text", "", { placeholder: "~/Pictures/Wallpapers", when: "background.autoWallpaper.enable" }),
                system("background.autoWallpaper.generateColors", "Colours follow", "switch", true, { when: "background.autoWallpaper.enable" })
            ] },
            { title: "Change", rows: [
                system("background.transition.enable", "Animate the change", "switch", true),
                system("background.transition.type", "Style", "choice", "crossfade", { when: "background.transition.enable", options: [
                    ["none", "None"], ["crossfade", "Fade"], ["simple", "Simple"], ["left", "From left"], ["right", "From right"],
                    ["top", "From top"], ["bottom", "From bottom"], ["wipe", "Wipe"], ["wave", "Wave"], ["grow", "Grow"],
                    ["center", "Center"], ["any", "Any"], ["outer", "Outer"], ["random", "Random"], ["circleSelect", "Circle shader"],
                    ["circlePit", "Circle pit"], ["magic", "Magic"], ["Doom", "Doom"], ["Peel", "Peel"], ["transition", "Shader fade"],
                    ["pixelate", "Pixelate"], ["stripes", "Stripes"], ["crt", "CRT"], ["dissolve", "Dissolve"], ["glitch", "Glitch"],
                    ["ripple", "Ripple"], ["shatter", "Shatter"], ["inirMelt", "iNiR Melt"], ["inirVeil", "Chromatic Veil"],
                    ["inirFracture", "Glass Fracture"], ["inirInk", "Sumi Wash"], ["inirPrism", "Prism Slices"],
                    ["photoCutout", "Photo Cutout"], ["cropRelay", "Crop Relay"], ["softWarp", "Soft Warp"],
                    ["filmGate", "Film Gate"], ["silkFold", "Silk Fold"], ["glassTide", "Glass Tide"], ["orbitPrint", "Orbit Print"],
                    ["shaderRandom", "Random shader"]] }),
                system("background.transition.duration", "Duration", "level", 0, { from: 0, to: 6000, step: 100, unit: "ms", fit: 0, fitLabel: "Automatic", when: "background.transition.enable" })
            ] },
            { title: "Effects", rows: [
                system("background.effects.glyphs.enable", "Draw the wallpaper as glyphs", "switch", false, { note: "Pictures, GIFs and videos are redrawn as glowing characters." }),
                system("background.effects.enableBlur", "Blur the wallpaper", "switch", true),
                system("background.effects.blurRadius", "Blur", "level", 22, { from: 4, to: 80, step: 2, unit: "px", when: "background.effects.enableBlur" }),
                system("background.effects.dim", "Always dim", "level", 0, { from: 0, to: 60, step: 5, unit: "share" }),
                system("background.effects.dynamicDim", "Dim with windows open", "level", 0, { from: 0, to: 60, step: 5, unit: "share" }),
                system("background.enableAnimation", "Play live wallpapers", "switch", true),
                system("background.videoPause", "Pause live wallpapers", "choice", "covered", { options: [["never", "Never"], ["fullscreen", "Behind fullscreen"], ["covered", "When covered"]] }),
                system("background.pauseAnimationOnBattery", "Pause on battery", "switch", true)
            ] },
            { title: "Overview backdrop", rows: [
                system("background.backdrop.enable", "Wallpaper behind the overview", "switch", true, { when: "#niri" }),
                system("background.backdrop.blurRadius", "Blur", "level", 40, { from: 0, to: 100, step: 5, unit: "px", when: "background.backdrop.enable" }),
                system("background.backdrop.dim", "Dim", "level", 0, { from: 0, to: 100, step: 5, unit: "share", when: "background.backdrop.enable" }),
                system("background.backdrop.enableAnimation", "Animate in the overview", "switch", false, { when: "background.backdrop.enable" }),
                system("background.backdrop.hideWallpaper", "Only the backdrop on the desktop", "switch", false, { when: "background.backdrop.enable" })
            ] },
            { title: "Apps take the colours", rows: [
                system("appearance.wallpaperTheming.enableAppsAndShell", "GTK and KDE apps", "switch", true),
                system("appearance.wallpaperTheming.enableQtApps", "Qt apps", "switch", true, { when: "appearance.wallpaperTheming.enableAppsAndShell" }),
                system("appearance.wallpaperTheming.enableTerminal", "Terminals", "switch", true),
                system("appearance.wallpaperTheming.enableFirefox", "Firefox", "switch", true),
                system("appearance.wallpaperTheming.enableChrome", "Chrome and Chromium", "switch", true),
                system("appearance.wallpaperTheming.enableVSCode", "VS Code", "switch", true),
                system("appearance.wallpaperTheming.enableZed", "Zed", "switch", true),
                system("appearance.wallpaperTheming.enableVesktop", "Discord (Vesktop)", "switch", true),
                system("appearance.wallpaperTheming.enableSpicetify", "Spotify (Spicetify)", "switch", true),
                system("appearance.wallpaperTheming.enablePearDesktop", "YouTube Music (Pear Desktop)", "switch", true),
                system("appearance.wallpaperTheming.enableSteam", "Steam", "switch", true),
                system("appearance.wallpaperTheming.enableNeovim", "Neovim", "switch", false),
                system("appearance.wallpaperTheming.enableCava", "Cava", "switch", true)
            ] },
            { title: "Icons and fonts", rows: [
                system("appearance.iconTheme", "Icons", "choice", "", { source: "iconThemes" }),
                system("appearance.typography.syncWithSystem", "Apps use the shell's font", "switch", true)
            ] }
        ]
    },
    {
        id: "startup", summary: "The apps and commands that open when you sign in", title: "Autostart",
        sections: [{ title: "When you sign in", autostart: true, rows: [] }]
    },
    {
        id: "system", summary: "Language, clock, apps, weather and updates", title: "System",
        sections: [
            { title: "Language and time", rows: [
                system("language.ui", "Language", "choice", "auto", { source: "languages" }),
                system("time.format", "Clock", "choice", "hh:mm", { options: [["hh:mm", "24-hour"], ["h:mm ap", "12-hour"], ["h:mm AP", "12-hour AM/PM"]] }),
                system("time.secondPrecision", "Exact seconds", "switch", false)
            ] },
            { title: "Apps", rows: [
                system("apps.terminal", "Terminal", "text", "kitty", { placeholder: "kitty" })
            ] },
            { title: "Desktop", rows: [
                system("panelFamily", "Family", "choice", "ansi", { source: "families", note: "The whole desktop changes to it" }),
                system("familyTransitionAnimation", "Animate the switch", "switch", true),
                toggle("settings.overlay", "Settings over the desktop", "Opens inside the shell, with the desktop in sight, instead of in a window")
            ] },
            { title: "Weather", rows: [
                system("weather.enable", "Weather", "switch", true),
                system("weather.city", "Place", "text", "", { when: "weather.enable", placeholder: "Buenos Aires" }),
                system("weather.enableGPS", "Use GPS when there is one", "switch", false, { when: "weather.enable" }),
                system("weather.useUSCS", "Fahrenheit", "switch", false, { when: "weather.enable" }),
                system("weather.fetchInterval", "Check every", "level", 10, { from: 5, to: 60, step: 5, unit: "min", when: "weather.enable" })
            ] },
            { title: "Updates", rows: [
                system("shellUpdates.enabled", "Watch for new iNiR versions", "switch", true),
                system("shellUpdates.checkIntervalMinutes", "Check every", "level", 360, { from: 60, to: 1440, step: 60, unit: "min", when: "shellUpdates.enabled" }),
                system("shellUpdates.openTerminalOnUpdate", "Update in a terminal", "switch", true, { when: "shellUpdates.enabled" })
            ] }
        ]
    }
]
