import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.nihil.style

// The glass behind one window. Niri says where a window is going, not where it is on the way, so an edge that moves out
// is there at once and one that moves in follows at the pace of Niri's own animation: the window never leaves its glass.
Item {
    id: root

    required property color tint
    required property int material
    property var rect: null
    property bool shown: false
    // Niri has its own glass there now, which would show this one through while it fades.
    property bool replaced: false
    // Niri's glass comes and goes in one step, and the pane that takes turns with it has to as well.
    property bool atOnce: false
    // It may be needed any moment.
    property bool waits: false
    property real corner: 0
    // NiHiL's own, but for a pane whose blur it need not doubt (see `pane`).
    readonly property Region region: Region {
        item: pane.held && root.visible && root.width > 2 && root.height > 2 ? blurShape : null
        radius: Math.max(0, Math.floor(pane.effectiveRadius - 1))
    }
    Item { id: blurShape; anchors.fill: parent; anchors.margins: pane.effectiveRadius > 0 ? 1 : 0 }

    // Where the window was last seen, so a pane fades in its place.
    property var last: ({ x: 0, y: 0, w: 0, h: 0, square: false })
    property bool settled: false
    onRectChanged: root.go()
    Component.onCompleted: { root.go(); root.settled = true }

    // True once the window went out of sight: wherever it comes back is a new place, not a way from the old one.
    property bool gone: true
    property real sizedAt: 0

    function go(): void {
        if (!root.rect) { root.gone = true; return }
        // Sizes that come one after another are the mouse pulling an edge, which Niri shows as it happens.
        const sized = root.rect.w !== root.last.w || root.rect.h !== root.last.h
        const fresh = root.gone || (sized && Date.now() - root.sizedAt < 100)
        if (sized) root.sizedAt = Date.now()
        root.gone = false
        root.last = root.rect
        left.go(root.rect.x, fresh)
        top.go(root.rect.y, fresh)
        right.go(root.rect.x + root.rect.w, fresh)
        bottom.go(root.rect.y + root.rect.h, fresh)
    }

    // Niri moves on critically damped springs. This is the same spring, so an edge trails its window by the time the news
    // of the move takes to arrive and never runs ahead of it.
    component Edge: NumberAnimation {
        id: edge
        required property int outward
        property real origin: 0
        property real goal: 0
        property real time: 0
        readonly property real at: edge.goal + (edge.origin - edge.goal) * (1 + 30 * edge.time) * Math.exp(-30 * edge.time)
        target: edge
        property: "time"
        to: 0.4
        duration: 400
        function go(next: real, now: bool): void {
            if (!now && next === edge.goal) return
            const at = edge.at
            edge.stop()
            // Niri does not animate a step of 10 pixels or less.
            const still = now || !Appearance.animationsEnabled || Math.abs(next - at) <= 10
            edge.origin = still || (next - at) * edge.outward >= 0 ? next : at
            edge.goal = next
            edge.time = 0
            if (edge.origin !== edge.goal) edge.start()
        }
    }
    Edge { id: left; outward: -1 }
    Edge { id: top; outward: -1 }
    Edge { id: right; outward: 1 }
    Edge { id: bottom; outward: 1 }

    // Past the screen's edge there is nothing to draw, only corners to keep out of sight.
    readonly property real spare: NihilStyle.s(60)
    x: Math.max(-root.spare, left.at)
    y: Math.max(-root.spare, top.at)
    width: Math.max(0, Math.min(root.parent.width + root.spare, right.at) - root.x)
    height: Math.max(0, Math.min(root.parent.height + root.spare, bottom.at) - root.y)
    visible: opacity > 0
    // A lens that was out of sight reads its picture again and is nearly solid until it has it. While it only takes turns it
    // stays, too faint to see.
    opacity: root.settled && root.shown ? 1 : (root.atOnce || root.waits) && root.liquid ? 0.002 : 0
    Behavior on opacity { enabled: !root.replaced && !root.atOnce; NumberAnimation { duration: NihilStyle.durationShort } }

    // The liquid lens swells its picture by a share of the pane, and splits its colours by a share of that. On a panel these
    // are a few pixels; on a window red and blue would stand 50 apart, and a detailed wallpaper falls to pieces. So the
    // same lens is cut here with the swell a panel has, and NiHiL's own pane lies on it with its light and its edge.
    readonly property bool liquid: root.material === 5 && pane.materialBackend === "wallpaper"
    Loader {
        anchors.fill: parent
        active: root.visible && root.liquid && root.width > 0 && root.height > 0
        sourceComponent: LiquidGlass {
            radius: pane.radius
            screenX: root.x
            screenY: root.y
            light: root.tint.hslLightness > 0.5
            tint: Qt.alpha(root.tint, 1)
            // The lens already takes out the light that text could not stand on. With all of the tint over that, liquid was
            // a third darker than the other six; with this much it is as light, and white text still has 7:1.
            tintOpacity: root.tint.a * 0.55
            rimStrength: LiquidStyle.rim * 0.5
            bulge: LiquidStyle.bulge * Math.min(1, NihilStyle.s(200) * 2 / Math.max(1, root.width, root.height))
        }
    }

    NGlass {
        id: pane
        readonly property string materialBackend: NihilStyle.materialBackend(pane.blurArea, root.material)
        anchors.fill: parent
        visible: root.visible
        radius: root.last.square ? 0 : root.corner
        shadow: 0
        material: root.material
        // In the overview NiHiL gives its glass more body, for Niri blurs nothing behind a panel there. Behind this layer it
        // does, so the pane says it has its own blur, and its colour stays.
        readonly property bool held: pane.materialBackend === "compositor"
        frosted: root.liquid || pane.held
        tint: root.liquid ? Qt.alpha(root.tint, 0) : root.tint
    }
}
