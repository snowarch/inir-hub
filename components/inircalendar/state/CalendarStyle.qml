pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

// Adaptive design tokens for iNiRCalendar across NiHiL, iRiS, Material (ii), and Waffle.
Singleton {
    id: tok

    readonly property string family: Plugins.active
    readonly property bool isIris: tok.family === "iris"
    readonly property bool isNihil: tok.family === "nihil"
    readonly property bool isWaffle: tok.family === "waffle"
    readonly property var irisPalette: (tok.isIris && FamilyStyle.p && FamilyStyle.p.surface !== undefined) ? FamilyStyle.p : null

    function pickColor(irisVal: color, nihilVal: color, baseVal: color): color {
        if (tok.irisPalette) return irisVal
        if (tok.isNihil) return nihilVal
        return baseVal
    }

    function pickInt(irisVal: int, nihilVal: int, baseVal: int): int {
        if (tok.irisPalette) return irisVal
        if (tok.isNihil) return nihilVal
        return baseVal
    }

    function pickFont(irisVal: string, nihilVal: string, baseVal: string): string {
        if (tok.irisPalette) return irisVal
        if (tok.isNihil) return nihilVal
        return baseVal
    }

    readonly property real baseDensity: tok.irisPalette ? tok.irisPalette.density : (tok.isNihil ? FamilyStyle.typeScale : 1.0)
    readonly property real density: tok.baseDensity
    readonly property bool motionEnabled: FamilyStyle.motionEnabled

    // Surfaces & borders
    readonly property color surface: tok.pickColor(tok.irisPalette?.surface ?? Appearance.colors.colLayer2Base, FamilyStyle.bodySurface, Appearance.colors.colLayer2Base)
    readonly property bool dark: tok.irisPalette ? !(tok.irisPalette.light ?? false) : (tok.isNihil ? !FamilyStyle.light : Qt.color(tok.surface).hslLightness < 0.5)
    readonly property color fill: tok.pickColor(tok.irisPalette?.fill ?? Appearance.colors.colLayer1Base, FamilyStyle.fill, Appearance.colors.colLayer1Base)
    readonly property color formPlate: tok.pickColor(tok.irisPalette?.formPlate ?? Appearance.colors.colLayer3Base, FamilyStyle.fill, Appearance.colors.colLayer3Base)
    readonly property color fillHover: tok.pickColor(tok.irisPalette?.fillHover ?? Appearance.colors.colLayer3Hover, FamilyStyle.fillHover, Appearance.colors.colLayer3Hover)
    readonly property color fillActive: tok.pickColor(tok.irisPalette?.fillActive ?? Appearance.colors.colLayer3Active, FamilyStyle.fillActive, Appearance.colors.colLayer3Active)
    readonly property color fillQuiet: FamilyStyle.fillQuiet
    readonly property color plateEdge: tok.pickColor(tok.irisPalette?.plateEdge ?? Appearance.colors.colLayer0Border, FamilyStyle.border, Appearance.colors.colLayer0Border)
    readonly property color hairline: tok.pickColor(tok.irisPalette?.hairline ?? Appearance.colors.colOutlineVariant, FamilyStyle.border, Appearance.colors.colOutlineVariant)
    readonly property color border: tok.pickColor(tok.irisPalette?.border ?? Appearance.colors.colOutlineVariant, FamilyStyle.hairlineStrong, Appearance.colors.colOutlineVariant)

    // Ink & semantic colors
    readonly property color text: tok.pickColor(tok.irisPalette?.text ?? Appearance.colors.colOnLayer2, FamilyStyle.text, Appearance.colors.colOnLayer2)
    readonly property color subtext: tok.pickColor(tok.irisPalette?.subtext ?? Appearance.colors.colSubtext, FamilyStyle.subtext, Appearance.colors.colSubtext)
    readonly property color muted: tok.irisPalette?.muted ?? FamilyStyle.textTertiary
    readonly property color accent: tok.pickColor(tok.irisPalette?.accent ?? Appearance.colors.colPrimary, FamilyStyle.accent, Appearance.colors.colPrimary)
    readonly property color accentFill: tok.pickColor(tok.irisPalette?.accentFill ?? Appearance.colors.colPrimary, FamilyStyle.accent, Appearance.colors.colPrimary)
    readonly property color accentHover: tok.pickColor(
        tok.irisPalette?.accentHover ?? Appearance.colors.colPrimaryHover,
        ColorUtils.mix(FamilyStyle.accent, FamilyStyle.inkOnAccent, 0.86),
        Appearance.colors.colPrimaryHover
    )
    readonly property color inkOnAccentFill: tok.pickColor(tok.irisPalette?.inkOnAccentFill ?? Appearance.colors.colOnPrimary, FamilyStyle.inkOnAccent, Appearance.colors.colOnPrimary)
    readonly property color success: tok.pickColor(tok.irisPalette?.success ?? Appearance.colors.colSuccess, FamilyStyle.success, Appearance.colors.colSuccess)
    readonly property color warning: tok.pickColor(
        tok.irisPalette?.warning ?? tok.irisPalette?.accent ?? Appearance.colors.colPrimary,
        FamilyStyle.warning ?? FamilyStyle.accent,
        Appearance.colors.colTertiary ?? Appearance.colors.colPrimary
    )
    readonly property color danger: tok.pickColor(tok.irisPalette?.danger ?? Appearance.colors.colError, FamilyStyle.danger, Appearance.colors.colError)

    // Typography
    readonly property string fontMain: tok.pickFont(tok.irisPalette?.fontRead ?? Appearance.font.family.main, FamilyStyle.fontMain, Appearance.font.family.main)
    readonly property string fontTitle: tok.pickFont(tok.irisPalette?.fontTitle ?? Appearance.font.family.title, FamilyStyle.fontTitle, Appearance.font.family.title)
    readonly property string fontNumbers: tok.pickFont(tok.irisPalette?.fontNumbers ?? Appearance.font.family.numbers, FamilyStyle.fontNumbers, Appearance.font.family.numbers)
    readonly property string fontMono: tok.irisPalette?.fontMono ?? Appearance.font.family.monospace
    readonly property string fontLabel: tok.pickFont(tok.irisPalette?.fontLabel ?? Appearance.font.family.main, FamilyStyle.fontMain, Appearance.font.family.main)

    readonly property int typeHeadline: Math.max(13, tok.pickInt(tok.irisPalette ? tok.irisPalette.typeHeadline : 16, FamilyStyle.typeTitle, Math.round(16 * FamilyStyle.typeScale)))
    readonly property int typeBody: Math.max(11, tok.pickInt(tok.irisPalette ? tok.irisPalette.typeBody : 14, FamilyStyle.typeLabel, Math.round(14 * FamilyStyle.typeScale)))
    readonly property int typeLabel: Math.max(11, tok.pickInt(tok.irisPalette ? tok.irisPalette.typeLabel : 13, FamilyStyle.typeLabel, Math.round(13 * FamilyStyle.typeScale)))
    readonly property int typeMeta: Math.max(10, tok.pickInt(tok.irisPalette ? tok.irisPalette.typeMeta : 12, FamilyStyle.typeMeta, Math.round(12 * FamilyStyle.typeScale)))
    readonly property int typeCaption: Math.max(9, tok.pickInt(tok.irisPalette ? tok.irisPalette.typeCaption : 11, FamilyStyle.typeFootnote, Math.round(11 * FamilyStyle.typeScale)))

    // Radii
    readonly property int radiusPanel: tok.pickInt(tok.irisPalette ? tok.irisPalette.radiusPanel : 16, FamilyStyle.radiusCard, tok.isWaffle ? Appearance.rounding.normal : Appearance.rounding.large)
    readonly property int radiusCard: tok.pickInt(tok.irisPalette ? tok.irisPalette.radiusCard : 14, FamilyStyle.radiusCard, Appearance.rounding.normal)
    readonly property int radiusTile: tok.pickInt(tok.irisPalette ? tok.irisPalette.radiusTile : 10, FamilyStyle.radiusTile, Appearance.rounding.small)
    readonly property int radiusRow: tok.pickInt(tok.irisPalette ? tok.irisPalette.radiusRow : 8, FamilyStyle.radiusRow, Appearance.rounding.verysmall)
    readonly property int radiusButton: tok.pickInt(tok.irisPalette ? tok.irisPalette.radiusSmall : 8, FamilyStyle.radiusTile, Appearance.rounding.small)

    // Motion
    readonly property int feedbackDuration: FamilyStyle.feedbackDuration
    readonly property int revealDuration: tok.motionEnabled ? Math.max(140, Math.round(FamilyStyle.feedbackDuration * 1.4)) : 0
    readonly property int settleDuration: tok.irisPalette && tok.irisPalette.settleDuration !== undefined ? tok.irisPalette.settleDuration : 240
    readonly property int feedbackEasing: Easing.OutCubic

    function pressScale(target: real): real { return tok.motionEnabled ? target : 1.0 }
    function weight(w: int): int { return FamilyStyle.weight(w) }
    function tintFill(c: color): color { return FamilyStyle.tintFill(c) }
    function tintFillHover(c: color): color { return FamilyStyle.tintFillHover(c) }

    function resolveEventColor(hexStr: string): color {
        if (hexStr && hexStr.length >= 4) return Qt.color(hexStr)
        return tok.accent
    }

    function eventInk(bg: color): color {
        return Qt.color(bg).hslLightness > 0.62 ? tok.text : tok.inkOnAccentFill
    }
}
