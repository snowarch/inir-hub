pragma Singleton
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The palette of iRiS's Album face, made from a picture the way an album's page is made of its cover: the wallpaper, the
// cover of what plays, or the person's accent. The picture gives the hue, the strength and the lightness: a pale one a
// paper page with dark ink, a dark one its own night, unless the person holds the shell to one scheme. Every colour is a
// step of one ladder, each ink solved for its contrast on that ground, and `spark` is the same hue at full voice.
// `roles` is what the whole shell wears through the palette (IrisWashi): it changes in one step, so a new picture asks
// every surface for one repaint. The names below follow it, turning slowly only where a host shows the change
// (`flowing`: arranging the desktop, the player). Nothing here reads a role of IrisStyle: it would loop.
Singleton {
    id: root

    readonly property bool worn: Plugins.active === "iris"
    readonly property bool live: root.worn && IrisDesign.album
    readonly property var options: Config.options?.iris?.album ?? ({})

    // ── Whose colour ──
    readonly property string choice: String(root.options?.colour ?? "wallpaper")
    readonly property string cover: root.live ? String(MediaArtwork.displaySource ?? "") : ""
    readonly property bool singable: root.cover.length > 0 && MprisController.activePlayer !== null
    readonly property string source: root.choice === "accent" ? "accent"
        : root.choice === "song" && root.singable ? "song"
        : "wallpaper"
    readonly property string wallpaper: Wallpapers.stillUrlFor(String(Wallpapers.internalPreviewPath || Wallpapers.effectiveWallpaperPath || ""))
    function plainFile(url: string): string { return url.replace(/^(file:.*)\?.*$/, "$1") }
    // The picture that melts into the page.
    readonly property string art: root.source === "song" ? root.plainFile(root.cover) : root.wallpaper
    readonly property var sources: ["wallpaper"].concat(root.singable ? ["song"] : [], ["accent"])
    function pick(source: string): void { Config.setNestedValue("iris.album.colour", source) }
    // How much of the picture's colour the page takes, 0..1.
    readonly property real strength: Math.max(0, Math.min(100, Number(root.options?.strength ?? 60))) / 100

    // ── Its light ──
    readonly property string schemeAsked: String(Config.options?.iris?.appearance?.scheme ?? "auto")
    readonly property string held: root.schemeAsked === "dark" ? "dark" : ["light", "ink"].includes(root.schemeAsked) ? "light" : ""
    // The mode a picture gives the shell, for the apps and the shared panels; empty when a scheme or the system decides.
    readonly property string mode: !root.live || root.held !== "" || root.source === "accent" ? "" : root.light ? "light" : "dark"
    // The person's accent, before any face: read from the solve itself.
    readonly property color accentSeed: Qt.color(IrisWashi.solvedPalette(root.held === "light" ? "light" : "dark")?.accentFill ?? "#5e9eff")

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
    ColorQuantizer {
        id: songSwatches
        source: root.live && root.singable && root.source !== "song" ? root.plainFile(root.cover) : ""
        depth: 3
        rescaleSize: 64
    }
    // [lightness, a, b, second hue, leading hue, its voice] of the page a picture asks for. Its colours come as halves of halves, each of as many
    // pixels: the side of the light most of them are on is the page's, and what they share there is its colour.
    function pageOf(colours: var, held: string): var {
        const all = Array.from(colours ?? []).map(c => IrisStyle.oklchOf(c))
        if (all.length === 0) return null
        const pale = all.filter(c => c[0] >= 0.6)
        const lightSide = pale.length * 2 >= all.length
        const light = held === "" ? lightSide : held === "light"
        const side = lightSide ? pale : all.filter(c => c[0] < 0.6)
        const mean = side.reduce((sum, c) => sum + c[0], 0) / side.length
        // The hue most of the colour gathers round; two far apart never average into grey.
        const gather = from => {
            let best = [0, 0, 0]
            for (const one of from) {
                let a = 0, b = 0, weight = 0
                for (const other of from) {
                    const turn = Math.abs(((other[2] - one[2] + 540) % 360) - 180)
                    const near = Math.exp(-(turn * turn) / 1800) // iris-literal: a hue's neighbourhood, some thirty degrees
                    a += near * other[1] * Math.cos(other[2] * Math.PI / 180)
                    b += near * other[1] * Math.sin(other[2] * Math.PI / 180)
                    weight += near
                }
                if (Math.hypot(a, b) > Math.hypot(best[0], best[1])) best = [a, b, weight]
            }
            return best
        }
        const best = gather(side)
        const hue = Math.atan2(best[1], best[0]) * 180 / Math.PI
        const other = gather(all.filter(c => c[1] > 0.035 && Math.abs(((c[2] - hue + 540) % 360) - 180) > 40)) // iris-literal: far enough round to be another colour
        const second = Math.hypot(other[0], other[1]) > 0.03 ? Math.atan2(other[1], other[0]) * 180 / Math.PI : hue
        const chroma = Math.hypot(best[0], best[1]) / Math.max(1, best[2])
        // A near-grey page (cream, slate) with one strong colour in it: that colour speaks, the page's own hue is second.
        const led = second !== hue && chroma < 0.035 // iris-literal: under it a hue is a cast, not a colour
        const loud = led ? 1 : Math.min(1, chroma / 0.022) // iris-literal: a hue at full voice, none where the picture has none
        const most = (light ? 0.075 : 0.068) * (0.2 + 1.35 * root.strength) // iris-literal: muted, a page and not a poster
        const kept = Math.min(most, chroma) / Math.max(1e-6, Math.hypot(best[0], best[1]))
        // iris-literal: a paper page and a night one, as light and as dark as the picture lets them
        const l = light ? (lightSide ? Math.max(0.85, Math.min(0.945, mean)) : 0.9) : lightSide ? 0.27 : Math.max(0.215, Math.min(0.345, mean))
        return [l, best[0] * kept, best[1] * kept, led ? hue : second, led ? second : hue, loud]
    }
    readonly property real plainLight: root.held === "light" || root.held === "" && !Appearance.m3colors.darkmode ? 0.9 : 0.235 // iris-literal: the accent's page, paper or night
    readonly property var page: {
        if (root.source !== "accent") return root.pageOf(swatches.colors, root.held)
        const c = IrisStyle.oklchOf(root.accentSeed)
        const chroma = Math.min(0.066, c[1] * 0.6) * (0.2 + 1.35 * root.strength) // iris-literal: the accent's hue, muted to a page
        return [root.plainLight, chroma * Math.cos(c[2] * Math.PI / 180), chroma * Math.sin(c[2] * Math.PI / 180), c[2], c[2], Math.min(1, chroma / 0.022)] // iris-literal: a grey accent has no voice
    }
    // Held while a picture is read, so the page never blinks grey between two.
    property var held4: [0.235, 0, 0, 0, 0, 0]
    readonly property bool light: root.held4[0] >= 0.6
    onPageChanged: root.settle()
    onLiveChanged: root.settle()
    function settle(): void {
        if (!root.live || !root.page) return
        root.held4 = root.page
        root.l = root.page[0]
        root.a = root.page[1]
        root.b = root.page[2]
        root.day = root.page[0] >= 0.6 ? 1 : 0
    }

    // ── Turning ──
    property var flows: ({})
    readonly property bool flowing: GlobalStates.widgetEditMode || Object.keys(root.flows).length > 0
    function flow(host: string, on: bool): void {
        const next = Object.assign({}, root.flows)
        if (on) next[host] = true
        else delete next[host]
        root.flows = next
    }
    property real l: 0.235
    property real a: 0
    property real b: 0
    property real day: 0
    component Turn: NumberAnimation { duration: IrisStyle.duration(620); easing.type: Easing.InOutQuad }
    Behavior on l { enabled: root.live && root.flowing; Turn {} }
    Behavior on a { enabled: root.live && root.flowing; Turn {} }
    Behavior on b { enabled: root.live && root.flowing; Turn {} }
    Behavior on day { enabled: root.live && root.flowing; Turn {} }

    // ── The ladder ──
    // Every colour of a page: its ground, a well in it, a plate on it, a key on it and under the hand, what floats over it,
    // the one solid key with its ink, the three inks, a line, and the page's hue at full voice (and its second's).
    function ladder(l: real, a: real, b: real, day: real, second: real, lead: real, loudness: real): var {
        const turn = Math.atan2(b, a) * 180 / Math.PI
        const chroma = Math.hypot(a, b)
        const mix = (night, paper) => night + (paper - night) * day
        const tint = (light, share) => IrisStyle.oklch(Math.max(0, Math.min(1, light)), chroma * share, turn)
        // An ink's lightness for a contrast on a step of the page (luminance is close to the cube of OKLab's lightness).
        const inkOn = (step, contrast) => {
            const y = Math.pow(step, 3) + 0.05
            return mix(Math.cbrt(Math.min(1, contrast * y - 0.05)), Math.cbrt(Math.max(0, y / contrast - 0.05)))
        }
        // iris-literal: the ladder's steps, measured on the album page it follows
        const cardL = l + mix(0.045, 0.038), keyL = l + mix(0.092, -0.052)
        const ink = tint(mix(0.97, 0.2), mix(0.25, 0.7))
        const voice = 0.135 * loudness // iris-literal: a hue at full voice
        const loud = (light, hue) => IrisStyle.oklch(light, voice, hue)
        const mark = Math.max(inkOn(keyL, 4.6), mix(0.8, 0)) // iris-literal: a mark reads as text on a key
        const paperMark = Math.min(inkOn(keyL, 4.6), 0.5)
        const markL = day > 0.5 ? paperMark : mark
        return {
            light: day > 0.5,
            ground: tint(l, 1), deep: tint(l - mix(0.045, 0.045), mix(1, 1.1)),
            card: tint(cardL, mix(1.05, 0.7)), key: tint(keyL, 1.1), hover: tint(l + mix(0.142, -0.095), 1.15),
            glass: tint(l + mix(0.1, 0.065), mix(1, 0.55)),
            solid: tint(mix(0.955, 0.165), mix(0.35, 0.6)), solidInk: tint(mix(0.2, 0.965), mix(0.9, 0.35)),
            ink: ink, ink2: tint(inkOn(mix(cardL, l), 7), 0.7), ink3: tint(inkOn(mix(cardL, l), 4.7), 0.75),
            line: Qt.alpha(ink, mix(0.12, 0.14)),
            spark: loud(markL, lead), spark2: loud(markL, second),
            voice: loud(mix(0.72, 0.52), lead), voiceInk: tint(mix(0.18, 0.98), 0.5),
            wash: tint(l + mix(0.1, -0.075), 1.5), washInk: loud(day > 0.5 ? 0.36 : 0.9, lead),
            danger: IrisStyle.oklch(inkOn(keyL, 4.7), 0.15, 25), warning: IrisStyle.oklch(inkOn(keyL, 4.7), 0.13, 75),
            success: IrisStyle.oklch(inkOn(keyL, 4.7), 0.13, 150),
            shadow: Qt.alpha(tint(mix(0.04, 0.2), 1), mix(0.44, 0.2))
        }
    }
    readonly property var now: root.ladder(root.l, root.a, root.b, root.day, root.held4[3], root.held4[4], root.held4[5])
    // The palette one picture gives, for a surface that wears its own (the player wears its cover's).
    // As light or as dark as the shell, so whatever else stands on it keeps its ink.
    function sheetOf(colours: var): var {
        const p = root.pageOf(colours, root.light ? "light" : "dark")
        return p ? root.ladder(p[0], p[1], p[2], p[0] >= 0.6 ? 1 : 0, p[3], p[4], p[5]) : root.now
    }
    readonly property var song: root.singable && root.source !== "song" ? root.sheetOf(songSwatches.colors) : root.now

    readonly property color ground: root.now.ground
    readonly property color deep: root.now.deep
    readonly property color card: root.now.card
    readonly property color key: root.now.key
    readonly property color hover: root.now.hover
    readonly property color glass: root.now.glass
    readonly property color solid: root.now.solid
    readonly property color solidInk: root.now.solidInk
    readonly property color ink: root.now.ink
    readonly property color ink2: root.now.ink2
    readonly property color ink3: root.now.ink3
    readonly property color line: root.now.line
    readonly property color spark: root.now.spark
    readonly property color spark2: root.now.spark2
    readonly property color danger: root.now.danger
    readonly property color shadow: root.now.shadow
    // The page's hue at full voice, for a fill and not for words.
    readonly property color voice: root.now.voice
    readonly property color voiceInk: root.now.voiceInk

    // ── What the shell wears ──
    readonly property var still: root.ladder(root.held4[0], root.held4[1], root.held4[2], root.light ? 1 : 0, root.held4[3], root.held4[4], root.held4[5])
    // The page's other light, same hue: what stands on a picture whichever way the shell is (light words over art).
    readonly property var turned: root.ladder(root.light ? 0.235 : 0.9, root.held4[1], root.held4[2], root.light ? 0 : 1, root.held4[3], root.held4[4], root.held4[5]) // iris-literal: a night page and a paper one
    readonly property var rolesDark: root.rolesOf(root.light ? root.turned : root.still)
    readonly property var rolesLight: root.rolesOf(root.light ? root.still : root.turned)
    function rolesOf(page: var): var {
        return ({
            surface: page.ground, surfaceHigh: page.card, surfaceHighest: page.key,
            text: page.ink, textSecondary: page.ink2, textTertiary: page.ink3, fillInk: page.ink,
            accent: page.spark, onAccent: page.solidInk, accentFill: page.voice, onAccentFill: page.voiceInk,
            accentContainer: page.wash, onAccentContainer: page.washInk,
            highlight: page.spark2, onHighlight: page.solidInk, highlightFill: page.spark2, onHighlightFill: page.solidInk,
            success: page.success, warning: page.warning, danger: page.danger
        })
    }
    // The controls inside a page of options are Prism's: they wear the same ladder (PrismTheme.tones).
    readonly property var sheet: root.live ? root.now : null
}
