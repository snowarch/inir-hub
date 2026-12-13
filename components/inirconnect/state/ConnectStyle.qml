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
    readonly property var _c: Appearance.colors
    readonly property var _f: FamilyStyle
    readonly property var _iris: (root.isIris && FamilyStyle.p && FamilyStyle.p.identity !== undefined) ? FamilyStyle.p : null
    readonly property real _scale: FamilyStyle.typeScale

    property real userScale: 1.0
    readonly property real baseDensity: root._iris ? root._iris.density : root.isNihil ? root._f.typeScale : 1.0
    readonly property real density: root.baseDensity * root.userScale
    readonly property bool motionEnabled: FamilyStyle.motionEnabled

    // Surfaces & plates
    readonly property color surface: root._iris ? root._iris.surface : root.isNihil ? root._f.bodySurface : root._c.colLayer2Base
    readonly property bool dark: root._iris ? !root._iris.light : root.isNihil ? !root._f.light : Qt.color(root.surface).hslLightness < 0.5
    readonly property color fill: root._iris ? root._iris.fill : root.isNihil ? root._f.fill : root._c.colLayer1Base
    readonly property color formPlate: root._iris ? root._iris.formPlate : root.isNihil ? root._f.fill : root._c.colLayer3Base
    readonly property color fillHover: root._iris ? root._iris.fillHover : root.isNihil ? root._f.fillHover : root._c.colLayer3Hover
    readonly property color fillActive: root._iris ? root._iris.fillActive : root.isNihil ? root._f.fillActive : root._c.colLayer3Active
    readonly property color fillQuiet: FamilyStyle.fillQuiet
    readonly property color plateEdge: root._iris ? root._iris.plateEdge : root.isNihil ? root._f.border : root._c.colLayer0Border
    readonly property color hairline: root._iris ? root._iris.hairline : root.isNihil ? root._f.border : root._c.colOutlineVariant
    readonly property color border: root._iris ? root._iris.border : root.isNihil ? root._f.hairlineStrong : root._c.colOutlineVariant

    // Ink / text
    readonly property color text: root._iris ? root._iris.text : root.isNihil ? root._f.text : root._c.colOnLayer2
    readonly property color subtext: root._iris ? root._iris.subtext : root.isNihil ? root._f.subtext : root._c.colSubtext
    readonly property color muted: root._iris ? root._iris.muted : FamilyStyle.textTertiary

    // Accents & semantic
    readonly property color accent: root._iris ? root._iris.accent : root.isNihil ? root._f.accent : root._c.colPrimary
    readonly property color accentFill: root._iris ? root._iris.accentFill : root.isNihil ? root._f.accent : root._c.colPrimary
    readonly property color accentHover: root._iris
        ? root._iris.accentHover
        : root.isNihil
            ? ColorUtils.mix(root._f.accent, root._f.inkOnAccent, 0.86)
            : root._c.colPrimaryHover
    readonly property color secondaryAccent: root._iris ? root._iris.secondaryAccent : root.isNihil ? root._f.accent : root._c.colSecondary
    readonly property color inkOnAccentFill: root._iris ? root._iris.inkOnAccentFill : root.isNihil ? root._f.inkOnAccent : root._c.colOnPrimary
    readonly property color success: root._iris ? root._iris.success : root.isNihil ? root._f.success : root._c.colSuccess
    readonly property color danger: root._iris ? root._iris.danger : root.isNihil ? root._f.danger : root._c.colError
    readonly property color gray: root._iris ? (root._iris.identity?.gray ?? root._c.colOutline) : root.isNihil ? root._f.textSecondary : root._c.colOutline
    readonly property color green: root._iris ? (root._iris.identity?.green ?? root._c.colSuccess) : root.isNihil ? root._f.success : root._c.colSuccess
    readonly property color red: root._iris ? (root._iris.identity?.red ?? root._c.colError) : root.isNihil ? root._f.danger : root._c.colError

    // Typography
    readonly property string fontMain: root._iris ? root._iris.fontRead : root.isNihil ? root._f.fontMain : Appearance.font.family.main
    readonly property string fontTitle: root._iris ? root._iris.fontTitle : root.isNihil ? root._f.fontTitle : Appearance.font.family.title
    readonly property string fontNumbers: root._iris ? root._iris.fontNumbers : root.isNihil ? root._f.fontNumbers : Appearance.font.family.numbers
    readonly property string fontMono: root._iris ? root._iris.fontMono : Appearance.font.family.monospace
    readonly property string fontLabel: root._iris ? root._iris.fontLabel : root.isNihil ? root._f.fontMain : Appearance.font.family.main
    readonly property int typeHeadline: Math.max(12, Math.round((root._iris ? root._iris.typeHeadline : root.isNihil ? root._f.typeTitle : Math.round(15 * root._scale)) * root.userScale))
    readonly property int typeBody: Math.max(11, Math.round((root._iris ? root._iris.typeBody : root.isNihil ? root._f.typeLabel : Math.round(14 * root._scale)) * root.userScale))
    readonly property int typeLabel: Math.max(11, Math.round((root._iris ? root._iris.typeLabel : root.isNihil ? root._f.typeLabel : Math.round(14 * root._scale)) * root.userScale))
    readonly property int typeMeta: Math.max(10, Math.round((root._iris ? root._iris.typeMeta : root.isNihil ? root._f.typeMeta : Math.round(12 * root._scale)) * root.userScale))
    readonly property int typeCaption: Math.max(9, Math.round((root._iris ? root._iris.typeCaption : root.isNihil ? root._f.typeFootnote : Math.round(11 * root._scale)) * root.userScale))

    // Radii
    readonly property int radiusCard: root._iris ? root._iris.radiusCard : root.isNihil ? root._f.radiusCard : Appearance.rounding.normal
    readonly property int radiusTile: root._iris ? root._iris.radiusTile : root.isNihil ? root._f.radiusTile : Appearance.rounding.small
    readonly property int radiusRow: root._iris ? root._iris.radiusRow : root.isNihil ? root._f.radiusRow : Appearance.rounding.verysmall
    readonly property int radiusButton: root._iris ? root._iris.radiusSmall : root.isNihil ? root._f.radiusTile : Appearance.rounding.small

    // Motion
    readonly property int revealDuration: FamilyStyle.revealDuration
    readonly property int feedbackDuration: FamilyStyle.feedbackDuration
    readonly property int morphDuration: FamilyStyle.morphDuration
    readonly property var morphCurve: FamilyStyle.morphCurve
    readonly property int feedbackEasing: FamilyStyle.feedbackEasing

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
