pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

Singleton {
    id: root

    readonly property bool isIris: Plugins.active === "iris"
    readonly property bool isNihil: Plugins.active === "nihil"
    readonly property bool isAnsi: Plugins.active === "ansi"
    readonly property var _c: Appearance.colors
    readonly property var _f: FamilyStyle
    readonly property var _iris: (root.isIris && FamilyStyle.p && FamilyStyle.p.identity !== undefined) ? FamilyStyle.p : null
    readonly property bool _usesFamilyStyle: root.isNihil || root.isAnsi
        || (root._f.p !== null && !root.isIris && Plugins.active !== "ii" && Plugins.active !== "waffle")
    readonly property real _scale: FamilyStyle.typeScale
    readonly property string ansiCase: String(Config.options?.ansi?.look?.letterCase ?? "lower")

    property real userScale: 1.0
    readonly property real baseDensity: root._iris ? root._iris.density : root._usesFamilyStyle ? root._f.typeScale : 1.0
    readonly property real density: root.baseDensity * root.userScale
    readonly property bool motionEnabled: FamilyStyle.motionEnabled

    // Surfaces & plates
    readonly property color surface: root._iris
        ? root._iris.surface
        : root.isAnsi
            ? root._f.surface
            : root._usesFamilyStyle
                ? root._f.bodySurface
                : root._c.colLayer2Base
    readonly property color bodySurface: root._iris
        ? root._iris.surface
        : root._usesFamilyStyle
            ? root._f.bodySurface
            : root._c.colLayer2Base
    readonly property bool dark: root._iris ? !root._iris.light : root._usesFamilyStyle ? !root._f.light : Qt.color(root.surface).hslLightness < 0.5
    readonly property color fill: root._iris ? root._iris.fill : root._usesFamilyStyle ? root._f.fill : root._c.colLayer1Base
    readonly property color formPlate: root._iris ? root._iris.formPlate : root._usesFamilyStyle ? root._f.fill : root._c.colLayer3Base
    readonly property color fillHover: root._iris ? root._iris.fillHover : root._usesFamilyStyle ? root._f.fillHover : root._c.colLayer3Hover
    readonly property color fillActive: root._iris ? root._iris.fillActive : root._usesFamilyStyle ? root._f.fillActive : root._c.colLayer3Active
    readonly property color fillQuiet: FamilyStyle.fillQuiet
    readonly property color plateEdge: root._iris ? root._iris.plateEdge : root._usesFamilyStyle ? root._f.border : root._c.colLayer0Border
    readonly property color hairline: root._iris ? root._iris.hairline : root._usesFamilyStyle ? root._f.border : root._c.colOutlineVariant
    readonly property color border: root._iris
        ? root._iris.border
        : root.isAnsi
            ? root._f.border
            : root._usesFamilyStyle
                ? root._f.hairlineStrong
                : root._c.colOutlineVariant

    // Ink / text
    readonly property color text: root._iris ? root._iris.text : root._usesFamilyStyle ? root._f.text : root._c.colOnLayer2
    readonly property color subtext: root._iris ? root._iris.subtext : root._usesFamilyStyle ? root._f.subtext : root._c.colSubtext
    readonly property color muted: root._iris ? root._iris.muted : FamilyStyle.textTertiary

    // Accents & semantic
    readonly property color accent: root._iris ? root._iris.accent : root._usesFamilyStyle ? root._f.accent : root._c.colPrimary
    readonly property color accentFill: root._iris ? root._iris.accentFill : root._usesFamilyStyle ? root._f.accent : root._c.colPrimary
    readonly property color accentHover: root._iris
        ? root._iris.accentHover
        : root._usesFamilyStyle
            ? ColorUtils.mix(root._f.accent, root._f.inkOnAccent, 0.86)
            : root._c.colPrimaryHover
    readonly property color secondaryAccent: root._iris
        ? root._iris.secondaryAccent
        : root.isAnsi
            ? root._f.secondaryAccent
            : root._usesFamilyStyle
                ? root._f.accent
                : root._c.colSecondary
    readonly property color inkOnAccentFill: root._iris ? root._iris.inkOnAccentFill : root._usesFamilyStyle ? root._f.inkOnAccent : root._c.colOnPrimary
    readonly property color success: root._iris ? root._iris.success : root._usesFamilyStyle ? root._f.success : root._c.colSuccess
    readonly property color danger: root._iris ? root._iris.danger : root._usesFamilyStyle ? root._f.danger : root._c.colError
    readonly property color gray: root._iris ? (root._iris.identity?.gray ?? root._c.colOutline) : root._usesFamilyStyle ? root._f.textSecondary : root._c.colOutline
    readonly property color green: root._iris ? (root._iris.identity?.green ?? root._c.colSuccess) : root._usesFamilyStyle ? root._f.success : root._c.colSuccess
    readonly property color red: root._iris ? (root._iris.identity?.red ?? root._c.colError) : root._usesFamilyStyle ? root._f.danger : root._c.colError

    // Typography
    readonly property string fontMain: root._iris ? root._iris.fontRead : root._usesFamilyStyle ? root._f.fontMain : Appearance.font.family.main
    readonly property string fontTitle: root._iris ? root._iris.fontTitle : root._usesFamilyStyle ? root._f.fontTitle : Appearance.font.family.title
    readonly property string fontNumbers: root._iris ? root._iris.fontNumbers : root._usesFamilyStyle ? root._f.fontNumbers : Appearance.font.family.numbers
    readonly property string fontMono: root._iris ? root._iris.fontMono : root.isAnsi ? root._f.fontMain : Appearance.font.family.monospace
    readonly property string fontLabel: root._iris ? root._iris.fontLabel : root._usesFamilyStyle ? root._f.fontMain : Appearance.font.family.main
    readonly property int typeHeadline: Math.max(12, Math.round((root._iris ? root._iris.typeHeadline : root._usesFamilyStyle ? root._f.typeTitle : Math.round(15 * root._scale)) * root.userScale))
    readonly property int typeBody: Math.max(11, Math.round((root._iris ? root._iris.typeBody : root._usesFamilyStyle ? root._f.typeLabel : Math.round(14 * root._scale)) * root.userScale))
    readonly property int typeLabel: Math.max(11, Math.round((root._iris ? root._iris.typeLabel : root._usesFamilyStyle ? root._f.typeLabel : Math.round(14 * root._scale)) * root.userScale))
    readonly property int typeMeta: Math.max(10, Math.round((root._iris ? root._iris.typeMeta : root._usesFamilyStyle ? root._f.typeMeta : Math.round(12 * root._scale)) * root.userScale))
    readonly property int typeCaption: Math.max(9, Math.round((root._iris ? root._iris.typeCaption : root._usesFamilyStyle ? root._f.typeFootnote : Math.round(11 * root._scale)) * root.userScale))

    // Radii
    readonly property int radiusPanel: root._iris ? (root._iris.radiusPanel ?? root._iris.radiusCard) : root._usesFamilyStyle ? root._f.radiusPanel : Appearance.rounding.large
    readonly property int radiusCard: root._iris ? root._iris.radiusCard : root._usesFamilyStyle ? root._f.radiusCard : Appearance.rounding.normal
    readonly property int radiusTile: root._iris ? root._iris.radiusTile : root._usesFamilyStyle ? root._f.radiusTile : Appearance.rounding.small
    readonly property int radiusRow: root._iris ? root._iris.radiusRow : root._usesFamilyStyle ? root._f.radiusRow : Appearance.rounding.verysmall
    readonly property int radiusButton: root._iris ? root._iris.radiusSmall : root._usesFamilyStyle ? root._f.radiusTile : Appearance.rounding.small

    // Motion
    readonly property int revealDuration: FamilyStyle.revealDuration
    readonly property int feedbackDuration: FamilyStyle.feedbackDuration
    readonly property int morphDuration: FamilyStyle.morphDuration
    readonly property var morphCurve: FamilyStyle.morphCurve
    readonly property int feedbackEasing: FamilyStyle.feedbackEasing

    function pillRadius(height: real): int {
        return root.isAnsi ? 0 : Math.round(height / 2)
    }

    function compactRadius(px: real): int {
        return root.isAnsi ? 0 : Math.round(px * root.density)
    }

    function say(text: string): string {
        if (!root.isAnsi) return text
        if (root.ansiCase === "upper") return text.toUpperCase()
        if (root.ansiCase === "lower") return text.toLowerCase()
        return text
    }

    function weight(base: int): int {
        return FamilyStyle.weight(base)
    }

    function tintFill(tint: color): color {
        return FamilyStyle.tintFill(tint)
    }

    function tintFillHover(tint: color): color {
        return FamilyStyle.tintFillHover(tint)
    }

    function pressScale(base: real): real {
        return FamilyStyle.pressScale(base)
    }
}
