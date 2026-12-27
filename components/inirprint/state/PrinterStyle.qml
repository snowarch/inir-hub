pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

// Printer dashboard design tokens delegated to FamilyStyle with safe Material/Waffle overrides.
Singleton {
    id: style

    readonly property string family: Plugins.active
    readonly property bool isIris: style.family === "iris"
    readonly property bool isNihil: style.family === "nihil"
    readonly property bool isAnsi: style.family === "ansi"
    readonly property bool isWaffle: style.family === "waffle"
    readonly property bool usesFamilyTokens: style.isIris || style.isNihil || style.isAnsi
        || (FamilyStyle.p !== null && !style.isWaffle && style.family !== "ii")
    readonly property var _fp: (style.isIris && FamilyStyle.p && FamilyStyle.p.surface !== undefined) ? FamilyStyle.p : null
    readonly property string ansiCase: String(Config.options?.ansi?.look?.letterCase ?? "lower")

    readonly property real baseDensity: style._fp ? (style._fp.density ?? 1.0) : (style.usesFamilyTokens ? (FamilyStyle.typeScale ?? 1.0) : 1.0)
    readonly property real density: style.baseDensity
    readonly property bool motionEnabled: FamilyStyle.motionEnabled ?? true
    readonly property bool dark: style.usesFamilyTokens
        ? !(style._fp ? (style._fp.light ?? false) : (FamilyStyle.light ?? false))
        : Qt.color(style.surface).hslLightness < 0.5

    // Surfaces and strokes
    readonly property color surface: style._fp?.surface ?? (style.isAnsi
        ? FamilyStyle.surface
        : (style.usesFamilyTokens ? FamilyStyle.bodySurface : Appearance.colors.colLayer2Base))
    readonly property color bodySurface: style._fp?.surface ?? (style.usesFamilyTokens ? FamilyStyle.bodySurface : Appearance.colors.colLayer2Base)
    readonly property color fill: style.usesFamilyTokens ? FamilyStyle.fill : Appearance.colors.colLayer1Base
    readonly property color formPlate: style._fp?.formPlate ?? (style.usesFamilyTokens ? FamilyStyle.fill : Appearance.colors.colLayer3Base)
    readonly property color fillHover: style.usesFamilyTokens ? FamilyStyle.fillHover : Appearance.colors.colLayer3Hover
    readonly property color fillActive: style.usesFamilyTokens ? FamilyStyle.fillActive : Appearance.colors.colLayer3Active
    readonly property color fillQuiet: FamilyStyle.fillQuiet
    readonly property color plateEdge: style._fp?.plateEdge ?? (style.usesFamilyTokens ? FamilyStyle.border : Appearance.colors.colLayer0Border)
    readonly property color hairline: style._fp?.hairline ?? (style.usesFamilyTokens ? FamilyStyle.border : Appearance.colors.colOutlineVariant)
    readonly property color border: style._fp?.border ?? (style.isAnsi
        ? FamilyStyle.border
        : (style.usesFamilyTokens ? FamilyStyle.hairlineStrong : Appearance.colors.colOutlineVariant))

    // Ink and semantic tones
    readonly property color text: style.usesFamilyTokens ? FamilyStyle.text : Appearance.colors.colOnLayer2
    readonly property color subtext: style.usesFamilyTokens ? FamilyStyle.subtext : Appearance.colors.colSubtext
    readonly property color muted: style._fp?.muted ?? FamilyStyle.textTertiary
    readonly property color gray: style.muted
    readonly property color accent: style.usesFamilyTokens ? FamilyStyle.accent : Appearance.colors.colPrimary
    readonly property color accentFill: style._fp?.accentFill ?? style.accent
    readonly property color accentHover: style._fp?.accentHover ?? (style.usesFamilyTokens
        ? ColorUtils.mix(FamilyStyle.accent, FamilyStyle.inkOnAccent, 0.86)
        : Appearance.colors.colPrimaryHover)
    readonly property color inkOnAccentFill: style._fp?.inkOnAccentFill ?? (style.usesFamilyTokens ? FamilyStyle.inkOnAccent : Appearance.colors.colOnPrimary)
    readonly property color success: style.usesFamilyTokens ? FamilyStyle.success : Appearance.colors.colSuccess
    readonly property color warning: style._fp?.warning ?? (style.isAnsi
        ? FamilyStyle.secondaryAccent
        : (style.usesFamilyTokens ? FamilyStyle.accent : (Appearance.colors.colTertiary ?? Appearance.colors.colPrimary)))
    readonly property color danger: style.usesFamilyTokens ? FamilyStyle.danger : Appearance.colors.colError

    // Typography
    readonly property string fontMain: style._fp?.fontRead ?? FamilyStyle.fontMain
    readonly property string fontTitle: FamilyStyle.fontTitle
    readonly property string fontNumbers: FamilyStyle.fontNumbers
    readonly property string fontMono: style._fp?.fontMono ?? (style.isAnsi ? FamilyStyle.fontMain : Appearance.font.family.monospace)
    readonly property string fontLabel: style._fp?.fontLabel ?? FamilyStyle.fontMain

    readonly property real _ts: FamilyStyle.typeScale ?? 1.0
    readonly property int typeHeadline: Math.max(12, style._fp?.typeHeadline ?? (style.usesFamilyTokens ? (FamilyStyle.typeTitle ?? 15) : Math.round(15 * style._ts)))
    readonly property int typeBody: Math.max(11, style._fp?.typeBody ?? (style.usesFamilyTokens ? (FamilyStyle.typeLabel ?? 14) : Math.round(14 * style._ts)))
    readonly property int typeLabel: Math.max(11, style._fp?.typeLabel ?? (style.usesFamilyTokens ? (FamilyStyle.typeLabel ?? 13) : Math.round(13 * style._ts)))
    readonly property int typeMeta: Math.max(10, style._fp?.typeMeta ?? (style.usesFamilyTokens ? (FamilyStyle.typeMeta ?? 12) : Math.round(12 * style._ts)))
    readonly property int typeCaption: Math.max(9, style._fp?.typeCaption ?? (style.usesFamilyTokens ? (FamilyStyle.typeFootnote ?? 11) : Math.round(11 * style._ts)))

    // Radii
    readonly property int radiusPanel: style._fp?.radiusPanel ?? (style.isAnsi
        ? FamilyStyle.radiusPanel
        : (style.isNihil ? (FamilyStyle.radiusCard ?? 14) : (style.isWaffle ? Appearance.rounding.normal : Appearance.rounding.large)))
    readonly property int radiusCard: style.usesFamilyTokens ? (FamilyStyle.radiusCard ?? 0) : Appearance.rounding.normal
    readonly property int radiusTile: style.usesFamilyTokens ? (FamilyStyle.radiusTile ?? 0) : Appearance.rounding.small
    readonly property int radiusRow: style.usesFamilyTokens ? (FamilyStyle.radiusRow ?? 0) : Appearance.rounding.verysmall
    readonly property int radiusButton: style._fp?.radiusSmall ?? (style.usesFamilyTokens ? (FamilyStyle.radiusTile ?? 0) : Appearance.rounding.small)

    // Motion
    readonly property int feedbackDuration: FamilyStyle.feedbackDuration ?? 100
    readonly property int revealDuration: style.motionEnabled ? Math.max(140, Math.round(style.feedbackDuration * 1.4)) : 0
    readonly property int settleDuration: style._fp?.settleDuration ?? 240
    readonly property int feedbackEasing: Easing.OutCubic

    function pillRadius(height: real): int { return style.isAnsi ? 0 : Math.round(height / 2) }
    function compactRadius(px: real): int { return style.isAnsi ? 0 : Math.round(px * style.density) }
    function say(text: string): string {
        if (!style.isAnsi) return text
        if (style.ansiCase === "upper") return text.toUpperCase()
        if (style.ansiCase === "lower") return text.toLowerCase()
        return text
    }
    function pressScale(target: real): real { return style.motionEnabled && !style.isAnsi ? target : 1.0 }
    function weight(w: int): int { return FamilyStyle.weight(w) }
    function tintFill(c: color): color { return FamilyStyle.tintFill(c) }
    function tintFillHover(c: color): color { return FamilyStyle.tintFillHover(c) }
}
