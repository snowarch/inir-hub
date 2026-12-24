pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common.glyph
import qs.modules.iris.style

// The one drawing of a place, by the hand of the Design worn: iRiS lights its glyph (LitGlyph), Album prints it in one ink
// (IrisInk). The host says what it is and which side of the glass it is on, and never which hand draws it.
Item {
    id: root
    property string glyph: ""
    property Component art: null
    property bool paper: IrisStyle.light
    property color ground: "transparent"
    property color tint: IrisStyle.accent
    property color warmth: IrisStyle.secondaryAccent
    property color pale: IrisStyle.oklch(0.9, Math.min(0.065, IrisStyle.oklchOf(IrisStyle.wallpaperTone)[1]), IrisStyle.oklchHue(IrisStyle.wallpaperTone))
    // Album's ink: the page's own, or the other page's where the drawing stands on the opposite ground.
    property color ink: root.paper === IrisTone.light ? IrisTone.ink : IrisTone.turned.ink
    property string surface: "lights"
    property point centre: Qt.point(0.5, 0.5)
    property real reach: 0.86
    property real radius: 0
    property real apart: 0.72
    property real turn: 0
    property real seed: 0.3
    property real way: -28
    // It runs off its card on the side of `way`: Album lets that side go out of focus.
    property bool leaves: false
    property real calmLeft: 0
    property real calmTop: 0
    property real calmFoot: 0
    property bool interactive: true
    property bool responsive: true
    // Album: false is a mark at rest among others.
    property bool present: true
    property bool awake: false
    // Whose pointer it follows, and the plain drawing for a small icon (items of the Hub set both).
    property Item tracker: root
    property string hand: ""
    readonly property bool stirred: lit.item?.stirred ?? false
    property bool compact: false
    property bool motion: IrisStyle.motionEnabled

    Loader {
        id: lit
        anchors.fill: parent
        active: !IrisDesign.album
        sourceComponent: LitGlyph {
            glyph: root.glyph
            art: root.art
            paper: root.paper
            ground: root.ground
            tint: root.tint
            warmth: root.warmth
            pale: root.pale
            surface: root.surface
            centre: root.centre
            reach: root.reach
            radius: root.radius
            apart: root.apart
            turn: root.turn
            seed: root.seed
            way: root.way
            calmLeft: root.calmLeft
            calmTop: root.calmTop
            calmFoot: root.calmFoot
            interactive: root.interactive
            responsive: root.responsive
            awake: root.awake
            motion: root.motion
            tracker: root.tracker
            hand: root.hand
            compact: root.compact
        }
    }
    Loader {
        anchors.fill: parent
        active: IrisDesign.album
        sourceComponent: IrisInk {
            glyph: root.glyph
            art: root.art
            // A well is the page's own, whatever black the host would light its glyph on.
            ink: root.ground.a > 0.01 ? IrisTone.ink : root.ink
            ground: root.ground.a > 0.01 ? IrisTone.light ? IrisTone.ground : IrisTone.deep : "transparent"
            centre: root.centre
            reach: root.reach * 0.92 // iris-literal: the same drawing, with no light round it to fill the box
            radius: root.radius
            turn: root.turn
            way: root.way
            leaves: root.leaves
            awake: root.present || root.awake
        }
    }
}
