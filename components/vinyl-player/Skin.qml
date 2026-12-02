pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.ii.kit
import qs.modules.iris.style

// The card's own surface under each Material global style, resolved once, the way the sidebars dress theirs:
// aurora, angel and shadow are glass over the blurred wallpaper (shadow adds an accent edge and glow), zzz a chrome plate with a hairline, regalia a solid
// plate, editorial paper, inir a flat layer with a thin border, material, cards and cookie the layer colour.
// What sits inside the card (ink, accent, plates) comes from SidebarStyle, like the sidebar cards.
// Under iRiS the card lies on iRiS's own body (IrisMorphSurface, glass or plate as iRiS is set) and its ink is IrisStyle's.
Singleton {
    readonly property bool iris: Config.options?.panelFamily === "iris"

    readonly property color text: iris ? IrisStyle.text : SidebarStyle.text
    readonly property color subtext: iris ? IrisStyle.textSecondary : SidebarStyle.subtext
    // The accent stays Material's soft one in iRiS too: iRiS's own reads too loud on the record and the lights.
    readonly property color accent: SidebarStyle.accent
    readonly property color accentInk: SidebarStyle.accentInk
    readonly property color plate: iris ? IrisStyle.fill : SidebarStyle.plate
    readonly property color plateHover: iris ? IrisStyle.fillHover : SidebarStyle.plateHover
    readonly property color ripple: iris ? IrisStyle.fillActive : Appearance.colors.colLayer2Active
    readonly property color outline: iris ? IrisStyle.hairline : Appearance.colors.colOutlineVariant
    readonly property color secondLight: Appearance.colors.colTertiary
    readonly property color thirdLight: Appearance.colors.colSecondary
    // The record: its body and the label's rings.
    readonly property color record: iris ? IrisStyle.surfaceHighestOpaque : Appearance.colors.colLayer4
    readonly property color recordGroove: iris ? IrisStyle.surfaceOpaque : Appearance.colors.colLayer0
    readonly property real radiusSmall: iris ? IrisStyle.radiusSmall : SidebarStyle.radiusSmall

    readonly property string style: Appearance.globalStyle
    readonly property bool glass: Appearance.auroraEverywhere // aurora, angel and shadow
    readonly property color cardColor: Appearance.zzzEverywhere ? Appearance.zzz.chrome
        : Appearance.regaliaEverywhere ? "transparent"
        : Appearance.editorialEverywhere ? Appearance.editorial.paper
        : Appearance.inirEverywhere ? Appearance.inir.colLayer0
        : style === "cards" ? Appearance.colors.colLayer1 : Appearance.colors.colLayer0
    readonly property real borderWidth: Appearance.shadowEverywhere ? Appearance.shadowStyle.edgeWidth
        : Appearance.regaliaEverywhere ? 0
        : Appearance.angelEverywhere ? Appearance.angel.panelBorderWidth : 1
    readonly property color borderColor: Appearance.shadowEverywhere ? Appearance.shadowStyle.colEdge
        : Appearance.zzzEverywhere ? Appearance.zzz.hairline
        : Appearance.angelEverywhere ? Appearance.angel.colPanelBorder
        : Appearance.inirEverywhere ? Appearance.inir.colBorder
        : Appearance.colors.colLayer0Border
    readonly property real cardRadius: iris ? IrisStyle.surfaceRadius("panels", IrisStyle.radiusPanel)
        : Appearance.zzzEverywhere ? Appearance.zzz.panelRadius
        : Appearance.regaliaEverywhere ? Appearance.regalia.panelRadius
        : Appearance.angelEverywhere ? Appearance.angel.roundingNormal
        : Appearance.inirEverywhere ? Appearance.inir.roundingNormal
        : Appearance.shadowEverywhere ? Appearance.rounding.normal
        : Appearance.rounding.large
    // Styles with hard or cut shapes keep small corners where the rounder styles draw pills.
    readonly property bool squared: !iris && Appearance.inirEverywhere || Appearance.zzzEverywhere || Appearance.angelEverywhere
        || Appearance.regaliaEverywhere || Appearance.editorialEverywhere
    readonly property real pill: squared ? radiusSmall : Appearance.rounding.full
    readonly property real button: squared ? radiusSmall : Appearance.rounding.normal
}
