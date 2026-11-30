pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.ii.kit

// The card's own surface under each Material global style, resolved once, the way the sidebars dress theirs:
// aurora and angel are glass over the blurred wallpaper, zzz a chrome plate with a hairline, regalia a solid
// plate, editorial paper, inir a flat layer with a thin border, material, cards and cookie the layer colour.
// What sits inside the card (ink, accent, plates) comes from SidebarStyle, like the sidebar cards.
Singleton {
    readonly property string style: Appearance.globalStyle
    readonly property bool glass: Appearance.auroraEverywhere // aurora and angel
    readonly property color cardColor: Appearance.zzzEverywhere ? Appearance.zzz.chrome
        : Appearance.regaliaEverywhere ? "transparent"
        : Appearance.editorialEverywhere ? Appearance.editorial.paper
        : Appearance.inirEverywhere ? Appearance.inir.colLayer0
        : style === "cards" ? Appearance.colors.colLayer1 : Appearance.colors.colLayer0
    readonly property real borderWidth: Appearance.regaliaEverywhere ? 0
        : Appearance.angelEverywhere ? Appearance.angel.panelBorderWidth : 1
    readonly property color borderColor: Appearance.zzzEverywhere ? Appearance.zzz.hairline
        : Appearance.angelEverywhere ? Appearance.angel.colPanelBorder
        : Appearance.inirEverywhere ? Appearance.inir.colBorder
        : Appearance.colors.colLayer0Border
    readonly property real cardRadius: Appearance.zzzEverywhere ? Appearance.zzz.panelRadius
        : Appearance.regaliaEverywhere ? Appearance.regalia.panelRadius
        : Appearance.angelEverywhere ? Appearance.angel.roundingNormal
        : Appearance.inirEverywhere ? Appearance.inir.roundingNormal
        : Appearance.rounding.large
    // Styles with hard or cut shapes keep small corners where the rounder styles draw pills.
    readonly property bool squared: Appearance.inirEverywhere || Appearance.zzzEverywhere || Appearance.angelEverywhere
        || Appearance.regaliaEverywhere || Appearance.editorialEverywhere
    readonly property real pill: squared ? SidebarStyle.radiusSmall : Appearance.rounding.full
    readonly property real button: squared ? SidebarStyle.radiusSmall : Appearance.rounding.normal
}
