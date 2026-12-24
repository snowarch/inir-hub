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
// `roles` is what the whole shell wears through the palette (IrisWashi). It changes in one step, inside a turn of the whole
// shell (Recolour), which dissolves the old colours into the new. Nothing here reads a role of IrisStyle: it would loop.
Singleton {
    id: root

    readonly property bool worn: Plugins.active === "iris"
    readonly property bool live: root.worn && IrisDesign.album
    readonly property var options: Config.options?.iris?.album ?? ({})

    // ── Whose colour ──
    // An accent that is itself taken from the wallpaper is the wallpaper: the page reads the whole picture, not one colour of it.
    readonly property bool accentIsPicture: IrisStyle.accentChoice === "wallpaper"
    readonly property string choice: {
        const chosen = String(root.options?.colour ?? "wallpaper")
        return chosen === "accent" && root.accentIsPicture ? "wallpaper" : chosen
    }
    readonly property string cover: root.live ? String(MediaArtwork.displaySource ?? "") : ""
    readonly property bool singable: root.cover.length > 0 && MprisController.activePlayer !== null
    readonly property string source: root.choice === "accent" ? "accent"
        : root.choice === "song" && root.singable ? "song"
        : "wallpaper"
    readonly property string wallpaper: Wallpapers.stillUrlFor(String(Wallpapers.internalPreviewPath || Wallpapers.effectiveWallpaperPath || ""))
    function plainFile(url: string): string { return url.replace(/^(file:.*)\?.*$/, "$1") }
    // The picture that melts into the page.
    readonly property string art: root.source === "song" ? root.plainFile(root.cover) : root.wallpaper
    readonly property var sources: ["wallpaper"].concat(root.singable ? ["song"] : [], root.accentIsPicture ? [] : ["accent"])
    function pick(source: string): void { Config.setNestedValue("iris.album.colour", source) }
    // How much of the picture's colour the page takes, 0..1.
    readonly property real strength: Math.max(0, Math.min(100, Number(root.options?.strength ?? 20))) / 100
    // The most colour a paper and a night may hold at a strength: at rest it is a matte stock with a cast one can name,
    // cream, clay, slate (0.02, what Music's own pages measure); all the way up it is a coloured sheet, still matte.
    function stock(light: bool, strength: real): real { return light ? 0.009 + 0.055 * strength : 0.007 + 0.045 * strength } // iris-literal: OKLCH chroma, measured on Music's pages
    // Whether what a widget draws in light shines on the black round it.
    readonly property bool shines: root.options?.glow ?? false
    // The same for the light a page stands in: low down a breath, and it opens up towards the top.
    readonly property real tinge: 0.12 + 1.4 * Math.pow(root.strength, 1.5) // iris-literal: the curve of that share
    // What wears a cover of its own wears it whole: there the colour is the content.
    readonly property real sung: Math.max(root.strength, 0.42) // iris-literal: a cover's share of its own page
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
        depth: 4
        rescaleSize: 96
    }
    ColorQuantizer {
        id: songSwatches
        source: root.live && root.singable && root.source !== "song" ? root.plainFile(root.cover) : ""
        depth: 4
        rescaleSize: 96
    }
    // [lightness, a, b, second hue, leading hue, its voice, how much of its light shows] of the page a picture asks for. Its colours come as halves of halves, each of as many
    // pixels: the side of the light most of them are on is the page's, and its colour is the one they gather round. The
    // other side has a say, and a warm colour a louder one: a car in the dusk is the picture, the dusk is its air.
    function pageOf(colours: var, held: string, strength: real, air: real): var {
        const all = Array.from(colours ?? []).map(c => IrisStyle.oklchOf(c))
        if (all.length === 0) return null
        const pale = all.filter(c => c[0] >= 0.6)
        const lightSide = pale.length * 2 >= all.length
        const light = held === "" ? lightSide : held === "light"
        const own = c => (c[0] >= 0.6) === lightSide
        const side = all.filter(own)
        const mean = side.reduce((sum, c) => sum + c[0], 0) / side.length
        const warmth = hue => 1 + 0.9 * Math.exp(-Math.pow((((hue - 55) % 360 + 540) % 360 - 180) / 48, 2)) // iris-literal: skin, wood, lamp light, sunset
        // The hue most of the colour gathers round; two far apart never average into grey.
        const gather = from => {
            let best = [0, 0, 0, 0]
            for (const one of from) {
                let a = 0, b = 0, weight = 0
                for (const other of from) {
                    const turn = Math.abs(((other[2] - one[2] + 540) % 360) - 180)
                    const near = Math.exp(-(turn * turn) / 1800) * (own(other) ? 1 : 0.7) // iris-literal: a hue's neighbourhood, some thirty degrees
                    a += near * other[1] * Math.cos(other[2] * Math.PI / 180)
                    b += near * other[1] * Math.sin(other[2] * Math.PI / 180)
                    weight += near
                }
                const say = Math.hypot(a, b) * warmth(Math.atan2(b, a) * 180 / Math.PI)
                if (say > best[3]) best = [a, b, weight, say]
            }
            return best
        }
        const best = gather(all)
        const hue = Math.atan2(best[1], best[0]) * 180 / Math.PI
        const other = gather(all.filter(c => c[1] > 0.035 && Math.abs(((c[2] - hue + 540) % 360) - 180) > 40)) // iris-literal: far enough round to be another colour
        // A cold hue is let further into the stock than a warm one: a blue sheet at a cream one's strength reads as a screen, not paper.
        const coldness = h => 0.5 - 0.5 * Math.cos((h - 65) * Math.PI / 180)
        // A cold picture with a warm colour in it (a dusk with its lamps, a sea with a face) is printed on the warm one: the
        // stock is its skin or its light, and the cold speaks as the ink of its marks.
        const warm = gather(all.filter(c => c[1] > 0.008 && coldness(c[2]) < 0.35)) // iris-literal: more than a grey, from rose to olive
        const warmed = coldness(hue) > 0.5 && Math.hypot(warm[0], warm[1]) > 0.15 * Math.hypot(best[0], best[1]) // iris-literal: enough of it to be seen
        const second = warmed ? Math.atan2(warm[1], warm[0]) * 180 / Math.PI : Math.hypot(other[0], other[1]) > 0.03 ? Math.atan2(other[1], other[0]) * 180 / Math.PI : hue
        const chroma = Math.hypot(best[0], best[1]) / Math.max(1, best[2])
        // A near-grey page (cream, slate) with one strong colour in it: that colour speaks, the page's own hue is second.
        const led = !warmed && second !== hue && chroma < 0.035 // iris-literal: under it a hue is a cast, not a colour
        const from = warmed ? warm : best
        const loud = led || warmed ? 1 : Math.min(1, chroma / 0.022) // iris-literal: a hue at full voice, none where the picture has none
        const most = root.stock(light, strength)
        const cold = warmed ? 0 : coldness(hue)
        const kept = Math.min(most, warmed ? Math.max(0.013, Math.hypot(warm[0], warm[1]) / Math.max(1, warm[2])) : chroma) * (1 - (light ? 0.5 : 0.35) * cold) / Math.max(1e-6, Math.hypot(from[0], from[1])) // iris-literal: how far
        // A picture with no colour still gets a stock and not a grey: a grey sheet reads as dirt, a warm one as paper.
        const plain = 0.006 * (1 - Math.min(1, chroma / 0.03)) + (light ? 0.006 : 0.003) * cold // iris-literal: the warmth of uncoated paper
        // iris-literal: a stone paper under cream cards by day, a matte black that is never a hole by night
        const l = light ? (lightSide ? Math.max(0.892, Math.min(0.918, 0.85 + mean * 0.07)) : 0.905) : lightSide ? 0.185 : Math.max(0.16, Math.min(0.185, 0.12 + mean * 0.18))
        // Rose is drawn toward cream: at a paper's lightness a red is a pink sheet, and the warmth it stands for is the lamp's.
        const toward = Math.atan2(from[1], from[0]) * 180 / Math.PI
        const rosy = Math.max(0, Math.min(1, 1 - Math.abs(toward - 5) / 65)) // iris-literal: from magenta to amber
        const cast = (toward + (86 - toward) * rosy * (warmed ? 0.95 : 0.5) * (light ? 1 : 0.7)) * Math.PI / 180 // iris-literal: how far it goes
        const depth = Math.hypot(from[0], from[1]) * kept
        return [l, depth * Math.cos(cast) + plain * 0.17, depth * Math.sin(cast) + plain * 0.98, led ? hue : second, led ? second : hue, loud, Math.min(1, air)]
    }
    readonly property real plainLight: root.held === "light" || root.held === "" && !Appearance.m3colors.darkmode ? 0.905 : 0.172 // iris-literal: the accent's page, paper or night
    readonly property var page: {
        if (root.source !== "accent") return root.pageOf(swatches.colors, root.held, root.source === "song" ? root.sung : root.strength, root.source === "song" ? 0.9 : root.tinge)
        const c = IrisStyle.oklchOf(root.accentSeed)
        const chroma = Math.min(root.stock(root.plainLight > 0.5, root.strength), c[1] * 0.6) // iris-literal: the accent's hue, muted to a page
        return [root.plainLight, chroma * Math.cos(c[2] * Math.PI / 180), chroma * Math.sin(c[2] * Math.PI / 180), c[2], c[2], Math.min(1, c[1] / 0.04), Math.min(1, root.tinge)] // iris-literal: a grey accent has no voice
    }
    // Held while a picture is read, so the page never blinks grey between two.
    property var held4: [0.172, 0, 0, 0, 0, 0, 0]
    property string settled: ""
    readonly property bool light: root.held4[0] >= 0.6
    onPageChanged: root.settle()
    onLiveChanged: root.settle()
    function settle(): void {
        if (!root.live || !root.page) return
        const next = root.page
        const cause = [root.source, root.art, root.held].join("|")
        const wear = () => { root.held4 = next; root.settled = cause }
        // The strength under someone's finger follows it; another picture is a turn of the shell.
        if (cause === root.settled) wear()
        else Recolour.turn("iris.tone", wear)
    }

    // iris-literal: [hue, lightness, chroma] of the HIG's system colours on black, 2025-06 values
    readonly property var pigments: [[16, 0.66, 0.232], [25, 0.66, 0.225], [57, 0.76, 0.167], [95, 0.88, 0.182], [147, 0.76, 0.208], [182, 0.8, 0.143],
        [203, 0.79, 0.134], [222, 0.81, 0.135], [251, 0.65, 0.192], [275, 0.64, 0.193], [322, 0.66, 0.279]]
    // Where a hue stands between its two neighbours there: [lightness, chroma].
    function pigmentAt(hue: real): var {
        const all = root.pigments
        const next = all.findIndex(entry => entry[0] >= hue)
        const b = all[next < 0 ? 0 : next], a = all[(next <= 0 ? all.length : next) - 1]
        const t = ((hue - a[0] + 360) % 360) / Math.max(1, (b[0] - a[0] + 360) % 360)
        return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
    }

    // ── The ladder ──
    // Every colour of a page: its ground, a well in it, a plate on it, a key on it and under the hand, what floats over it,
    // the one solid key with its ink, the three inks, a line, and the page's hue at full voice (and its second's).
    function ladder(l: real, a: real, b: real, day: real, second: real, lead: real, loudness: real, air: real): var {
        const turn = Math.atan2(b, a) * 180 / Math.PI
        const chroma = Math.hypot(a, b)
        const mix = (night, paper) => night + (paper - night) * day
        const tint = (light, share) => IrisStyle.oklch(Math.max(0, Math.min(1, light)), chroma * share, turn)
        // An ink's lightness for a contrast on a step of the page (luminance is close to the cube of OKLab's lightness).
        const inkOn = (step, contrast) => {
            const y = Math.pow(step, 3) + 0.05
            return mix(Math.cbrt(Math.min(1, contrast * y - 0.05)), Math.cbrt(Math.max(0, y / contrast - 0.05)))
        }
        // iris-literal: the ladder's steps. By day a card is cream on the stone and a key is pressed into it; at night height
        // is light, and each step has to read across a room: a plate, a key on it, the key under the hand.
        const cardL = l + mix(0.052, 0.05), keyL = l + mix(0.112, -0.068)
        // The ink is the paper's own, never black or white, and a second line is the same ink let into the paper: how Music
        // prints a page (text at 80 % over its ground), a step softer here for a desk's small type.
        const inkL = mix(0.945, 0.175), ink = tint(inkL, mix(1, 0.7))
        const faded = share => tint(inkL + (l - inkL) * share, 0.95)
        const voice = 0.1 * loudness // iris-literal: a hue spoken, not shouted: the black and the paper round it carry it
        const lit = (from, most) => from + (most - from) * (0.12 + 0.88 * air) // iris-literal: the least light a page keeps, so its black has depth
        // A mark is a pigment and not a light: each hue at its own lightness, with some half of the colour a screen could
        // give it, and never under what reads as text on a key.
        const loud = (light, hue) => IrisStyle.oklch(light, voice, hue)
        const spoken = hue => {
            const own = root.pigmentAt((hue % 360 + 360) % 360)
            const pigment = Math.min(day > 0.5 ? 0.105 : 0.088, own[1] * 0.6) * loudness // iris-literal: matte
            if (day > 0.5) return IrisStyle.oklch(Math.min(inkOn(keyL, 4.6), 0.5), pigment, hue)
            return IrisStyle.oklch(Math.max(inkOn(keyL, 5), Math.min(0.84, own[0] + 0.06)), pigment, hue) // iris-literal: a chalk's lightness
        }
        return {
            light: day > 0.5,
            ground: tint(l, 1), deep: tint(Math.max(0, l - mix(0.06, 0.045)), mix(1, 1.1)),
            card: tint(cardL, mix(1.05, 1.05)), key: tint(keyL, mix(1.1, 1.2)), hover: tint(l + mix(0.165, -0.11), mix(1.15, 1.25)),
            glass: tint(l + mix(0.085, 0.06), 1),
            // An app's window is a lighter sheet of the same stock, read for hours; by night one the shell's black stands off.
            window: tint(l + mix(0.045, 0.04), 0.8), sheet: tint(l + mix(0.085, 0.082), 0.6),
            // What acts, and what is on: the ink itself as a key, printed in the card's cream.
            solid: tint(mix(0.935, 0.17), mix(1.2, 0.7)), solidInk: tint(mix(0.18, cardL), 1),
            ink: ink, ink2: faded(mix(0.25, 0.27)), ink3: tint(inkOn(mix(cardL, l), 4.7), 0.9),
            line: Qt.alpha(ink, mix(0.13, 0.14)),
            spark: spoken(lead), spark2: spoken(second),
            wash: IrisStyle.oklch(l + mix(0.17, -0.075), voice * mix(0.36, 0.26), lead), washInk: loud(day > 0.5 ? 0.36 : 0.88, lead),
            // The page's air: its hues as light behind the words, brightest where nothing has to be read.
            glow: IrisStyle.oklch(lit(l, mix(0.45, 0.84)), mix(0.095, 0.06) * loudness * lit(0, 1), lead),
            glow2: IrisStyle.oklch(lit(l, mix(0.38, 0.87)), mix(0.08, 0.05) * loudness * lit(0, 1), second),
            danger: IrisStyle.oklch(inkOn(keyL, 4.7) + mix(0.04, 0), 0.145, 27), warning: IrisStyle.oklch(inkOn(keyL, 4.7) + mix(0.08, 0), mix(0.115, 0.1), 75),
            success: IrisStyle.oklch(inkOn(keyL, 4.7) + mix(0.08, 0), mix(0.11, 0.09), 150),
            shadow: Qt.alpha(tint(mix(0.04, 0.2), 1), mix(0.6, 0.2))
        }
    }
    readonly property var now: root.ladder(root.held4[0], root.held4[1], root.held4[2], root.light ? 1 : 0, root.held4[3], root.held4[4], root.held4[5], root.held4[6])
    // The palette one picture gives, for a surface that wears its own (the player wears its cover's).
    // As light or as dark as the shell, so whatever else stands on it keeps its ink.
    function sheetOf(colours: var): var {
        const p = root.pageOf(colours, root.light ? "light" : "dark", root.sung, 0.9)
        return p ? root.ladderOf(p) : root.now
    }
    function ladderOf(p: var): var { return root.ladder(p[0], p[1], p[2], p[0] >= 0.6 ? 1 : 0, p[3], p[4], p[5], p[6]) }
    readonly property var songRead: root.singable && root.source !== "song" && songSwatches.colors.length > 0 ? root.pageOf(songSwatches.colors, root.light ? "light" : "dark", root.sung, 0.9) : null
    property var songHeld: null
    onSongReadChanged: if (root.songRead) { const next = root.songRead; Recolour.turn("iris.song", () => root.songHeld = next) }
    readonly property var song: root.singable && root.source !== "song" && root.songHeld ? root.ladderOf(root.songHeld) : root.now

    readonly property color ground: root.now.ground
    readonly property color deep: root.now.deep
    readonly property color card: root.now.card
    readonly property color key: root.now.key
    // A pane that floats in a window or over the desktop's page (a sidebar, a tray, an inspector): half a card's step off
    // the ground at night, white paper by day, with the cards inside it still a step above.
    readonly property color pane: root.light ? root.card : Qt.tint(root.ground, Qt.alpha(root.card, 0.6)) // iris-literal: the half step
    // The chosen one of a few, side by side on a track of keys: a plate raised off it.
    readonly property color thumb: root.light ? root.now.sheet : Qt.tint(root.key, Qt.alpha(root.ink, 0.2)) // iris-literal: a segment's step off its track
    readonly property color hover: root.now.hover
    // A plate over the page's own light: at night a fixed one reads as a stain on it, so it lets the light through.
    readonly property color veil: root.light ? root.card : Qt.alpha(root.ink, 0.085) // iris-literal: a card's step, as light
    readonly property color veilHover: root.light ? root.key : Qt.alpha(root.ink, 0.13) // iris-literal: a key's step, as light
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
    readonly property color glow: root.now.glow
    readonly property color glow2: root.now.glow2

    // ── What the shell wears ──
    // The page's other light, same hue: what stands on a picture whichever way the shell is (light words over art).
    readonly property var turned: root.ladder(root.light ? 0.172 : 0.905, root.held4[1], root.held4[2], root.light ? 0 : 1, root.held4[3], root.held4[4], root.held4[5], root.held4[6]) // iris-literal: a night page and a paper one
    // What each kind of thing is known by: a phone's own set of hues ground to a matte pigment, all of one weight, so a list
    // of them is a set of chalks and none calls louder than the page. What warns keeps more of its colour.
    readonly property var hues: ({ blue: [252, 0.095], sky: [230, 0.08], teal: [198, 0.07], green: [150, 0.095], yellow: [88, 0.1], orange: [58, 0.115], red: [27, 0.145],
        pink: [5, 0.105], indigo: [275, 0.095], purple: [312, 0.095], lavender: [296, 0.075], gray: [95, 0.008] }) // iris-literal: [hue, chroma] in OKLCH
    function chalks(light: bool): var {
        const out = {}
        for (const name in root.hues) out[name] = IrisStyle.oklch(light ? 0.49 : name === "red" ? 0.7 : 0.78, root.hues[name][1], root.hues[name][0]) // iris-literal: one weight a scheme
        return out
    }
    readonly property var identities: ({ dark: root.chalks(false), light: root.chalks(true) })
    readonly property var rolesDark: root.light ? root.rolesOf(root.turned, root.now) : root.rolesOf(root.now, root.turned)
    readonly property var rolesLight: root.light ? root.rolesOf(root.now, root.turned) : root.rolesOf(root.turned, root.now)
    // What the apps wear: the same ladder under the names a theme writer reads. A window is the page, its cards and menus
    // the plates on it, its fields and dialogs the keys. The other page gives what stands inverted.
    function appsOf(page: var, other: var): var {
        const over = (c, share) => Qt.tint(page.window, Qt.alpha(c, share))
        const night = !page.light // iris-literal: by day the darkest step stops at a key, where the marks still read
        const roles = {
            background: page.window, surface: page.window, surfaceDim: page.deep, surfaceBright: night ? page.hover : page.sheet, surfaceVariant: page.key,
            surfaceContainerLowest: night ? page.ground : page.sheet, surfaceContainerLow: night ? page.card : page.sheet, surfaceContainer: page.glass,
            surfaceContainerHigh: night ? page.key : Qt.tint(page.window, Qt.alpha(page.key, 0.6)), surfaceContainerHighest: night ? page.hover : page.key,
            onBackground: page.ink, onSurface: page.ink, onSurfaceVariant: page.ink2, outline: page.ink3, outlineVariant: over(page.ink, 0.16),
            primary: page.spark, onPrimary: page.solidInk, primaryContainer: page.wash, onPrimaryContainer: page.washInk, surfaceTint: page.spark,
            secondary: page.ink2, onSecondary: page.solidInk, secondaryContainer: page.key, onSecondaryContainer: page.ink,
            tertiary: page.spark2, onTertiary: page.solidInk, tertiaryContainer: over(page.spark2, 0.2), onTertiaryContainer: page.ink,
            error: page.danger, onError: page.solidInk, errorContainer: over(page.danger, 0.2), onErrorContainer: page.ink,
            errorFill: page.danger, onErrorFill: page.solidInk,
            success: page.success, onSuccess: page.solidInk, successContainer: over(page.success, 0.2), onSuccessContainer: page.ink,
            inverseSurface: page.solid, inverseOnSurface: page.solidInk, inversePrimary: other.spark,
            shadow: "#000000", scrim: "#000000" // iris-literal: what is behind a sheet is unlit
        }
        const part = v => ("0" + Math.round(v * 255).toString(16)).slice(-2)
        for (const name in roles) { const c = Qt.color(roles[name]); roles[name] = "#" + part(c.r) + part(c.g) + part(c.b) }
        return roles
    }
    function rolesOf(page: var, other: var): var {
        return ({
            surface: page.ground, surfaceHigh: page.card, surfaceHighest: page.key,
            text: page.ink, textSecondary: page.ink2, textTertiary: page.ink3, fillInk: page.ink,
            accent: page.spark, onAccent: page.solidInk, accentFill: page.solid, onAccentFill: page.solidInk,
            accentContainer: page.wash, onAccentContainer: page.washInk,
            highlight: page.spark2, onHighlight: page.solidInk, highlightFill: page.spark2, onHighlightFill: page.solidInk,
            success: page.success, warning: page.warning, danger: page.danger, window: page.window, apps: root.appsOf(page, other),
            identity: root.identities[page.light ? "light" : "dark"]
        })
    }
    // The controls inside a page of options are Prism's: they wear the same ladder (PrismTheme.tones).
    readonly property var sheet: root.live ? root.now : null
}
