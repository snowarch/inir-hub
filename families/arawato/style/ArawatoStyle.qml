pragma Singleton
import QtQuick
import Quickshell
import qs.services
import qs.modules.common
Singleton {
    id: root
    readonly property var cfg: ArawatoConfig.options
    readonly property int cfgRev: ArawatoConfig.revision
    readonly property var look: cfg?.look
    property string instantThemeOverride: ""
    readonly property string themeMode: instantThemeOverride.length > 0 ? instantThemeOverride : (look?.theme ?? "wallpaperSoft")
    readonly property string panelStyle: String(look?.panelStyle ?? "tui")
    readonly property bool isMaterialGlass: panelStyle === "materialGlass" && !lowPower
    readonly property bool lowPower: (cfg?.performance?.followShell ?? true) && (Config.options?.performance?.lowPower ?? false)
    readonly property real motionScale: lowPower ? 0.0 : Number(look?.motion ?? 1.0)
    readonly property bool animationsEnabled: motionScale > 0.01
    readonly property bool panelTransitionsEnabled: animationsEnabled && (cfg?.animations?.panelTransitions ?? true)
    readonly property int panelTransitionDuration: panelTransitionsEnabled ? Math.max(80, Math.min(130, Math.round(115 * motionScale))) : 0
    readonly property int fastDuration: animationsEnabled ? Math.max(60, Math.round(140 * motionScale)) : 0
    readonly property int expandDuration: animationsEnabled ? Math.max(80, Math.round(200 * motionScale)) : 0
    readonly property bool blurEnabled: ((look?.blur ?? false) || isMaterialGlass) && !lowPower
    readonly property bool glowEnabled: (look?.glow ?? false) && !lowPower
    readonly property bool scanlinesEnabled: (look?.scanlines ?? false) && !lowPower
    readonly property bool vignetteEnabled: (look?.vignette ?? false) && !lowPower
    readonly property bool backdropBlurEnabled: ((look?.backdropBlur ?? false) || isMaterialGlass) && !lowPower
    readonly property int borderWidth: Math.max(1, Number(look?.borderWidth ?? 1))
    readonly property bool doubleBorder: (look?.doubleBorder ?? true) && panelStyle !== "minimal" && !isMaterialGlass
    readonly property string shapeMode: look?.shape ?? "chevron"
    readonly property string shape: shapeMode
    readonly property string labelsMode: look?.labels ?? "glyph"
    readonly property string labels: labelsMode
    readonly property int notch: Number(look?.notch ?? 12)
    readonly property int overlap: Number(look?.overlap ?? 9)
    readonly property int corners: Number(look?.corners ?? 0)
    readonly property int effectiveCorners: isMaterialGlass ? Math.max(8, corners) : corners
    readonly property real surfaceAlpha: Math.max(0.45, Math.min(1.0, Number(look?.surfaceAlpha ?? 0.94)))
    readonly property real borderAlpha: Math.max(0.08, Math.min(0.95, Number(look?.borderAlpha ?? 0.34)))
    readonly property int barHeight: Number(cfg?.bars?.height ?? 34)
    readonly property int barMargin: Number(cfg?.bars?.margin ?? 6)
    readonly property string fontUi: look?.font || "Share Tech Mono"
    readonly property string fontDisplay: look?.displayFont || "VT323"
    readonly property real fontScale: Number(look?.fontScale ?? 1.0)
    readonly property int textMicro: Math.round(10 * fontScale)
    readonly property int textSmall: Math.round(11 * fontScale)
    readonly property int textUi: Math.round(13 * fontScale)
    readonly property int textTitle: Math.round(15 * fontScale)
    property color _liveWallAccent: (String(look?.sampledAccent ?? "").length > 0 ? Qt.color(look.sampledAccent) : (Appearance.colors?.colPrimary ?? "#D10A12")) // literal: arawato live sampled accent
    property string _liveWallSampledUrl: ""
    readonly property color wallPrimary: _liveWallSampledUrl.length > 0
        ? root._liveWallAccent
        : (String(look?.sampledAccent ?? "").length > 0
            ? Qt.color(look.sampledAccent)
            : (Appearance.colors?.colPrimary ?? "#D10A12")) // literal: arawato fallback crimson
    readonly property color rawAccent: {
        if (themeMode === "classic") return look?.accent || "#D10A12" // literal: arawato classic crimson
        if (themeMode === "softEmber") return "#C84B59" // literal: arawato soft ember preset
        if (themeMode === "stealth") return "#8E96A4" // literal: arawato stealth slate preset
        if (themeMode === "retroHud") return "#D8CEB8" // literal: retro HUD warm sand preset
        if (themeMode === "wallpaperSoft") return Qt.hsla(wallPrimary.hslHue, Math.min(0.46, Math.max(0.24, wallPrimary.hslSaturation * 0.74)), Math.max(0.52, Math.min(0.64, wallPrimary.hslLightness)), 1.0)
        if (themeMode === "wallpaperVivid") return Qt.hsla(wallPrimary.hslHue, Math.min(0.92, Math.max(0.55, wallPrimary.hslSaturation * 1.25)), Math.max(0.50, Math.min(0.64, wallPrimary.hslLightness)), 1.0)
        if (themeMode === "custom") return look?.customAccent || "#D10A12" // literal: arawato custom accent fallback
        return look?.accent || "#D10A12" // literal: arawato default crimson
    }
    readonly property color carbon: "#0A0A0A" // literal: arawato TUI carbon base
    readonly property color graphite: "#151011" // literal: arawato TUI graphite surface
    readonly property color graphiteHover: "#201719" // literal: arawato TUI graphite hover
    readonly property color graphiteActive: themeMode === "classic" ? "#2A1419" : "#1F1D26" // literal: arawato TUI active surface
    readonly property color crimson: rawAccent
    readonly property color crimsonDim: Qt.rgba(crimson.r, crimson.g, crimson.b, 0.44)
    readonly property color bone: "#E8E8D5" // literal: arawato TUI bone foreground
    readonly property color mute: "#8E8A8C" // literal: arawato TUI muted foreground
    readonly property color dim: themeMode === "classic" && borderAlpha === 0.34 ? "#2F2628" : Qt.rgba(bone.r, bone.g, bone.b, borderAlpha) // literal: arawato TUI hairline border
    readonly property color ok: "#39D98A" // literal: arawato TUI ok status
    readonly property color inkOnAccent: ((0.299 * crimson.r + 0.587 * crimson.g + 0.114 * crimson.b) > 0.56) ? "#0A0A0A" : "#F4F4EE" // literal: arawato adaptive contrast ink
    readonly property real effectiveSurfaceAlpha: isMaterialGlass ? Math.min(surfaceAlpha, 0.78) : (blurEnabled ? surfaceAlpha : Math.min(0.99, surfaceAlpha + 0.04))
    readonly property color panelSurface: Qt.rgba(graphite.r, graphite.g, graphite.b, effectiveSurfaceAlpha)
    readonly property color carbonSurface: Qt.rgba(carbon.r, carbon.g, carbon.b, blurEnabled ? Math.max(0.60, effectiveSurfaceAlpha - 0.04) : 0.98)
    readonly property color neonGlow: Qt.rgba(crimson.r, crimson.g, crimson.b, 0.24)
    readonly property color neonGlowStrong: Qt.rgba(crimson.r, crimson.g, crimson.b, 0.42)
    readonly property color hudBg: Appearance.colors?.colLayer0Base ?? "#0E1016" // literal: fallback hud chassis
    readonly property color hudPanel: Appearance.colors?.colLayer1Base ?? "#141822" // literal: fallback hud panel
    readonly property color hudCard: Appearance.colors?.colLayer2Base ?? "#1A1F2C" // literal: fallback hud card
    readonly property color hudCardHover: Appearance.colors?.colLayer3Base ?? "#222838" // literal: fallback hud card hover
    readonly property color hudSand: Appearance.colors?.colPrimary ?? rawAccent
    readonly property color hudSandBright: Appearance.colors?.colOnSurface ?? "#E6EAF2" // literal: fallback hud foreground
    readonly property color hudMute: Appearance.colors?.colOnSurfaceVariant ?? "#8E96A4" // literal: fallback hud muted
    readonly property color hudLine: Appearance.colors?.colOutlineVariant ?? "#2E3546" // literal: fallback hud hairline
    readonly property color hudOnAccent: Appearance.colors?.colOnPrimary ?? inkOnAccent
    function getConfigValue(dotPath: string, fallback: var): var { return ArawatoConfig.getValue(dotPath, fallback) }
    function setConfigValue(dotPath: string, val: var): void { ArawatoConfig.setValue(dotPath, val) }
    function setConfigValues(batch: var): void { ArawatoConfig.setValues(batch) }
}

