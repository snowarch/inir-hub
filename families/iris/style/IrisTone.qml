pragma Singleton
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The palette Edit Mode is made of, as an album's page is made of its cover: the picture's own colour, lightness and
// all. A pale picture gives a paper page with dark ink, a dark one its own night, whatever the shell's scheme is; the
// accent, which is no picture, follows the scheme. Ground, plates, keys, the one solid key, the inks and the lines are
// steps of one ladder, and each ink is solved for its contrast on that ground; the only other colour is `spark`, the
// same hue at full voice. The colour moves as a point of the OKLab plane, never round the wheel.
Singleton {
    id: root

    readonly property bool worn: Plugins.active === "iris"
    // The palette is asked for while arranging, and holds through the way out.
    readonly property bool live: root.worn && (GlobalStates.widgetEditMode || linger.running)
    Timer { id: linger; interval: 900 }
    Connections {
        target: GlobalStates
        enabled: root.worn
        function onWidgetEditModeChanged(): void {
            if (!GlobalStates.widgetEditMode) linger.restart()
        }
    }

    // ── Whose colour ──
    readonly property string choice: String(Config.options?.iris?.edit?.colour ?? "wallpaper")
    readonly property string cover: root.live ? String(MediaArtwork.displaySource ?? "") : ""
    readonly property bool singable: root.cover.length > 0 && MprisController.activePlayer !== null
    readonly property string source: root.choice === "accent" ? "accent"
        : root.choice === "song" && root.singable ? "song"
        : "wallpaper"
    readonly property string wallpaper: Wallpapers.stillUrlFor(String(Wallpapers.internalPreviewPath || Wallpapers.effectiveWallpaperPath || ""))
    // The picture that melts into the page.
    readonly property string art: root.source === "song" ? root.cover.replace(/^(file:.*)\?.*$/, "$1") : root.wallpaper
    readonly property var sources: ["wallpaper"].concat(root.singable ? ["song"] : [], ["accent"])
    function pick(source: string): void { Config.setNestedValue("iris.edit.colour", source) }

    // ── How far each desktop stands off the page ──
    // 0: melted into it, as a cover. 1: a sleeve with its frame, while an option page shows what it changes on it.
    property var lifts: ({})
    function liftOf(output: string): real { return root.lifts[output] ?? 0 }
    function setLift(output: string, value: real): void {
        if (!output || root.liftOf(output) === value) return
        const next = Object.assign({}, root.lifts)
        if (value > 0) next[output] = value
        else delete next[output]
        root.lifts = next
    }

    ColorQuantizer {
        id: swatches
        source: root.live && root.source !== "accent" ? root.art : ""
        depth: 3
        rescaleSize: 64
    }
    // [lightness, a, b] of the page a picture asks for. Its colours come as halves of halves, each of as many pixels: the
    // side of the light most of them are on is the page's, and what they share there is its colour.
    function pageOf(colours: var): var {
        const all = Array.from(colours ?? []).map(c => IrisStyle.oklchOf(c))
        if (all.length === 0) return null
        const pale = all.filter(c => c[0] >= 0.6)
        const light = pale.length * 2 >= all.length
        const side = light ? pale : all.filter(c => c[0] < 0.6)
        const mean = side.reduce((sum, c) => sum + c[0], 0) / side.length
        // The hue most of the colour gathers round; two far apart never average into grey.
        let best = [0, 0, 0]
        for (const one of side) {
            let a = 0, b = 0, weight = 0
            for (const other of side) {
                const turn = Math.abs(((other[2] - one[2] + 540) % 360) - 180)
                const near = Math.exp(-(turn * turn) / 1800) // iris-literal: a hue's neighbourhood, some thirty degrees
                a += near * other[1] * Math.cos(other[2] * Math.PI / 180)
                b += near * other[1] * Math.sin(other[2] * Math.PI / 180)
                weight += near
            }
            if (Math.hypot(a, b) > Math.hypot(best[0], best[1])) best = [a, b, weight]
        }
        const chroma = Math.hypot(best[0], best[1]) / Math.max(1, best[2])
        const most = (light ? 0.078 : 0.066) * Math.min(1.5, IrisStyle.chromaScale) // iris-literal: muted, a page and not a poster
        const kept = Math.min(most, chroma) / Math.max(1e-6, Math.hypot(best[0], best[1]))
        return [light ? Math.max(0.85, Math.min(0.945, mean)) : Math.max(0.215, Math.min(0.36, mean)), best[0] * kept, best[1] * kept]
    }
    readonly property var page: {
        const plain = ({ dark: 0.235, ink: 0.82, light: 0.9 })[IrisStyle.scheme]
        if (root.source === "accent") {
            const c = IrisStyle.oklchOf(IrisStyle.accent)
            const chroma = IrisStyle.mono ? 0 : Math.min(0.034, c[1] * 0.4) // iris-literal: the accent's hue, muted to a page
            return [plain, chroma * Math.cos(c[2] * Math.PI / 180), chroma * Math.sin(c[2] * Math.PI / 180)]
        }
        const found = root.pageOf(swatches.colors)
        return !found ? null : IrisStyle.mono ? [found[0], 0, 0] : found
    }
    // Held while a picture is read, so the page never blinks grey between two.
    property real l: ({ dark: 0.235, ink: 0.82, light: 0.9 })[IrisStyle.scheme] ?? 0.235
    property real a: 0
    property real b: 0
    readonly property bool light: root.page ? root.page[0] >= 0.6 : IrisStyle.light
    property real day: root.light ? 1 : 0
    property bool settled: false
    function settle(): void {
        if (!root.live || !root.page) return
        root.l = root.page[0]
        root.a = root.page[1]
        root.b = root.page[2]
        Qt.callLater(() => root.settled = true)
    }
    onPageChanged: root.settle()
    onLiveChanged: { if (root.live) root.settle(); else root.settled = false }
    component Turn: NumberAnimation { duration: IrisStyle.duration(620); easing.type: Easing.InOutQuad }
    Behavior on l { enabled: root.settled; Turn {} }
    Behavior on a { enabled: root.settled; Turn {} }
    Behavior on b { enabled: root.settled; Turn {} }
    Behavior on day { enabled: root.settled; Turn {} }

    // ── The ladder ──
    readonly property real turnOf: Math.atan2(root.b, root.a) * 180 / Math.PI
    readonly property real chroma: Math.hypot(root.a, root.b)
    function between(night: real, day: real): real { return night + (day - night) * root.day }
    function tint(light: real, share: real): color { return IrisStyle.oklch(Math.max(0, Math.min(1, light)), root.chroma * share, root.turnOf) }
    // An ink's lightness for a contrast on a step of the page (luminance is close to the cube of OKLab's lightness).
    function inkOn(step: real, contrast: real): real {
        const y = Math.pow(step, 3) + 0.05
        return root.between(Math.cbrt(Math.min(1, contrast * y - 0.05)), Math.cbrt(Math.max(0, y / contrast - 0.05)))
    }
    // The page, a well in it, a plate on it, a key on it and under the hand, and what floats over it.
    // iris-literal: the ladder's steps, measured on the album page it follows
    readonly property color ground: root.tint(root.l, 1)
    readonly property color deep: root.tint(root.l - 0.04, 1)
    readonly property color card: root.tint(root.l + root.between(0.042, 0.04), root.between(1.05, 0.75))
    readonly property color key: root.tint(root.l + root.between(0.09, -0.055), 1.1)
    readonly property color hover: root.tint(root.l + root.between(0.14, -0.1), 1.15)
    readonly property color glass: root.tint(root.l + root.between(0.1, 0.065), root.between(1, 0.55))
    // The one solid key, nearly black on paper and nearly white at night, with a cast of the page.
    readonly property color solid: root.tint(root.between(0.955, 0.165), root.between(0.35, 0.6))
    readonly property color solidInk: root.tint(root.between(0.2, 0.965), root.between(0.9, 0.35))
    readonly property color ink: root.tint(root.between(0.97, 0.2), root.between(0.25, 0.7))
    readonly property color ink2: root.tint(root.inkOn(root.l + root.between(0.042, 0), 7), 0.7)
    readonly property color ink3: root.tint(root.inkOn(root.l + root.between(0.042, 0), 4.7), 0.75)
    readonly property color line: ColorUtils.applyAlpha(root.ink, root.between(0.12, 0.14))
    readonly property color spark: root.source === "accent" ? IrisStyle.accent
        : IrisStyle.oklch(root.between(0.82, 0.48), 0.12 * Math.min(1, root.chroma / 0.025), root.turnOf) // iris-literal: the page's hue at full voice
    readonly property color danger: IrisStyle.oklch(root.inkOn(root.l + root.between(0.09, -0.055), 4.7), 0.15, 25) // iris-literal: the alarm's red, solved for a key of this page
    readonly property color shadow: Qt.alpha(root.tint(root.between(0.04, 0.2), 1), root.between(0.44, 0.2)) // iris-literal: a soft cast in the page's own dark
    // The plate a widget's picture stands on in the gallery. Its ink is the scheme's, so on a page of the other light the
    // plate is a sleeve in the page's hue, and never the page.
    readonly property bool sleeved: root.light !== IrisStyle.light
    readonly property color sleeve: !root.sleeved ? root.card : root.tint(IrisStyle.light ? 0.93 : 0.25, IrisStyle.light ? 0.5 : 0.8)
    readonly property color sleeveHover: !root.sleeved ? root.key : root.tint(IrisStyle.light ? 0.97 : 0.31, IrisStyle.light ? 0.4 : 0.85)
    readonly property color sleeveInk: !root.sleeved ? root.ink3 : root.tint(IrisStyle.light ? 0.45 : 0.75, 0.6)

    // The controls inside a page of options are Prism's: they wear the same ladder while arranging (PrismTheme.tones).
    readonly property var sheet: root.live ? ({ light: root.light, ground: root.ground, card: root.card, key: root.key, hover: root.hover, solid: root.solid,
        solidInk: root.solidInk, ink: root.ink, ink2: root.ink2, ink3: root.ink3, line: root.line }) : null
}
