.pragma library

// The window rule that puts Niri's own blur behind a window, dressed as the bar's glass.

// Niri draws a blur, a saturation, a grain, a flat colour and a line around the window, not a material's shape. So each
// material is told apart by those, in NiHiL's order (smoke, frost, fluted, prism, glass, liquid, blur): how much light is
// in the tint, for prism and liquid the highlight's colour, how dense the tint is beside the pane's, the grain, the
// colours behind it, and how bright its edge is where the light falls on it, at the upper left, and across from there.
const looks = [
    { light: 0, dense: 1.12, noise: 0.02, saturation: 1.1, rim: [0.22, 0.04] },
    { light: 0.2, dense: 1, noise: 0.12, saturation: 1.1, rim: [0.34, 0.12] },
    { light: 0.09, dense: 0.95, noise: 0.05, saturation: 1.6, rim: [0.3, 0.06] },
    { light: 0.16, dense: 0.95, noise: 0.02, saturation: 2, coloured: true, rim: [0.7, 0.7], spectrum: true },
    { light: 0.03, dense: 1.05, noise: 0, saturation: 0.7, rim: [0.4, 0.08] },
    { light: 0.1, dense: 1.1, noise: 0, saturation: 1.2, coloured: true, rim: [0.85, 0.3] },
    { light: 0, dense: 1, noise: 0, saturation: 1.5, rim: [0.22, 0.04] }
]
// Where the pane shows through other windows, only the mouse and the overview bring Niri's blur, and what is behind it is the wallpaper as
// it is behind the pane. There the measure is the pane itself: these are fitted to its colours before and after a drag. A
// liquid pane hardly blurs, and Niri has one strength of blur for all it draws: for that long all of it is as light.
const drags = [
    { light: 0, dense: 0.88, noise: 0.02, saturation: 1.33 },
    { light: 0.03, dense: 1.04, noise: 0.06, saturation: 1.3 },
    { light: 0, dense: 0.84, noise: 0.02, saturation: 1.31 },
    { light: 0, dense: 0.88, noise: 0.01, saturation: 1.33 },
    { light: 0, dense: 0.86, noise: 0, saturation: 0.87 },
    { light: 0.1, dense: 1.25, noise: 0, saturation: 1.6, blur: "passes 2; offset 1" },
    { light: 0, dense: 0.88, noise: 0, saturation: 1.33 }
]

function hex(part) { return Math.round(Math.max(0, Math.min(1, part)) * 255).toString(16).padStart(2, "0") }
function exactly(text) { return "^" + text.replace(/[\\^$.*+?()[\]{}|]/g, "\\$&") + "$" }
function sayable(text) { return text.length > 0 && !/"#|[\u0000-\u001f]/.test(text) }

// `windows` are those Niri is to put on glass and `others` the ones of the same apps it is not to: { app, title,
// floating }. A rule cannot name a window, so where both are of one app the titles tell them apart.
function matchesOf(windows, others) {
    const lines = windows.filter(window => sayable(window.app)).map(window => {
        const shared = others.some(other => other.app === window.app && other.floating === window.floating)
        return 'match app-id=r#"' + exactly(window.app) + '"#'
            + (shared && sayable(window.title) ? ' title=r#"' + exactly(window.title) + '"#' : "") + " is-floating=" + window.floating
    })
    return Array.from(new Set(lines))
}

// `tint` is the pane's colour ({ r, g, b, a }), `highlight` the bar's. A shadow with no softness is a flat colour over the
// blur, and it goes where the window goes. A tiled window only gets here while the mouse carries it: Niri draws no blur
// of other windows then, only the wallpaper's (xray), which is what its pane showed. `through` are the apps that see the
// pane through whatever is between: xray without a blur is the background layer as it is.
function text(windows, others, tint, highlight, material, through) {
    const seen = (through || []).filter(sayable)
    const always = seen.length === 0 ? "" : "window-rule {\n" + seen.map(app => '    match app-id=r#"' + exactly(app) + '"#\n').join("")
        + "    background-effect { blur false; xray true; noise 0; saturation 1; }\n}\n"
        // What Niri shows this way cannot look through anything itself: the panes' own blur has to be of what is under them.
        + 'layer-rule {\n    match namespace="^quickshell:zen-surface$"\n    background-effect { xray false; }\n}\n'
    const look = Object.assign({}, looks[material] || looks[0], seen.length > 0 ? drags[material] || drags[0] : {})
    const part = key => tint[key] + ((look.coloured ? highlight[key] : 1) - tint[key]) * look.light
    const colour = "#" + hex(part("r")) + hex(part("g")) + hex(part("b")) + hex(tint.a * look.dense)
    // Prism's edge runs through the spectrum: the long way round the hues from red to violet.
    const ends = look.spectrum ? ["#ff5a5a", "#b45aff"] : ["#ffffff", "#ffffff"] // literal: light, and its spectrum
    const rim = 'from="' + ends[0] + hex(look.rim[0]) + '" to="' + ends[1] + hex(look.rim[1]) + '" angle=135'
        + (look.spectrum ? ' in="oklch longer hue"' : "")
    const rules = [true, false].map(floating => {
        const matches = matchesOf(windows.filter(window => window.floating === floating), others)
        if (matches.length === 0) return ""
        return "window-rule {\n" + matches.map(line => "    " + line + "\n").join("")
            + "    background-effect { blur true; xray " + (!floating || seen.length > 0) + "; noise " + look.noise + "; saturation " + look.saturation + "; }\n"
            + "    draw-border-with-background false\n    focus-ring {\n        on\n        width 1\n        active-gradient " + rim + "\n    }\n"
            + "    shadow {\n        on\n        draw-behind-window true\n        softness 0\n        spread 0\n        offset x=0 y=0\n"
            + '        color "' + colour + '"\n        inactive-color "' + colour + '"\n    }\n}\n'
    }).join("")
    return "// Written by Zen Surface, for the windows its glass is behind. It goes when Zen Surface is removed.\n" + always + rules
        + (rules.length > 0 && look.blur ? "blur { " + look.blur + "; }\n" : "")
}

// Whether a Niri config takes the rule in: a line that includes it, not one that is commented out.
function included(config) {
    return /^[ \t]*include\b[^\n]*zen-surface\/niri\.kdl"/m.test(config)
}
