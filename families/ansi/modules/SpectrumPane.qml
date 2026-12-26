import QtQuick
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.ansi.style

// The sound in the room, as columns of cells.
Pane {
    id: root
    readonly property bool wanted: root.live && root.visible && !GameMode.visualizersSuppressed
    property int subscription: -1
    property bool quiet: false
    onWantedChanged: root.follow()
    Component.onCompleted: root.follow()
    Component.onDestruction: if (root.subscription >= 0) CavaService.unsubscribe(root.subscription)
    onColsChanged: if (root.subscription >= 0) CavaService.updateSubscription(root.subscription, root.bars)
    readonly property string own: String(root.pick("ansi.graph", "auto"))
    readonly property string look: Tui.graphs.includes(root.own) ? root.own : Tui.graph
    readonly property int bars: Math.max(4, Math.min(100, root.look === "braille" || root.look === "line" ? root.cols * 2 : root.cols))
    function follow(): void {
        if (root.wanted && root.subscription < 0) root.subscription = CavaService.subscribe(root.bars)
        else if (!root.wanted && root.subscription >= 0) { CavaService.unsubscribe(root.subscription); root.subscription = -1 }
    }
    TGraph {
        anchors.fill: parent
        kind: root.look
        most: Math.max(1, CavaService.normalizationCeiling)
        values: {
            const points = root.wanted ? CavaService.points ?? [] : []
            if (points.length === 0) return []
            const want = root.bars
            const out = []
            for (let i = 0; i < want; i++) out.push(points[Math.min(points.length - 1, Math.floor(i * points.length / want))])
            return out
        }
    }
    TText {
        anchors.centerIn: parent
        visible: !root.quiet && !CavaService.audioSignalActive
        label: true
        say: Translation.tr("Silence")
        color: Tui.dim
    }
}
