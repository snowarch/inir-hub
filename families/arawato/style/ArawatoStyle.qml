pragma Singleton
import QtQuick
import Quickshell
import qs.services
import qs.modules.common
Singleton {
    id: root
    readonly property var cfg: Config.options?.arawato
    readonly property var look: cfg?.look
    readonly property string themeMode: look?.theme ?? "classic"
    readonly property bool lowPower: (cfg?.performance?.followShell ?? true) && (Config.options?.performance?.lowPower ?? false)
    readonly property real motionScale: lowPower ? 0.0 : Number(look?.motion ?? 1.0)
    readonly property bool animationsEnabled: motionScale > 0.01
    readonly property int fastDuration: animationsEnabled ? Math.max(60, Math.round(140 * motionScale)) : 0
    readonly property int expandDuration: animationsEnabled ? Math.max(80, Math.round(200 * motionScale)) : 0
    readonly property bool blurEnabled: (look?.blur ?? true) && !lowPower
    readonly property bool glowEnabled: (look?.glow ?? true) && !lowPower
    readonly property int borderWidth: Math.max(1, Number(look?.borderWidth ?? 1))
    readonly property bool doubleBorder: look?.doubleBorder ?? true
    readonly property string shapeMode: look?.shape ?? "chevron"
    readonly property string shape: shapeMode
    readonly property string labelsMode: look?.labels ?? "glyph"
    readonly property string labels: labelsMode
    readonly property int notch: Number(look?.notch ?? 12)
    readonly property int overlap: Number(look?.overlap ?? 9)
    readonly property int corners: Number(look?.corners ?? 0)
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
    readonly property color wallPrimary: Appearance.colors?.colPrimary ?? "#D10A12" // literal: arawato fallback crimson
    readonly property color rawAccent: {
        if (themeMode === "classic") return look?.accent || "#D10A12" // literal: arawato classic crimson
        if (themeMode === "softEmber") return "#C84B59" // literal: arawato soft ember preset
        if (themeMode === "stealth") return "#8E96A4" // literal: arawato stealth slate preset
        if (themeMode === "retroHud") return "#D8CEB8" // literal: retro HUD warm sand preset
        if (themeMode === "wallpaperSoft") return Qt.tint("#1A1A20", Qt.rgba(wallPrimary.r, wallPrimary.g, wallPrimary.b, 0.55)) // literal: arawato wallpaper tint base
        if (themeMode === "wallpaperVivid") return wallPrimary
        if (themeMode === "custom") return look?.customAccent || "#D10A12" // literal: arawato custom accent fallback
        return look?.accent || "#D10A12" // literal: arawato default crimson
    }
    readonly property color carbon: "#0A0A0C" // literal: arawato TUI carbon base
    readonly property color graphite: "#121216" // literal: arawato TUI graphite surface
    readonly property color graphiteHover: "#1B1B22" // literal: arawato TUI graphite hover
    readonly property color graphiteActive: themeMode === "classic" ? "#221418" : "#1F212B" // literal: arawato TUI active surface
    readonly property color crimson: rawAccent
    readonly property color crimsonDim: Qt.rgba(crimson.r, crimson.g, crimson.b, 0.42)
    readonly property color bone: "#E8E8D5" // literal: arawato TUI bone foreground
    readonly property color mute: "#8A8A93" // literal: arawato TUI muted foreground
    readonly property color dim: themeMode === "classic" && borderAlpha === 0.34 ? "#2A2A32" : Qt.rgba(bone.r, bone.g, bone.b, borderAlpha) // literal: arawato TUI hairline border
    readonly property color ok: "#39D98A" // literal: arawato TUI ok status
    readonly property color inkOnAccent: ((0.299 * crimson.r + 0.587 * crimson.g + 0.114 * crimson.b) > 0.56) ? "#0A0A0C" : "#F4F4EE" // literal: arawato adaptive contrast ink
    readonly property color panelSurface: Qt.rgba(graphite.r, graphite.g, graphite.b, blurEnabled ? surfaceAlpha : Math.min(0.99, surfaceAlpha + 0.05))
    readonly property color carbonSurface: Qt.rgba(carbon.r, carbon.g, carbon.b, blurEnabled ? Math.max(0.60, surfaceAlpha - 0.04) : 0.98)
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
    function setConfigValue(dotPath: string, val: var): void { Config.setNestedValue("arawato." + dotPath, val) }
}

