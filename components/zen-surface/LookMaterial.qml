import QtQuick
import qs.services
import qs.modules.common

// Material: the worn style's own glass where it has one (Aurora, Angel, Liquid, or its opacity for glass), and its surface
// colour behind Zen where it has none.
FamilyLook {
    bar: Appearance.liquidEverywhere ? "liquid" : "blur"
    base: Appearance.colors.colLayer0Base
    ink: Appearance.colors.colOnLayer0
    light: !Appearance.m3colors.darkmode
    chosen: Appearance.auroraEverywhere || Appearance.angelEverywhere ? 1 - Appearance.aurora.popupTransparentize
        : Math.max(0.15, Math.min(1, Number(Config.family?.glassOpacity ?? 72) / 100))
    // Its bars differ in what they hold, so theirs is what Niri says is left once the frame and a pinned dock are taken off.
    readonly property bool barFar: Config.options?.material?.bar?.bottom ?? false
    slackX: barFar ? "right" : "left"
    slackY: barFar ? "bottom" : "top"
    function insets(screen: var): var {
        const told = ShellLayoutController.desktopInsets(screen?.name ?? "")
        // The frame's band is what a side has that neither the bar nor the dock stands on.
        const band = Math.min(told.left, told.top, told.right, told.bottom)
        const free = Config.options?.material?.frame?.reserveSpace ?? true ? band : 0
        const held = { left: free, top: free, right: free, bottom: free }
        const dock = Config.options?.material?.dock
        if (told.dockEdge && (dock?.pinnedOnStartup ?? false))
            held[told.dockEdge] = (dock?.height ?? 70) + (band > 0 ? band
                : Appearance.sizes.elevationMargin + (dock?.style === "notch" ? 0 : dock?.lift ?? 0))
        return held
    }
}
