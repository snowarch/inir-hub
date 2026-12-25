import QtQuick
import Quickshell
import qs.services
import qs.modules.common

// What the glass is made of in one family: this file for one it does not know, and one of the files Look<Family>.qml,
// which start from it, for the four iNiR has. Only the active family's is loaded (Panel), so none is needed that is missing.
QtObject {
    id: root

    // The materials it offers, and the one its own bar wears. Those of `defaults.js` › materials, in Niri's rule too.
    property var materials: ["blur", "glass", "liquid"]
    property string bar: "blur"
    // The colour of the glass, how dense it is and what is written on it.
    property color base: FamilyStyle.surfaceHigh
    property color ink: FamilyStyle.text
    property bool light: FamilyStyle.light
    property real chosen: 0.72
    property real opacity: Math.max(root.chosen, root.needed)
    // The least that keeps text at 7:1 over the brightest, on light glass the darkest, part of the wallpaper.
    readonly property real needed: {
        void Lume.revision
        let worst = root.light ? 1 : 0
        let read = false
        for (const screen of Quickshell.screens) {
            const sample = Lume.read(screen.name, 0, 0, screen.width, screen.height)
            if (!sample) continue
            read = true
            worst = root.light ? Math.min(worst, sample.level - sample.spread) : Math.max(worst, sample.level + sample.spread)
        }
        if (!read) return 0
        worst = Math.max(0, Math.min(1, worst))
        return root.light ? Lume.frost(worst, 0, 0, root.base, root.ink, 7, 0, 0.95) : Lume.veil(worst, 0, 0, root.base, root.ink, 7, 0, 0.95)
    }
    // The light Niri's own glass takes from the family, while it stands in for a pane.
    property color highlight: FamilyStyle.onMedia
    // How much of the tint lies over the lens, which takes out light of its own.
    property real lensShare: 0.55
    // What the family's panels hold at each side of a screen, and the two sides, across and down, that have what it cannot
    // tell: GlassScreen knows from Niri how much both sides hold together.
    property string slackX: "left"
    property string slackY: "top"
    function insets(screen: var): var { return FamilyStyle.insets(screen) }
    // The pane's body and what the family draws on its edge.
    property string face: "PlainFace.qml"
    property string edge: "PlainEdge.qml"
}
