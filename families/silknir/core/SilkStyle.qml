pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

// Single source of visual tokens for SiLKNiR (Silksong dark-glass palette, typography, radii and motion).
// Also satisfies the FamilyStyle contract exposed through SilkFamilyStyle.qml for shared iNiR surfaces.
Singleton {
    id: root

    // === Palette presets (unique file with literal hex tokens) ===
    readonly property var _palettes: ({
        silksong: {
            voidBg: "#070a09", // literal: silknir palette silksong void
            panelBase: "#0b110e", // literal: silknir palette silksong panel
            silk: "#f3efe6", // literal: silknir palette silksong silk
            bone: "#d4cdc0", // literal: silknir palette silksong bone
            mute: "#8c968f", // literal: silknir palette silksong mute
            crimson: "#b8293d", // literal: silknir palette silksong crimson
            amber: "#cfa44a", // literal: silknir palette silksong amber
            moss: "#4d8a3c", // literal: silknir palette silksong moss
            ochre: "#845220", // literal: silknir palette silksong ws ochre
            slate: "#384e5c", // literal: silknir palette silksong ws slate
            crimsonDeep: "#912030", // literal: silknir palette silksong ws crimson
            citadel: "#706030" // literal: silknir palette silksong ws citadel
        },
        citadel: {
            voidBg: "#0b0907", // literal: silknir palette citadel void
            panelBase: "#14110c", // literal: silknir palette citadel panel
            silk: "#f7f0df", // literal: silknir palette citadel silk
            bone: "#dfd2b5", // literal: silknir palette citadel bone
            mute: "#9c9079", // literal: silknir palette citadel mute
            crimson: "#c23b3b", // literal: silknir palette citadel crimson
            amber: "#e0b354", // literal: silknir palette citadel amber
            moss: "#6b8a42", // literal: silknir palette citadel moss
            ochre: "#9a6328", // literal: silknir palette citadel ws ochre
            slate: "#4e5c64", // literal: silknir palette citadel ws slate
            crimsonDeep: "#992a2a", // literal: silknir palette citadel ws crimson
            citadel: "#9e8138" // literal: silknir palette citadel ws citadel
        },
        abyss: {
            voidBg: "#05070a", // literal: silknir palette abyss void
            panelBase: "#0a0e14", // literal: silknir palette abyss panel
            silk: "#e9eff5", // literal: silknir palette abyss silk
            bone: "#bcc7d4", // literal: silknir palette abyss bone
            mute: "#7c8999", // literal: silknir palette abyss mute
            crimson: "#b83552", // literal: silknir palette abyss crimson
            amber: "#7ea6c8", // literal: silknir palette abyss amber
            moss: "#3d7c6e", // literal: silknir palette abyss moss
            ochre: "#596a82", // literal: silknir palette abyss ws ochre
            slate: "#3c5870", // literal: silknir palette abyss ws slate
            crimsonDeep: "#8a223b", // literal: silknir palette abyss ws crimson
            citadel: "#526b80" // literal: silknir palette abyss ws citadel
        },
        moss: {
            voidBg: "#060b07", // literal: silknir palette moss void
            panelBase: "#0c160e", // literal: silknir palette moss panel
            silk: "#eef4ea", // literal: silknir palette moss silk
            bone: "#c8d6c1", // literal: silknir palette moss bone
            mute: "#80967f", // literal: silknir palette moss mute
            crimson: "#bf3b48", // literal: silknir palette moss crimson
            amber: "#8bc263", // literal: silknir palette moss amber
            moss: "#4ca64c", // literal: silknir palette moss moss
            ochre: "#7d6b2e", // literal: silknir palette moss ws ochre
            slate: "#385c52", // literal: silknir palette moss ws slate
            crimsonDeep: "#942834", // literal: silknir palette moss ws crimson
            citadel: "#587a42" // literal: silknir palette moss ws citadel
        }
    })

    function _adaptivePalette(primaryCol: color, secondaryCol: color): var {
        const base = root._palettes.silksong
        const p = Qt.color(primaryCol)
        const s = Qt.color(secondaryCol)
        const h1 = (p.valid && p.hslHue >= 0) ? p.hslHue : 0.11
        const h2 = (s.valid && s.hslHue >= 0) ? s.hslHue : ((h1 + 0.52) % 1.0)
        const sat = p.valid ? Math.max(0.28, Math.min(0.72, p.hslSaturation)) : 0.45
        const sat2 = s.valid ? Math.max(0.26, Math.min(0.68, s.hslSaturation)) : 0.40
        return ({
            voidBg: Qt.hsla(h1, Math.min(0.26, sat * 0.36), 0.04, 1.0),
            panelBase: Qt.hsla(h1, Math.min(0.30, sat * 0.44), 0.08, 1.0),
            silk: Qt.hsla(h1, Math.min(0.20, sat * 0.24), 0.94, 1.0),
            bone: Qt.hsla(h1, Math.min(0.18, sat * 0.24), 0.80, 1.0),
            mute: Qt.hsla(h1, Math.min(0.16, sat * 0.22), 0.57, 1.0),
            crimson: Qt.color(base.crimson),
            amber: Qt.hsla(h1, Math.max(0.46, Math.min(0.76, sat)), 0.62, 1.0),
            moss: Qt.hsla(h2, Math.max(0.36, Math.min(0.62, sat2)), 0.44, 1.0),
            ochre: Qt.hsla((h1 + 0.08) % 1.0, Math.min(0.55, sat), 0.36, 1.0),
            slate: Qt.hsla((h2 + 0.12) % 1.0, Math.min(0.45, sat2), 0.32, 1.0),
            crimsonDeep: Qt.color(base.crimsonDeep),
            citadel: Qt.hsla((h1 + 0.92) % 1.0, Math.min(0.50, sat), 0.38, 1.0)
        })
    }

    readonly property bool light: SilkConfig.colorScheme === "light"
        || (SilkConfig.colorScheme === "auto" && !(Appearance.m3colors?.darkmode ?? true))

    function _lightVariant(p: var): var {
        return ({
            voidBg: "#f2ede2", // literal: silknir light parchment void
            panelBase: "#faf6ed", // literal: silknir light parchment panel
            silk: "#1c1a17", // literal: silknir light ink primary
            bone: "#3d372f", // literal: silknir light ink secondary
            mute: "#6e665b", // literal: silknir light ink muted
            crimson: p.crimson,
            amber: ColorUtils.mix(Qt.color(p.amber), Qt.color("#5c3d0e"), 0.62), // literal: silknir light contrast amber
            moss: p.moss,
            ochre: p.ochre,
            slate: p.slate,
            crimsonDeep: p.crimsonDeep,
            citadel: p.citadel
        })
    }

    // === Live adaptive wallpaper sampling (0 CPU/RAM when not in adaptive mode or preview) ===
    property bool previewAdaptiveOverride: false
    property int _recolourRev: 0
    property string _lastRecolouredPath: ""

    readonly property bool _adaptiveActive: SilkConfig.themePreset === "adaptive" || root.previewAdaptiveOverride
    readonly property string _shownWallpaperUrl: (SilkState.worn && root._adaptiveActive)
        ? String(Wallpapers.shownWallpaperUrl ?? "")
        : ""
    readonly property string _effectiveWallpaperPath: String(Wallpapers.effectiveWallpaperPath ?? "")

    ColorQuantizer {
        id: silkWallQuant
        source: root._shownWallpaperUrl
        depth: 3 // 2^3 = 8 colors at 32px rescale (ultra-light native C++, 0 GPU)
        rescaleSize: 32
    }

    Connections {
        target: MaterialThemeLoader
        function onRecoloured(): void {
            root._lastRecolouredPath = String(Wallpapers.effectiveWallpaperPath ?? "")
            root._recolourRev++
        }
    }

    Connections {
        target: SilkState
        function onWornChanged(): void {
            if (!SilkState.worn)
                root.previewAdaptiveOverride = false
        }
    }

    function _sampleScore(c: color): real {
        if (!c || !c.valid) return -1
        const l = c.hslLightness
        const s = c.hslSaturation
        if (l < 0.08 || l > 0.92) return s * 0.15
        return (s * 1.4 + 0.12) * (1.0 - Math.abs(l - 0.52) * 0.9)
    }

    function _pickQuantizedPair(colorsList: var): var {
        if (!colorsList || colorsList.length === 0) return null
        let primary = null
        let bestScore = -1
        for (let i = 0; i < colorsList.length; i++) {
            const c = Qt.color(colorsList[i])
            const sc = root._sampleScore(c)
            if (sc > bestScore) {
                bestScore = sc
                primary = c
            }
        }
        if (!primary || !primary.valid) return null
        let secondary = null
        let bestSec = -1
        for (let i = 0; i < colorsList.length; i++) {
            const c = Qt.color(colorsList[i])
            if (!c.valid) continue
            let dh = Math.abs(c.hslHue - primary.hslHue)
            if (dh > 0.5) dh = 1.0 - dh
            const sc = root._sampleScore(c) + (dh >= 0.12 ? 0.65 : dh * 2.0)
            if (sc > bestSec) {
                bestSec = sc
                secondary = c
            }
        }
        return {
            primary: primary,
            secondary: (secondary && secondary.valid) ? secondary : primary
        }
    }

    readonly property var _quantizedPair: root._adaptiveActive ? root._pickQuantizedPair(silkWallQuant.colors) : null

    readonly property var _adaptiveColors: {
        void root._recolourRev
        const isAuto = (Config.options?.appearance?.theme ?? "auto") === "auto"
        const m3Primary = Appearance.colors?.colPrimary ?? root._palettes.silksong.amber
        const m3Secondary = Appearance.colors?.colSecondary ?? root._palettes.silksong.moss
        const previewing = Boolean(Wallpapers.internalPreviewActive)
        const awaitingSwitchwall = root._effectiveWallpaperPath.length > 0
            && root._lastRecolouredPath !== root._effectiveWallpaperPath

        // Use instant native ColorQuantizer during live wallpaper preview, while switchwall.sh is still running,
        // or when the shell uses a static global theme (where MaterialThemeLoader blocks wallpaper updates).
        if (root._quantizedPair && (previewing || awaitingSwitchwall || !isAuto)) {
            return root._adaptivePalette(root._quantizedPair.primary, root._quantizedPair.secondary)
        }
        return root._adaptivePalette(m3Primary, m3Secondary)
    }

    readonly property var _basePalette: root._adaptiveActive
        ? root._adaptiveColors
        : (root._palettes[SilkConfig.themePreset] ?? root._palettes.silksong)

    readonly property var _activePalette: root.light ? root._lightVariant(root._basePalette) : root._basePalette
    readonly property bool _hasCustomAccent: SilkConfig.customAccent.length > 0 && Qt.color(SilkConfig.customAccent).valid

    readonly property color colorVoid: root._activePalette.voidBg
    readonly property color colorPanelBase: root._activePalette.panelBase
    readonly property color colorSilk: root._activePalette.silk
    readonly property color colorBone: root._activePalette.bone
    readonly property color colorMute: root._activePalette.mute
    readonly property color colorCrimson: root._activePalette.crimson
    readonly property color colorAmber: root._hasCustomAccent
        ? Qt.color(SilkConfig.customAccent)
        : root._activePalette.amber
    readonly property color colorMoss: root._activePalette.moss
    readonly property color colorOchre: root._activePalette.ochre
    readonly property color colorSlate: root._activePalette.slate
    readonly property color colorCrimsonDeep: root._activePalette.crimsonDeep
    readonly property color colorCitadel: root._activePalette.citadel
    readonly property color colorBlack: "#000000" // literal: silknir shadow/scrim base

    readonly property var workspaceAccents: [
        root.colorMoss,
        root.colorOchre,
        root.colorSlate,
        root.colorCrimsonDeep,
        root.colorCitadel
    ]

    function workspaceAccent(index: int): color {
        const count = root.workspaceAccents.length
        const safe = Number.isFinite(index) ? ((index % count) + count) % count : 0
        return root.workspaceAccents[safe]
    }

    function panelFill(alphaPercent: real): color {
        return root.surfaceFill(alphaPercent)
    }

    // === Surface & visual effects (opt-in; 0 GPU overhead when "solid") ===
    readonly property string effectiveSurfaceEffect: SilkConfig.effectiveSurfaceEffect
    readonly property real effectStrength: SilkConfig.effectIntensity / 100.0
    readonly property bool surfaceEffectIsGlow: root.effectiveSurfaceEffect === "silkGlow"
    readonly property bool surfaceEffectIsCrystal: root.effectiveSurfaceEffect === "crystal"
    readonly property bool surfaceEffectIsBlurred: root.effectiveSurfaceEffect === "blurred"
    readonly property bool surfaceEffectIsLiquid: root.effectiveSurfaceEffect === "liquid"
    readonly property bool surfaceEffectUsesShader: root.surfaceEffectIsBlurred || root.surfaceEffectIsLiquid
    readonly property bool compositorBlurWanted: CompositorService.blurRegions
        && !SilkConfig.ecoEffective
        && !SilkConfig.memoryOver
        && (root.surfaceEffectIsCrystal || root.surfaceEffectUsesShader)

    function surfaceAlphaFor(alphaPercent: real): real {
        const clamped = Math.max(45, Math.min(96, Number.isFinite(alphaPercent) ? alphaPercent : 78))
        const base = clamped / 100.0
        if (root.surfaceEffectIsCrystal)
            return Math.max(0.42, base - 0.22 * root.effectStrength)
        if (root.surfaceEffectUsesShader)
            return Math.max(0.38, base - 0.28 * root.effectStrength)
        return base
    }

    function surfaceFill(alphaPercent: real): color {
        return ColorUtils.applyAlpha(root.colorPanelBase, root.surfaceAlphaFor(alphaPercent))
    }

    function surfaceCardFill(alphaPercent: real): color {
        if (root.surfaceEffectUsesShader)
            return ColorUtils.applyAlpha(root.colorPanelBase, 0.0)
        return root.surfaceFill(alphaPercent)
    }

    // === Dark-glass surface helpers ===
    readonly property color colorThread: ColorUtils.applyAlpha(root.colorSilk, 0.34)
    readonly property color colorPanelBorder: ColorUtils.applyAlpha(root.colorSilk, root.surfaceEffectIsCrystal ? 0.54 : 0.45)
    readonly property color colorHaloIdle: ColorUtils.applyAlpha(root.colorSilk, root.surfaceEffectIsGlow ? (0.18 + 0.16 * root.effectStrength) : 0.14)
    readonly property color colorHaloActive: ColorUtils.applyAlpha(root.colorAmber, root.surfaceEffectIsGlow ? (0.48 + 0.30 * root.effectStrength) : 0.50)
    readonly property color colorGlowOuter: ColorUtils.applyAlpha(root.colorAmber, 0.16 + 0.36 * root.effectStrength)
    readonly property color colorGlowInner: ColorUtils.applyAlpha(root.colorSilk, 0.12 + 0.24 * root.effectStrength)
    readonly property color colorSpecularTop: ColorUtils.applyAlpha(root.colorSilk, (root.light ? 0.48 : 0.20) + 0.26 * root.effectStrength)
    readonly property color colorSpecularBottom: ColorUtils.applyAlpha(root.colorVoid, (root.light ? 0.14 : 0.30) + 0.20 * root.effectStrength)
    readonly property color colorCrystalWashTop: ColorUtils.applyAlpha(root.colorSilk, (root.light ? 0.22 : 0.07) + 0.11 * root.effectStrength)
    readonly property color colorCrystalWashBottom: ColorUtils.applyAlpha(root.colorPanelBase, 0.0)
    readonly property color colorPanelDefault: root.surfaceFill(SilkConfig.panelAlpha)

    // === Typography resolution via Qt.fontFamilies() ===
    readonly property var _installedFonts: Qt.fontFamilies()
    function _pickFont(candidates: var, fallback: string): string {
        const installed = root._installedFonts
        for (let i = 0; i < candidates.length; i++) {
            const wanted = String(candidates[i]).toLowerCase()
            for (let j = 0; j < installed.length; j++) {
                if (String(installed[j]).toLowerCase() === wanted)
                    return String(installed[j])
            }
        }
        return fallback
    }

    readonly property string fontDisplay: root._pickFont(
        ["Cinzel", "Noto Serif Display", "Noto Serif", "DejaVu Serif"],
        "serif"
    )
    readonly property string fontBody: root._pickFont(
        ["Spectral", "Noto Serif", "DejaVu Serif", "Liberation Serif"],
        "serif"
    )
    readonly property string fontMono: root._pickFont(
        ["JetBrains Mono", "JetBrainsMono Nerd Font"],
        Appearance.font.family.monospace
    )
    readonly property string fontIcon: Appearance.font.family.iconMaterial

    // === FamilyStyle contract tokens ===
    readonly property string glyphFont: ""
    readonly property bool glassy: root.effectiveSurfaceEffect !== "solid"
    readonly property bool motionEnabled: SilkConfig.motionEffective
    readonly property real density: SilkConfig.surfaceDensity === "compact"
        ? 0.86
        : (SilkConfig.surfaceDensity === "spacious" ? 1.12 : 0.96)
    readonly property real ornamentOpacity: SilkConfig.ornamentIntensity === "minimal"
        ? 0.25
        : (SilkConfig.ornamentIntensity === "subtle" ? 0.58 : 1.0)

    readonly property color accent: root.colorAmber
    readonly property color secondaryAccent: root.colorCrimson
    readonly property color wallpaperLight: root.colorAmber
    readonly property color text: root.colorSilk
    readonly property color textStrong: root.colorSilk
    readonly property color textSecondary: root.colorBone
    readonly property color textTertiary: ColorUtils.applyAlpha(root.colorMute, 0.78)
    readonly property color subtext: root.colorMute

    readonly property color surface: root.colorVoid
    readonly property color bodySurface: root.colorPanelBase
    readonly property color surfaceHigh: ColorUtils.mix(root.colorPanelBase, root.colorSilk, 0.93)
    readonly property color surfaceHighest: ColorUtils.mix(root.colorPanelBase, root.colorSilk, 0.88)
    readonly property color raised: root.colorPanelDefault
    readonly property color fill: root.colorPanelDefault
    readonly property color fillQuiet: ColorUtils.applyAlpha(root.colorSilk, 0.06)
    readonly property color fillHover: ColorUtils.applyAlpha(root.colorSilk, 0.12)
    readonly property color fillActive: ColorUtils.applyAlpha(root.colorAmber, 0.22)
    readonly property color border: root.colorPanelBorder
    readonly property color hairlineStrong: root.colorThread
    readonly property color danger: root.colorCrimson
    readonly property color success: root.colorMoss

    readonly property color inkOnAccent: root.colorVoid
    readonly property color onTint: root.colorSilk
    readonly property color inkOnLight: root.colorVoid
    readonly property color inkOnDark: root.colorSilk
    readonly property color onMedia: root.colorSilk
    readonly property color onMediaSecondary: ColorUtils.applyAlpha(root.colorSilk, 0.74)
    readonly property color onMediaFill: ColorUtils.applyAlpha(root.colorSilk, 0.16)
    readonly property color highlightOnMedia: root.colorAmber
    readonly property color dangerOnMedia: root.colorCrimson

    readonly property color veilStrong: ColorUtils.applyAlpha(root.colorVoid, 0.78)
    readonly property color scrim: ColorUtils.applyAlpha(root.colorBlack, 0.68)
    readonly property color shadow: ColorUtils.applyAlpha(root.colorBlack, 0.55)
    readonly property color plateShadow: ColorUtils.applyAlpha(root.colorBlack, 0.48)
    readonly property var widgetPaletteNames: ["silknir", "system"]
    readonly property string toastSkin: ""

    readonly property string fontMain: root.fontBody
    readonly property string fontNumbers: root.fontMono
    readonly property string fontTitle: root.fontDisplay
    readonly property real typeScale: Appearance.fontSizeScale ?? 1.0
    readonly property int typeMicro: Math.max(9, Math.round(10 * root.typeScale))
    readonly property int typeFootnote: Math.max(10, Math.round(11 * root.typeScale))
    readonly property int typeMeta: Math.max(11, Math.round(12 * root.typeScale))
    readonly property int typeLabel: Math.max(12, Math.round(14 * root.typeScale))
    readonly property int typeTitle: Math.max(15, Math.round(18 * root.typeScale))
    readonly property int typeHero: Math.max(20, Math.round(26 * root.typeScale))

    readonly property int radiusChip: 6
    readonly property int radiusRow: 8
    readonly property int radiusTile: 10
    readonly property int radiusCard: 12
    readonly property int radiusPlate: 14
    readonly property int radiusSheet: 16
    readonly property int radiusPanel: 16
    readonly property int spaceSmall: Math.max(4, Math.round(6 * root.density))
    readonly property int spaceMedium: Math.max(8, Math.round(12 * root.density))
    readonly property int spaceLarge: Math.max(12, Math.round(18 * root.density))
    readonly property real _frameScale: SilkConfig.frameMarginScale / 100.0
    readonly property int barContentInsetVertical: 14
    readonly property int barContentInsetHorizontal: 12
    readonly property int barEdgeMarginVertical: 10
    readonly property int barEdgeMarginHorizontal: Math.max(24, Math.round(64 * root._frameScale))
    readonly property int frameMarginVertical: Math.round(42 * root._frameScale)
    readonly property int frameMarginHorizontal: Math.round(54 * root._frameScale)
    readonly property int frameCornerMarginVertical: Math.round(26 * root._frameScale)
    readonly property int frameCornerMarginHorizontal: Math.round(38 * root._frameScale)
    readonly property int overlayMarginVertical: 64
    readonly property int overlayMarginHorizontal: 84
    readonly property int sideEdgeMargin: 14
    readonly property int edgeTriggerThickness: 5
    readonly property int tabWidth: 38
    readonly property int tabHeight: 136
    readonly property int tabEdgeInset: Math.round(root.frameMarginHorizontal - root.tabWidth / 2)
    readonly property int railWidth: 48
    readonly property int railEdgeInset: Math.round(root.frameMarginHorizontal - root.railWidth / 2)
    readonly property int drawerWidth: 356
    readonly property int drawerMarginLeft: 84
    readonly property int drawerMarginVertical: 64
    readonly property int reserveTop: 64
    readonly property int reserveBottom: 64
    readonly property int reserveLeft: root.tabEdgeInset + root.tabWidth + 11
    readonly property int reserveRight: root.railEdgeInset + root.railWidth + 10
    readonly property real shapeScale: 1.0

    readonly property int revealDuration: root.duration(140)
    readonly property int feedbackDuration: root.duration(100)
    readonly property int moveDuration: root.duration(180)
    readonly property int morphDuration: root.duration(180)
    readonly property int emergeDuration: root.duration(160)
    readonly property int recedeDuration: root.duration(120)
    readonly property var moveCurve: Appearance.animationCurves.standardDecel
    readonly property var morphCurve: Appearance.animationCurves.standardDecel
    readonly property var emergeCurve: Appearance.animationCurves.emphasizedLastHalf
    readonly property var recedeCurve: Appearance.animationCurves.emphasizedFirstHalf
    readonly property int feedbackEasing: Easing.OutCubic
    readonly property string morphName: ""

    // === Centralized panel open/close motion tokens ("liquid" | "silk" | "none") ===
    readonly property string panelMotion: SilkConfig.effectivePanelMotion
    readonly property bool panelMotionLiquid: root.panelMotion === "liquid"
    readonly property bool panelMotionEnabled: root.panelMotion !== "none"
    readonly property int panelOpenDuration: !root.panelMotionEnabled
        ? 0
        : Math.min(145, Appearance.calcEffectiveDuration(root.panelMotionLiquid ? 135 : 115))
    readonly property int panelCloseDuration: 0
    readonly property int panelOpenEasing: root.panelMotionLiquid ? Easing.OutQuint : Easing.OutCubic
    readonly property int panelOpenOpacityEasing: Easing.OutCubic
    readonly property int panelCloseEasing: Easing.InCubic
    readonly property real panelLiquidOvershoot: 0.0
    readonly property real panelClosedScale: 1.0
    readonly property real panelClosedScaleAxis: 1.0
    readonly property real panelSlideDistance: root.panelMotionLiquid ? 10 : 6

    function duration(ms: int): int {
        if (!root.motionEnabled) return 0
        return Math.min(180, Appearance.calcEffectiveDuration(ms))
    }
    function pressScale(base: real): real { return root.motionEnabled ? Math.max(0.97, base) : 1.0 }
    function weight(base: int): int { return base }
    function concentric(outer: real, inset: real, floor: real): int {
        return Math.max(Math.round(floor), Math.round(outer - inset))
    }
    function concentricPad(outer: real, floor: real): int {
        return Math.max(Math.round(floor), Math.round(outer * 0.25 + 6))
    }
    function iconRadius(size: real): int { return Math.max(4, Math.round(size * 0.24)) }
    function tintFill(tint: color): color { return ColorUtils.applyAlpha(tint, 0.16) }
    function tintFillHover(tint: color): color { return ColorUtils.applyAlpha(tint, 0.24) }
    function tintBorder(tint: color): color { return ColorUtils.applyAlpha(tint, 0.68) }
    function containerOf(c: color): color { return ColorUtils.mix(root.colorPanelBase, c, 0.78) }
    function onTintFor(tint: color): color {
        return ColorUtils.contrastRatio(root.onTint, tint) >= ColorUtils.contrastRatio(root.inkOnLight, tint)
            ? root.onTint : root.inkOnLight
    }
    function onContainerOf(c: color): color { return root.onTintFor(root.containerOf(c)) }
    function identityOf(c: color): color { return c }
    function deepAccent(seed, fallback): color {
        const c = Qt.color(seed)
        return c.valid ? c : (fallback ?? root.colorAmber)
    }
    function markOn(seed: color, sample: var, darkInk: bool, contrast: real): color {
        return sample ? Lume.mark(seed, sample.level, sample.spread, darkInk, contrast) : seed
    }
    function legibleVeil(material: string, level: real, spread: real, strength: real): real {
        return 0.12 * strength
    }
    function widgetPalette(name: string, vibrance: real): var {
        return [root.colorAmber, root.colorCrimson, root.colorMoss]
    }
}
