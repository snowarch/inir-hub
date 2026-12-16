import QtQuick
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.arawato.style

// Exposes both bar insets and the shared `style` token object so built-in iNiR surfaces
// (Polkit, Session, Lock, Clipboard, Cheatsheet, RegionSelector, OSK, Overlay, plain widgets)
// inherit the aRaWaTo cyber-TUI palette, sharp corners and monospace typography automatically.
QtObject {
    id: root

    readonly property real thickness: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2

    function insets(screen: var): var {
        const room = ({ left: 0, top: 0, right: 0, bottom: 0 })
        const o = ArawatoStyle.cfg
        const screens = Array.from(o?.bars?.screenList ?? [])
        const listed = screens.length === 0 || screens.includes(screen?.name ?? "")
        if (!(o?.bars?.reserveSpace ?? true) || !listed || !(GlobalStates.barOpen ?? true))
            return room
        const panels = Config.options?.enabledPanels ?? []
        if (panels.includes("arawatoTopBar") && (o?.bars?.top?.enabled ?? true))
            room[o?.bars?.top?.edge ?? "top"] += thickness
        if (panels.includes("arawatoBottomBar") && (o?.bars?.bottom?.enabled ?? true))
            room[o?.bars?.bottom?.edge ?? "bottom"] += thickness
        return room
    }

    function frameInset(edge: string): real { return insets(null)[edge] ?? 0 }

    readonly property QtObject style: QtObject {
        readonly property string glyphFont: ""
        readonly property bool light: false
        readonly property bool glassy: ArawatoStyle.isMaterialGlass
        readonly property bool motionEnabled: ArawatoStyle.animationsEnabled
        readonly property real density: 0.94

        readonly property color accent: ArawatoStyle.crimson
        readonly property color secondaryAccent: ArawatoStyle.bone
        readonly property color wallpaperLight: ArawatoStyle.wallPrimary
        readonly property color text: ArawatoStyle.bone
        readonly property color textStrong: "#F4F4EE" // literal: arawato family style token
        readonly property color textSecondary: ArawatoStyle.mute
        readonly property color textTertiary: ColorUtils.applyAlpha(ArawatoStyle.mute, 0.72)
        readonly property color subtext: ArawatoStyle.mute

        readonly property color surface: ArawatoStyle.carbon
        readonly property color bodySurface: ArawatoStyle.carbonSurface
        readonly property color surfaceHigh: ArawatoStyle.graphite
        readonly property color surfaceHighest: ArawatoStyle.graphiteHover
        readonly property color raised: ArawatoStyle.panelSurface
        readonly property color fill: ArawatoStyle.graphite
        readonly property color fillQuiet: ColorUtils.applyAlpha(ArawatoStyle.bone, 0.06)
        readonly property color fillHover: ArawatoStyle.graphiteHover
        readonly property color fillActive: ArawatoStyle.graphiteActive
        readonly property color border: ArawatoStyle.dim
        readonly property color hairlineStrong: ArawatoStyle.crimsonDim
        readonly property color danger: "#FF3B4E" // literal: arawato family style token
        readonly property color success: ArawatoStyle.ok

        readonly property color inkOnAccent: ArawatoStyle.inkOnAccent
        readonly property color onTint: "#F4F4EE" // literal: arawato family style token
        readonly property color inkOnLight: "#0A0A0A" // literal: arawato family style token
        readonly property color inkOnDark: "#E8E8D5" // literal: arawato family style token
        readonly property color onMedia: "#F4F4EE" // literal: arawato family style token
        readonly property color onMediaSecondary: ColorUtils.applyAlpha("#F4F4EE", 0.74) // literal: arawato family style token
        readonly property color onMediaFill: ColorUtils.applyAlpha("#F4F4EE", 0.16) // literal: arawato family style token
        readonly property color highlightOnMedia: ArawatoStyle.crimson
        readonly property color dangerOnMedia: "#FF3B4E" // literal: arawato family style token

        readonly property color veilStrong: ColorUtils.applyAlpha(ArawatoStyle.carbon, 0.78)
        readonly property color scrim: ColorUtils.applyAlpha("#000000", 0.72) // literal: arawato family style token
        readonly property color shadow: ColorUtils.applyAlpha("#000000", 0.65) // literal: arawato family style token
        readonly property color plateShadow: ColorUtils.applyAlpha("#000000", 0.55) // literal: arawato family style token
        readonly property var widgetPaletteNames: ["arawato", "system"]
        readonly property string toastSkin: ""

        readonly property string fontMain: ArawatoStyle.fontUi
        readonly property string fontNumbers: ArawatoStyle.fontDisplay
        readonly property string fontTitle: ArawatoStyle.fontUi
        readonly property real typeScale: ArawatoStyle.fontScale
        readonly property int typeFootnote: ArawatoStyle.textMicro
        readonly property int typeMeta: ArawatoStyle.textSmall
        readonly property int typeLabel: ArawatoStyle.textUi
        readonly property int typeTitle: ArawatoStyle.textTitle

        readonly property int radiusChip: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusRow: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusTile: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusCard: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusPlate: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusSheet: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int radiusPanel: Math.max(0, ArawatoStyle.effectiveCorners)
        readonly property int spaceSmall: 6
        readonly property real shapeScale: 1.0

        readonly property int revealDuration: ArawatoStyle.fastDuration
        readonly property int feedbackDuration: Math.max(0, Math.round(ArawatoStyle.fastDuration * 0.7))
        readonly property int moveDuration: ArawatoStyle.expandDuration
        readonly property int morphDuration: ArawatoStyle.expandDuration
        readonly property int emergeDuration: ArawatoStyle.expandDuration
        readonly property int recedeDuration: ArawatoStyle.fastDuration
        readonly property var moveCurve: Appearance.animationCurves.expressiveDefaultSpatial
        readonly property var morphCurve: Appearance.animationCurves.expressiveDefaultSpatial
        readonly property var emergeCurve: Appearance.animationCurves.emphasizedLastHalf
        readonly property var recedeCurve: Appearance.animationCurves.emphasizedFirstHalf
        readonly property int feedbackEasing: Easing.OutCubic
        readonly property string morphName: "tui"

        function duration(ms: int): int { return motionEnabled ? Math.max(40, Math.round(ms * ArawatoStyle.motionScale)) : 0 }
        function pressScale(base: real): real { return motionEnabled ? Math.max(0.97, base) : 1.0 }
        function weight(base: int): int { return base }
        function concentric(outer: real, inset: real, floor: real): int { return Math.max(Math.round(floor), Math.round(outer - inset)) }
        function concentricPad(outer: real, floor: real): int { return Math.max(Math.round(floor), Math.round(outer * 0.25 + 6)) }
        function iconRadius(size: real): int { return Math.max(0, ArawatoStyle.corners) }
        function tintFill(tint: color): color { return ColorUtils.applyAlpha(tint, 0.16) }
        function tintFillHover(tint: color): color { return ColorUtils.applyAlpha(tint, 0.24) }
        function tintBorder(tint: color): color { return ColorUtils.applyAlpha(tint, 0.72) }
        function containerOf(c: color): color { return ColorUtils.mix(ArawatoStyle.graphite, c, 0.78) }
        function onTintFor(tint: color): color {
            return ColorUtils.contrastRatio(onTint, tint) >= ColorUtils.contrastRatio(inkOnLight, tint) ? onTint : inkOnLight
        }
        function onContainerOf(c: color): color { return onTintFor(containerOf(c)) }
        function identityOf(c: color): color { return c }
        function deepAccent(seed, fallback): color {
            const c = Qt.color(seed)
            return c.valid ? c : (fallback ?? ArawatoStyle.crimson)
        }
        function markOn(seed: color, sample: var, darkInk: bool, contrast: real): color {
            return sample ? Lume.mark(seed, sample.level, sample.spread, darkInk, contrast) : seed
        }
        function legibleVeil(material: string, level: real, spread: real, strength: real): real { return 0.12 * strength }
        function widgetPalette(name: string, vibrance: real): var {
            return [ArawatoStyle.crimson, ArawatoStyle.bone, ArawatoStyle.ok]
        }
    }
}
