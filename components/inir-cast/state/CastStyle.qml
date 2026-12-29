pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common

// Universal style bridge backed by FamilyStyle with safe fallbacks to Appearance
// so every family (Material, iRiS, NiHiL, Waffle, ANSi, SiLKNiR, aRaWaTo) renders legibly.
Singleton {
    id: root

    readonly property var _c: Appearance.colors
    readonly property var _f: FamilyStyle
    readonly property real _fontScale: (Appearance.fontSizeScale && Appearance.fontSizeScale > 0) ? Appearance.fontSizeScale : 1.0

    readonly property bool isIris: Plugins.active === "iris"
    readonly property bool isNihil: Plugins.active === "nihil"
    readonly property bool isAnsi: Plugins.active === "ansi"
    readonly property real shapeScale: root._f.shapeScale !== undefined ? root._f.shapeScale : 1.0
    readonly property bool sharpGeometry: root.isAnsi || root.shapeScale <= 0
    readonly property bool dark: root._f.light !== undefined ? !root._f.light : Boolean(Appearance.m3colors?.darkmode ?? true)
    readonly property real density: (root._f.density && root._f.density > 0) ? root._f.density : 1.0
    readonly property bool motionEnabled: root._f.motionEnabled !== undefined ? root._f.motionEnabled : Boolean(Appearance.animationsEnabled)
    readonly property int tileBorderWidth: root.sharpGeometry ? 1 : Math.max(1, Math.round(2 * root.density))

    // Surfaces & plates
    readonly property color surface: root._f.surface ?? root._c.colLayer0
    readonly property color surfaceHigh: root._f.surfaceHigh ?? root._c.colLayer2
    readonly property color fill: root._f.fill ?? root._c.colLayer1
    readonly property color formPlate: root._f.raised ?? root._c.colLayer2
    readonly property color fillHover: root._f.fillHover ?? root._c.colLayer1Hover
    readonly property color fillActive: root._f.fillActive ?? root._c.colLayer1Active
    readonly property color fillQuiet: root._f.fillQuiet ?? root._c.colLayer1
    readonly property color border: root._f.border ?? root._c.colOutlineVariant
    readonly property color hairlineStrong: root._f.hairlineStrong ?? root._c.colOutline
    readonly property color scrim: root._f.scrim ?? root._c.colScrim

    // Ink & semantic accents
    readonly property color text: root._f.text ?? root._c.colOnLayer0
    readonly property color textStrong: root._f.textStrong ?? root._c.colOnLayer0
    readonly property color textSecondary: root._f.textSecondary ?? root._c.colSubtext
    readonly property color subtext: root._f.subtext ?? root._c.colSubtext
    readonly property color muted: root._f.textTertiary ?? root._c.colSubtext
    readonly property color accent: root._f.accent ?? root._c.colPrimary
    readonly property color secondaryAccent: root._f.secondaryAccent ?? root._c.colSecondary
    readonly property color inkOnAccent: root._f.inkOnAccent ?? root._c.colOnPrimary
    readonly property color success: root._f.success ?? root._c.colSuccess
    readonly property color danger: root._f.danger ?? root._c.colError

    // Typography with non-zero safety clamps
    readonly property string fontMain: (root._f.fontMain && root._f.fontMain.length > 0) ? root._f.fontMain : Appearance.font.family.main
    readonly property string fontTitle: (root._f.fontTitle && root._f.fontTitle.length > 0) ? root._f.fontTitle : Appearance.font.family.title
    readonly property string fontNumbers: (root._f.fontNumbers && root._f.fontNumbers.length > 0) ? root._f.fontNumbers : Appearance.font.family.numbers
    readonly property int typeTitle: (root._f.typeTitle && root._f.typeTitle >= 12) ? root._f.typeTitle : Math.round(17 * root._fontScale)
    readonly property int typeBody: (root._f.typeLabel && root._f.typeLabel >= 10) ? root._f.typeLabel : Math.round(14 * root._fontScale)
    readonly property int typeLabel: root.typeBody
    readonly property int typeMeta: (root._f.typeMeta && root._f.typeMeta >= 9) ? root._f.typeMeta : Math.round(12 * root._fontScale)
    readonly property int typeFootnote: (root._f.typeFootnote && root._f.typeFootnote >= 9) ? root._f.typeFootnote : Math.round(11 * root._fontScale)

    // Radii
    readonly property int radiusSheet: root._f.radiusSheet ?? Appearance.rounding.verylarge
    readonly property int radiusCard: root._f.radiusCard ?? Appearance.rounding.normal
    readonly property int radiusTile: root._f.radiusTile ?? Appearance.rounding.normal
    readonly property int radiusRow: root._f.radiusRow ?? Appearance.rounding.small
    readonly property int radiusChip: root._f.radiusChip ?? Appearance.rounding.verysmall

    // Motion
    readonly property int revealDuration: root._f.revealDuration ?? 140
    readonly property int feedbackDuration: root._f.feedbackDuration ?? 100
    readonly property int morphDuration: root._f.morphDuration ?? 320
    readonly property int emergeDuration: root._f.emergeDuration ?? 280
    readonly property int recedeDuration: root._f.recedeDuration ?? 180
    readonly property var morphCurve: root._f.morphCurve ?? Appearance.animationCurves.expressiveDefaultSpatial
    readonly property var emergeCurve: root._f.emergeCurve ?? Appearance.animationCurves.emphasizedLastHalf
    readonly property var recedeCurve: root._f.recedeCurve ?? Appearance.animationCurves.emphasizedFirstHalf
    readonly property int feedbackEasing: root._f.feedbackEasing ?? Easing.OutCubic

    function duration(ms: int): int { return root._f.duration ? root._f.duration(ms) : ms }
    function weight(base: int): int { return root._f.weight ? root._f.weight(base) : base }
    function tintFill(tint: color): color { return root._f.tintFill ? root._f.tintFill(tint) : tint }
    function tintFillHover(tint: color): color { return root._f.tintFillHover ? root._f.tintFillHover(tint) : tint }
    function tintBorder(tint: color): color { return root._f.tintBorder ? root._f.tintBorder(tint) : tint }
    function pressScale(base: real): real { return root.sharpGeometry ? 1.0 : (root._f.pressScale ? root._f.pressScale(base) : base) }
    function pillRadius(height: real): int { return root.sharpGeometry ? 0 : Math.round(height / 2) }
    function iconRadius(base: real): int { return root.sharpGeometry ? 0 : Math.round(base) }
}
