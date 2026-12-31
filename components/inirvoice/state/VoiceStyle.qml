pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

// Palette, type scale, radii, and motion bridge for iNiRVoice across all five iNiR shell families.
Singleton {
    id: theme

    readonly property string family: Plugins.active || "ii"
    readonly property bool isIris: family === "iris"
    readonly property bool isNihil: family === "nihil"
    readonly property bool isAnsi: family === "ansi"
    readonly property bool isWaffle: family === "waffle"
    readonly property bool isMaterial: !isIris && !isNihil && !isAnsi && !isWaffle

    readonly property var irisPack: (isIris && FamilyStyle.p && FamilyStyle.p.surface !== undefined) ? FamilyStyle.p : null
    readonly property bool delegated: isIris || isNihil || isAnsi || (FamilyStyle.p !== null && !isWaffle && family !== "ii")
    readonly property real scale: FamilyStyle.typeScale ?? 1.0
    readonly property real density: irisPack ? (irisPack.density ?? 1.0) : (delegated ? scale : 1.0)
    readonly property bool motionEnabled: FamilyStyle.motionEnabled ?? true
    readonly property bool dark: delegated
        ? !(irisPack ? (irisPack.light ?? false) : (FamilyStyle.light ?? false))
        : Qt.color(surface).hslLightness < 0.5

    // Layered surfaces
    readonly property color surface: irisPack?.surface ?? (isAnsi ? FamilyStyle.surface : (delegated ? FamilyStyle.bodySurface : Appearance.colors.colLayer2Base))
    readonly property color bodySurface: irisPack?.surface ?? (delegated ? FamilyStyle.bodySurface : Appearance.colors.colLayer2Base)
    readonly property color fill: delegated ? FamilyStyle.fill : Appearance.colors.colLayer1Base
    readonly property color formPlate: irisPack?.formPlate ?? (delegated ? FamilyStyle.fill : Appearance.colors.colLayer3Base)
    readonly property color fillHover: delegated ? FamilyStyle.fillHover : Appearance.colors.colLayer3Hover
    readonly property color fillActive: delegated ? FamilyStyle.fillActive : Appearance.colors.colLayer3Active
    readonly property color fillQuiet: FamilyStyle.fillQuiet
    readonly property color plateEdge: irisPack?.plateEdge ?? (delegated ? FamilyStyle.border : Appearance.colors.colLayer0Border)
    readonly property color hairline: irisPack?.hairline ?? (delegated ? FamilyStyle.border : Appearance.colors.colOutlineVariant)
    readonly property color border: irisPack?.border ?? (isAnsi ? FamilyStyle.border : (delegated ? FamilyStyle.hairlineStrong : Appearance.colors.colOutlineVariant))

    // Foreground & semantic accents
    readonly property color text: delegated ? FamilyStyle.text : Appearance.colors.colOnLayer2
    readonly property color subtext: delegated ? FamilyStyle.subtext : Appearance.colors.colSubtext
    readonly property color muted: irisPack?.muted ?? FamilyStyle.textTertiary
    readonly property color accent: delegated ? FamilyStyle.accent : Appearance.colors.colPrimary
    readonly property color accentFill: irisPack?.accentFill ?? accent
    readonly property color accentHover: irisPack?.accentHover ?? (delegated ? ColorUtils.mix(FamilyStyle.accent, FamilyStyle.inkOnAccent, 0.86) : Appearance.colors.colPrimaryHover)
    readonly property color inkOnAccentFill: irisPack?.inkOnAccentFill ?? (delegated ? FamilyStyle.inkOnAccent : Appearance.colors.colOnPrimary)
    readonly property color inkOnAccent: inkOnAccentFill
    readonly property color success: delegated ? FamilyStyle.success : Appearance.colors.colSuccess
    readonly property color warning: irisPack?.warning ?? (isAnsi ? FamilyStyle.secondaryAccent : (delegated ? FamilyStyle.accent : (Appearance.colors.colTertiary ?? Appearance.colors.colPrimary)))
    readonly property color danger: delegated ? FamilyStyle.danger : Appearance.colors.colError

    // Fonts & responsive type tokens
    readonly property string fontMain: irisPack?.fontRead ?? FamilyStyle.fontMain
    readonly property string fontTitle: FamilyStyle.fontTitle
    readonly property string fontMono: irisPack?.fontMono ?? (isAnsi ? FamilyStyle.fontMain : Appearance.font.family.monospace)

    readonly property int typeHeadline: Math.max(12, irisPack?.typeHeadline ?? (delegated ? (FamilyStyle.typeTitle ?? 15) : Appearance.font.pixelSize.normal))
    readonly property int typeBody: Math.max(11, irisPack?.typeBody ?? (delegated ? (FamilyStyle.typeLabel ?? 14) : Appearance.font.pixelSize.small))
    readonly property int typeLabel: Math.max(11, irisPack?.typeLabel ?? (delegated ? (FamilyStyle.typeLabel ?? 13) : Appearance.font.pixelSize.small))
    readonly property int typeMeta: Math.max(10, irisPack?.typeMeta ?? (delegated ? (FamilyStyle.typeMeta ?? 12) : Appearance.font.pixelSize.smaller))
    readonly property int typeCaption: Math.max(9, irisPack?.typeCaption ?? (delegated ? (FamilyStyle.typeFootnote ?? 11) : Appearance.font.pixelSize.smallest))
    readonly property int typeMicro: Math.max(9, typeCaption - 1)

    // Corner radii
    readonly property int radiusPanel: irisPack?.radiusPanel ?? (isAnsi ? 0 : (isNihil ? (FamilyStyle.radiusCard ?? 14) : (isWaffle ? Appearance.rounding.normal : Appearance.rounding.large)))
    readonly property int radiusCard: isAnsi ? 0 : (delegated ? (FamilyStyle.radiusCard ?? 12) : Appearance.rounding.normal)
    readonly property int radiusTile: isAnsi ? 0 : (delegated ? (FamilyStyle.radiusTile ?? 8) : Appearance.rounding.small)
    readonly property int radiusRow: isAnsi ? 0 : (delegated ? (FamilyStyle.radiusRow ?? 6) : Appearance.rounding.verysmall)
    readonly property int radiusButton: isAnsi ? 0 : (irisPack?.radiusSmall ?? (delegated ? (FamilyStyle.radiusTile ?? 8) : Appearance.rounding.small))

    // Timing helpers
    readonly property int feedbackDuration: FamilyStyle.feedbackDuration ?? 100
    readonly property int revealDuration: motionEnabled ? Math.max(140, Math.round(feedbackDuration * 1.4)) : 0
    readonly property int settleDuration: irisPack?.settleDuration ?? 240
    readonly property int feedbackEasing: Easing.OutCubic

    function pillRadius(h: real): int { return isAnsi ? 0 : Math.round(h / 2) }
    function weight(w: int): int { return FamilyStyle.weight(w) }
    function tintFill(c: color): color { return FamilyStyle.tintFill(c) }
    function tintFillHover(c: color): color { return FamilyStyle.tintFillHover(c) }

    function say(str: string): string {
        if (!isAnsi) return str
        const mode = String(Config.options?.ansi?.look?.letterCase ?? "lower")
        return mode === "upper" ? str.toUpperCase() : (mode === "lower" ? str.toLowerCase() : str)
    }
}
