pragma Singleton
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The muted palette Edit Mode is made of, as an album's page is made of its cover: one hue, taken from the song that
// plays, the wallpaper or the accent, at a calm chroma, laid as a ladder of lightness for each scheme. Ground, keys,
// capsules, the one solid key, the inks and the lines are steps of that ladder; the only other colour is `spark`, the
// same hue at full voice, on one mark. The hue moves as one point of the OKLab plane, so a new song turns the whole page
// through quiet greys and never round the wheel.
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
            root.sang = MprisController.activePlayer?.isPlaying ?? false
            if (!GlobalStates.widgetEditMode) linger.restart()
        }
    }

    // ── Whose colour ──
    readonly property string choice: String(Config.options?.iris?.edit?.colour ?? "auto")
    // A song that was heard while arranging keeps the page after a pause.
    property bool sang: false
    readonly property bool playing: root.live && (MprisController.activePlayer?.isPlaying ?? false)
    onPlayingChanged: if (root.playing) root.sang = true
    readonly property string cover: root.live ? String(MediaArtwork.displaySource ?? "") : ""
    readonly property bool singable: root.cover.length > 0 && MprisController.activePlayer !== null
    // While a wallpaper is tried on, the page is that wallpaper's.
    readonly property bool trying: DesktopEditHistory.wallpaperDraft.length > 0
    readonly property string source: root.choice === "accent" ? "accent"
        : root.choice === "song" && root.singable ? "song"
        : root.choice === "auto" && root.singable && root.sang && !root.trying ? "song"
        : root.choice === "auto" && IrisStyle.followsTheme ? "accent" : "wallpaper"
    readonly property string wallpaper: Wallpapers.stillUrlFor(String(Wallpapers.internalPreviewPath || Wallpapers.effectiveWallpaperPath || ""))
    // The picture that melts into the page.
    readonly property string art: root.source === "song" ? root.cover.replace(/^(file:.*)\?.*$/, "$1") : root.wallpaper
    // The next source with something to give, for the key that turns them.
    readonly property var sources: ["wallpaper"].concat(root.singable ? ["song"] : [], ["accent"])
    function turn(): void {
        const at = root.sources.indexOf(root.source)
        Config.setNestedValue("iris.edit.colour", root.sources[(at + 1) % root.sources.length])
    }

    ColorQuantizer {
        id: swatches
        source: root.live && root.source !== "accent" ? root.art : ""
        depth: 3
        rescaleSize: 64
    }
    // The hue most of the picture's colour gathers round, with the chroma it has there.
    function seedOf(colours: var): var {
        const all = Array.from(colours ?? []).map(c => IrisStyle.oklchOf(c)).filter(c => c[0] > 0.14 && c[1] > 0.004)
        let best = [0, 0, 0]
        for (const one of all) {
            let weight = 0
            let a = 0
            let b = 0
            for (const other of all) {
                const turn = Math.abs(((other[2] - one[2] + 540) % 360) - 180)
                const near = Math.exp(-(turn * turn) / 1800) * other[1] // iris-literal: a hue's neighbourhood, some thirty degrees
                weight += near
                a += near * Math.cos(other[2] * Math.PI / 180)
                b += near * Math.sin(other[2] * Math.PI / 180)
            }
            if (weight > best[0]) best = [weight, Math.atan2(b, a), all.reduce((sum, c) => sum + c[1], 0) / all.length]
        }
        return best
    }
    readonly property var seed: {
        if (IrisStyle.mono) return [0, 0]
        if (root.source === "accent") {
            const c = IrisStyle.oklchOf(IrisStyle.accent)
            return [c[2] * Math.PI / 180, Math.min(1, c[1] / 0.05)]
        }
        const c = root.seedOf(swatches.colors)
        return [c[1], Math.min(1, c[2] / 0.035)]
    }
    readonly property bool sampled: root.source === "accent" || (swatches.colors?.length ?? 0) > 0
    // Held while a picture is read, so the page never blinks grey between two songs.
    property real a: 0
    property real b: 0
    property bool settled: false
    function settle(): void {
        if (!root.live || !root.sampled) return
        const strength = root.seed[1] * Math.min(1.5, IrisStyle.chromaScale)
        root.a = strength * Math.cos(root.seed[0])
        root.b = strength * Math.sin(root.seed[0])
        Qt.callLater(() => root.settled = true)
    }
    onSeedChanged: root.settle()
    onSampledChanged: root.settle()
    onLiveChanged: { if (root.live) root.settle(); else root.settled = false }
    Behavior on a { enabled: root.settled; NumberAnimation { duration: IrisStyle.duration(700); easing.type: Easing.InOutQuad } }
    Behavior on b { enabled: root.settled; NumberAnimation { duration: IrisStyle.duration(700); easing.type: Easing.InOutQuad } }

    // ── The ladder ──
    readonly property string scheme: IrisStyle.scheme
    readonly property bool light: IrisStyle.light
    readonly property real turnOf: Math.atan2(root.b, root.a) * 180 / Math.PI
    readonly property real strength: Math.sqrt(root.a * root.a + root.b * root.b)
    // [lightness, chroma] of each step. iris-literal: the palette's own ladder, measured on the album page it follows
    readonly property var steps: ({
        dark: { ground: [0.235, 0.024], deep: [0.195, 0.022], card: [0.275, 0.026], key: [0.32, 0.029], hover: [0.37, 0.032], glass: [0.325, 0.028],
            solid: [0.935, 0.024], solidInk: [0.21, 0.026], ink: [0.955, 0.012], ink2: [0.775, 0.03], ink3: [0.645, 0.032] },
        ink: { ground: [0.8, 0.03], deep: [0.755, 0.032], card: [0.84, 0.026], key: [0.75, 0.032], hover: [0.705, 0.034], glass: [0.905, 0.02],
            solid: [0.18, 0.016], solidInk: [0.93, 0.022], ink: [0.25, 0.026], ink2: [0.41, 0.034], ink3: [0.46, 0.036] },
        light: { ground: [0.885, 0.026], deep: [0.845, 0.029], card: [0.92, 0.021], key: [0.835, 0.03], hover: [0.795, 0.032], glass: [0.965, 0.012],
            solid: [0.155, 0.014], solidInk: [0.965, 0.014], ink: [0.275, 0.026], ink2: [0.455, 0.035], ink3: [0.51, 0.036] }
    })[root.scheme]
    function step(name: string): color {
        const at = root.steps[name]
        return IrisStyle.oklch(at[0], at[1] * root.strength, root.turnOf)
    }
    // The page, a well in it, a plate on it, a key on it and under the hand, and what floats over it.
    readonly property color ground: root.step("ground")
    readonly property color deep: root.step("deep")
    readonly property color card: root.step("card")
    readonly property color key: root.step("key")
    readonly property color hover: root.step("hover")
    readonly property color glass: root.step("glass")
    // The one solid key, nearly black on paper and nearly white at night, with a cast of the page.
    readonly property color solid: root.step("solid")
    readonly property color solidInk: root.step("solidInk")
    readonly property color ink: root.step("ink")
    readonly property color ink2: root.step("ink2")
    readonly property color ink3: root.step("ink3")
    readonly property color line: ColorUtils.applyAlpha(root.ink, 0.1)
    readonly property color spark: root.source === "accent" ? IrisStyle.accent
        : IrisStyle.oklch(root.light ? 0.5 : 0.82, 0.1 * root.strength, root.turnOf) // iris-literal: the page's hue at full voice
    readonly property color shadow: Qt.rgba(root.solid.r * (root.light ? 0.5 : 0), root.solid.g * (root.light ? 0.5 : 0), root.solid.b * (root.light ? 0.5 : 0), root.light ? 0.16 : 0.42) // iris-literal: a soft cast in the page's own dark

    // The controls inside a page of options are Prism's: they wear the same ladder while arranging (PrismTheme.tones).
    readonly property var sheet: root.live ? ({ ground: root.ground, card: root.card, key: root.key, hover: root.hover, solid: root.solid,
        solidInk: root.solidInk, ink: root.ink, ink2: root.ink2, ink3: root.ink3, line: root.line }) : null
}
