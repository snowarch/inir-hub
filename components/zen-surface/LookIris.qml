import QtQuick
import qs
import qs.modules.iris.frame
import qs.modules.iris.style

// iRiS: the glass its bodies are made of, in the worn Design's paper and with its light on the edge. A flat body has no
// glass to follow, so Zen gets the blur in the same paper.
FamilyLook {
    bar: IrisStyle.glassRequested === "liquid" ? "liquid"
        : IrisStyle.glassRequested === "wallpaper" && IrisStyle.glassBlurAmount < 0.5 ? "glass" : "blur"
    base: IrisStyle.surfaceOpaque
    ink: IrisStyle.text
    light: IrisStyle.light
    opacity: IrisStyle.wallpaperGlassTint
    lensShare: IrisStyle.liquidGlass ? 1 : 0.55
    // The frame tells what each edge holds, and a pinned sidebar adds to one side.
    slackX: GlobalStates.sidebarRightOpen ? "right" : "left"
    slackY: IrisFrame.islandEdge === "bottom" ? "bottom" : "top"
    function insets(screen: var): var {
        const held = edge => IrisFrame.reserve(edge, true, screen?.name ?? "")
        return { left: held("left"), top: held("top"), right: held("right"), bottom: held("bottom") }
    }
    edge: "IrisEdge.qml"
}
