import QtQuick
import qs.modules.nihil.style

// NiHiL's own pane, in any of its materials.
NGlass {
    id: root
    // Its name; NGlass has a number for each.
    property string worn: "smoke"
    property string edge: ""
    readonly property string materialBackend: NihilStyle.materialBackend(root.blurArea, root.material)
    // In the overview NiHiL gives its glass more body, for Niri blurs nothing behind a panel there. Behind this layer it
    // does, so the pane says it has its own blur, and its colour stays. The lens is drawn under it (GlassPane).
    readonly property bool held: root.materialBackend === "compositor"
    shadow: 0
    material: NihilStyle.indexFor(root.worn)
    frosted: root.held || (root.material === 5 && root.materialBackend === "wallpaper")
}
