.pragma library

// How Zen's own window looks on the glass, written as the style sheet its userChrome.css takes in. `look` is what the
// options hold (Panel's zenLook). Zen's own variables are set where it has them, so its layout stays its own.

function clamp(value, from, to) { const n = Number(value); return isNaN(n) ? from : Math.min(to, Math.max(from, n)) }
function isColour(text) { return /^#[0-9a-f]{6}$/i.test(text) }

// An address for url("…"): a file's path, or one that starts with file, http or https. Anything else is no picture.
function address(text) {
    const said = String(text || "").trim()
    const full = said.startsWith("/") ? "file://" + said : said
    if (!/^(file|https?):\/\/\S/.test(full)) return ""
    return encodeURI(full).replace(/%25/g, "%").replace(/["'()\\\n]/g, sign => "%" + sign.charCodeAt(0).toString(16).padStart(2, "0"))
}

const paces = {
    quick: "0.15s cubic-bezier(0.2, 0.9, 0.3, 1.2)",
    smooth: "0.25s cubic-bezier(0.2, 0.9, 0.3, 1.3)",
    slow: "0.4s cubic-bezier(0.2, 0.9, 0.3, 1.5)",
    spring: "0.3s cubic-bezier(0.55, 0.7, 0.5, 1.55)"
}

const panels = "#tabbrowser-tabpanels"
const page = panels + " .browserSidebarContainer"

function windowOf(look) {
    const veil = clamp(look.veil, 0, 1).toFixed(2)
    const part = at => parseInt(look.colour.slice(at, at + 2), 16)
    const colour = isColour(look.colour) ? `rgb(${part(1)} ${part(3)} ${part(5)} / ${veil})`
        : `light-dark(rgb(250 250 252 / ${veil}), rgb(15 16 19 / ${veil}))` // literal: the tones the bar's glass is made of
    return `/* The window */
.zen-browser-generic-background {
    --zen-main-browser-background: ${colour} !important;
    --zen-main-browser-background-toolbar: var(--zen-main-browser-background) !important;
}
${look.dim ? "" : ":root { --inactive-titlebar-opacity: 1 !important; }\n"}`
}

// Zen lays a pale veil under every page that has no background, which looks like mist on glass.
function pageOf(look) {
    const under = look.page === "zen" ? "" : `${page} {
    --zen-transparent-browser-background: ${look.page === "flip" ? "light-dark(rgb(255 255 255 / 0.1), rgb(0 0 0 / 0.1))" : "transparent"} !important;
}
`
    const flat = look.shadow ? "" : `#zen-tabbox-wrapper,
${page}:not(.zen-glance-overlay) {
    box-shadow: none !important;
}
`
    const side = !look.sidebar ? "" : `#sidebar-box {
    background-color: transparent !important;
    box-shadow: none !important;
}
`
    // The page behind steps back, or both could be read at once.
    const glance = !look.glance ? "" : `.browserSidebarContainer.zen-glance-overlay {
    --zen-glance-browser-background: light-dark(rgb(255 255 255 / 0.5), rgb(0 0 0 / 0.45)) !important;
}
.browserSidebarContainer.zen-glance-background .browserStack {
    opacity: 0.12 !important;
    transition: opacity 0.2s ease-in-out;
}
`
    return "/* The page, and what opens beside and over it */\n" + under + flat + side + glance
}

// How far the whole page steps back while the address bar is open, 0 to 1. The blur comes late, so that a little leaves it
// legible.
function fadeOf(look) { return look.barFade ? clamp(look.barFadeBy, 0, 1) : 0 }

// The page behind the floating address bar, blurred as strongly as Niri blurs behind the bar's glass (NiHiL's materials
// measure as a gauss of 20 px). A backdrop-filter cannot: on a see-through page it lays the blur over the sharp text, which
// is still read. So the window's own picture is filtered: inside the bar's shape its blur takes the place of the picture. The
// shape is the bar itself, painted once more `down` pixels below its place, out of the window, and moved back up in here.
// The blur gives up some of its light (or dark), so what is written on it reads over a white page too.
const blurs = 20
function frostOf(down, dark, veil) {
    // White behind a dark bar comes out at 0.38, whatever the bar's own veil leaves to do: white text has 6:1 there.
    const keeps = dark ? Math.min(0.8, 0.36 / Math.max(0.01, 1 - veil)) : 0.68
    const tone = ["R", "G", "B"].map(part => `<feFunc${part} type="linear" slope="${keeps.toFixed(2)}" intercept="${dark ? 0 : 0.32}"/>`).join("")
    const svg = '<svg xmlns="http://www.w3.org/2000/svg"><filter id="f" x="0" y="0" width="1" height="1" color-interpolation-filters="sRGB">'
        + `<feOffset in="SourceGraphic" dy="${-down}"/><feComponentTransfer result="bar"><feFuncA type="linear" slope="12" intercept="-2"/></feComponentTransfer>`
        + `<feGaussianBlur in="SourceGraphic" stdDeviation="${blurs}"/><feColorMatrix type="saturate" values="1.3"/><feComponentTransfer>${tone}</feComponentTransfer>`
        + '<feComposite in2="bar" operator="in" result="frost"/><feComposite in="SourceGraphic" in2="bar" operator="out" result="page"/>'
        + '<feMerge><feMergeNode in="page"/><feMergeNode in="frost"/></feMerge></filter></svg>'
    return `url("data:image/svg+xml,${encodeURIComponent(svg)}#f")`
}
// How far below, by the window's height: past its end, and no farther than needed, for all of it is drawn.
const heights = [[0, 800], [800.02, 1100], [1100.02, 1450], [1450.02, 1800], [1800.02, 2200], [2200.02, 3000]]

// The address bar on glass. Zen lays an opaque sheet under it (its underlay), for its blur to work on a see-through window,
// and that sheet hides the glass. Where the bar floats in the middle of the window the sheet goes, and the page is blurred
// in its shape. Where it opens at the top instead, the sheet stays and the bar is frosted. Zen places the floating bar 166.5
// px above the middle and makes it half as wide as the window, or 62rem; said here in so many words, the two stay in step.
function barOf(look) {
    const by = fadeOf(look)
    const page = by <= 0 ? "" : `${panels} { transition: filter 0.25s ease-in-out; }
:root:has(#urlbar[breakout-extend]) ${panels} { filter: blur(${(14 * by * by).toFixed(1)}px) opacity(${(1 - 0.7 * by).toFixed(2)}); }
`
    const veil = clamp(look.barVeil, 0, 1)
    const middle = '#urlbar[breakout-extend][zen-floating-urlbar="true"]'
    const wide = "max(50vw, min(90vw, 62rem))"
    const frost = heights.map(([from, down]) => [true, false].map(dark => `@media (min-height: ${from}px) and (prefers-color-scheme: ${dark ? "dark" : "light"}) {
    :root:has(${middle}) #zen-main-app-wrapper { --zen-surface-down: ${down}px; filter: ${frostOf(down, dark, veil)}; }
}
`).join("")).join("")
    const glass = !look.bar ? "" : `#zen-urlbar-underlay { background-color: light-dark(rgb(250 250 252), rgb(15 16 19)) !important; }
#urlbar[breakout-extend] .urlbar-background {
    background-color: light-dark(rgb(250 250 252 / ${Math.max(veil, 0.75).toFixed(2)}), rgb(15 16 19 / ${Math.max(veil, 0.65).toFixed(2)})) !important;
    backdrop-filter: blur(40px) saturate(1.4) !important;
}
${middle} {
    translate: none !important;
    left: calc((100vw - ${wide}) / 2) !important;
    width: ${wide} !important;
}
:root:has(${middle}) {
    #zen-urlbar-underlay { display: none !important; }
    #zen-main-app-wrapper::after {
        content: "";
        position: fixed;
        left: calc((100vw - ${wide}) / 2);
        top: calc(50vh - 166.5px + var(--zen-surface-down));
        width: ${wide};
        height: 333px;
        background: -moz-element(#urlbar) no-repeat 0 0;
        pointer-events: none;
    }
}
${frost}${middle} .urlbar-background {
    background-color: light-dark(rgb(250 250 252 / ${Math.max(veil, 0.55).toFixed(2)}), rgb(15 16 19 / ${veil.toFixed(2)})) !important;
    box-shadow: inset 0 0 0 1px light-dark(rgb(255 255 255 / 0.5), rgb(255 255 255 / 0.12)) !important;
    backdrop-filter: none !important;
}
#urlbar[breakout-extend] .urlbarView-row[selected] {
    --zen-selected-bg: light-dark(rgb(0 0 0 / 0.1), rgb(255 255 255 / 0.14)) !important;
    --zen-selected-color: light-dark(rgb(0 0 0 / 0.75), rgb(255 255 255 / 0.8)) !important;
    background-color: var(--zen-selected-bg) !important;
    & * { color: light-dark(rgb(0 0 0 / 0.85), white) !important; }
}
` // literal: the glass's tones, and what is read on them
    return page + glass === "" ? "" : "/* The address bar */\n" + page + glass
}

function pictureOf(look) {
    const url = address(look.picture)
    if (url.length === 0 || (look.pictureWhen !== "full" && look.pictureWhen !== "always")) return ""
    const blur = clamp(look.pictureBlur, 0, 60)
    // Reaching past the window by twice the blur, so its edges do not fade.
    const rule = `#main-window::before {
    content: "";
    position: fixed;
    inset: ${-2 * blur}px;
    z-index: -1;
    pointer-events: none;
    background: url("${url}") center / cover no-repeat;
    opacity: ${clamp(look.pictureOpacity, 0, 1).toFixed(2)};
    filter: blur(${blur}px);
}
`
    return "/* A picture behind it all */\n" + (look.pictureWhen === "full" ? "@media (display-mode: fullscreen) {\n" + rule + "}\n" : rule)
}

function logoOf(look) {
    const url = address(look.logo)
    if (url.length === 0 || !["plain", "grey", "turned"].includes(look.logoStyle)) return ""
    const where = `:root:has(.tabbrowser-tab[zen-empty-tab][selected]) ${panels} .deck-selected .browserStack`
    const grey = look.logoStyle === "plain" ? "" : "    filter: grayscale(1);\n"
    return `/* An empty tab */
${where} {
    background: url("${url}") center / ${Math.round(clamp(look.logoSize, 16, 1000))}px no-repeat !important;
    opacity: ${clamp(look.logoOpacity, 0, 1).toFixed(2)};
${grey}}
` + (look.logoStyle !== "turned" ? "" : `@media (prefers-color-scheme: light) {
    ${where} { filter: grayscale(1) invert(1); }
}
`)
}

// In compact mode Zen's sidebar floats over the page. Clear, it needs the page out of its way: pushed aside, or cut there.
function compactOf(look) {
    if (look.compact !== "push" && look.compact !== "mask") return ""
    const width = Math.round(clamp(look.compactWidth, 80, 600)), room = width + 10
    const out = `:root[zen-compact-mode="true"]:has(#navigator-toolbox:is([zen-has-hover], [zen-user-show], [has-popup-menu], [zen-has-empty-tab], [flash-popup], [movingtab], [zen-compact-mode-active]))`
    const left = out + `:not([zen-right-side="true"])`, right = out + `[zen-right-side="true"]`
    const cut = to => `mask-image: linear-gradient(to ${to}, transparent ${room}px, black ${room}px) !important;`
    return `/* The compact sidebar */
:root[zen-compact-mode="true"] #navigator-toolbox {
    --zen-sidebar-width: ${width}px !important;
    --actual-zen-sidebar-width: ${width}px !important;
}
:root[zen-compact-mode="true"] #navigator-toolbox .zen-toolbar-background {
    background: ${look.compact === "push" ? "transparent" : "light-dark(rgb(255 255 255 / 0.3), rgb(0 0 0 / 0.25))"} !important;
${look.compact === "push" ? "    box-shadow: none !important;\n" : ""}}
` + (look.compact === "mask" ? `${left} ${panels} { ${cut("right")} }
${right} ${panels} { ${cut("left")} }
` : `#zen-appcontent-wrapper { transition: translate 0.25s ease-out; }
${left} #zen-appcontent-wrapper { translate: ${room}px; }
${right} #zen-appcontent-wrapper { translate: ${-room}px; }
`)
}

function motionOf(look) {
    const pace = paces[look.pace] || paces.smooth
    const tabs = !look.tabs ? "" : `${panels}:not([zen-split-view="true"], :has(.zen-glance-background)) > .browserSidebarContainer {
    transition: scale ${pace}, opacity ${pace};
    scale: 0.9;
    opacity: 0;
    &.deck-selected { scale: 1; opacity: 1; }
}
`
    const address = !look.address ? "" : `${panels} { transition: scale ${pace}, filter 0.25s ease-in-out !important; }
:root:has(#urlbar[open][zen-floating-urlbar="true"]) ${panels}:not(:has(.zen-glance-background)) {
    scale: 1.1;
}
`
    const pull = (arrow, by) => `${panels} .browserStack:has(#historySwipeAnimation${arrow}Arrow:not([collapsed])) > browser {
    scale: 0.95;
    translate: ${by};
    border-radius: 2em;
}
`
    const swipe = !look.swipe ? "" : `${panels} .browserStack > browser { transition: scale ${pace}, translate ${pace}, border-radius ${pace}; }
` + pull("Previous", "3%") + pull("Next", "-3%")
    const all = tabs + address + swipe
    return all.length === 0 ? "" : "/* What moves */\n@media (prefers-reduced-motion: no-preference) {\n" + all + "}\n"
}

function text(look) {
    return "/* Written by iNiR's Zen Surface from its options. Zen reads it when it starts. */\n\n"
        + [windowOf, pageOf, barOf, pictureOf, logoOf, compactOf, motionOf].map(part => part(look)).filter(part => part.length > 0).join("\n")
}

// What the Transparent Zen mod was set to, out of a profile's prefs.js, as a look; null where it never was. A person who
// had it finds the same window here.
function fromMod(prefs) {
    const has = {}
    for (const line of prefs.split("\n")) {
        const pair = line.match(/^user_pref\("mod\.sameerasw[._]zen_(\w+)", (.*)\);\s*$/)
        if (!pair) continue
        try { has[pair[1]] = JSON.parse(pair[2]) } catch (error) { continue }
    }
    if (Object.keys(has).length === 0) return null
    const look = {}
    const url = said => { const found = String(said || "").match(/^url\(\s*['"]?(.*?)['"]?\s*\)$/); return found ? found[1] : String(said || "") }
    const number = (key, name, from, to) => { const n = parseFloat(has[name]); if (!isNaN(n)) look[key] = clamp(n, from, to) }
    const pick = (key, name, list) => { const at = list[parseInt(has[name])]; if (at) look[key] = at }
    const flag = (key, name) => look[key] = has[name] === true
    const colour = String(has.transparency_color || "").match(/^(#[0-9a-f]{6})([0-9a-f]{2})?$/i)
    if (has.bg_color_enabled === true && colour) {
        look.colour = colour[1].toUpperCase()
        look.veil = Math.round(parseInt(colour[2] || "ff", 16) / 2.55) / 100
    }
    flag("sidebar", "transparent_sidebar_enabled"); flag("glance", "transparent_glance_enabled")
    look.shadow = has.no_shadow !== true
    pick("page", "light_tint", ["zen", "flip", "clear"])
    look.pictureWhen = has.bg_img_enabled !== true ? "off" : has.bg_img_not_fullscreen === true ? "always" : "full"
    if (has.bg_img) look.picture = url(has.bg_img)
    number("pictureOpacity", "bg_opacity", 0, 1); number("pictureBlur", "bg_blur", 0, 60)
    pick("logoStyle", "empty_tab_logo", ["off", "plain", "grey", "turned"])
    if (has.notab_img) look.logo = url(has.notab_img)
    number("logoSize", "notab_img_size", 16, 1000); number("logoOpacity", "notab_img_opacity", 0, 1)
    pick("compact", "compact_sidebar_type", ["zen", "push", "mask"]); number("compactWidth", "compact_sidebar_width", 80, 600)
    flag("tabs", "tab_switch_anim"); flag("address", "urlbar_zoom_anim"); flag("swipe", "trackpad_anim")
    pick("pace", "animations", ["quick", "smooth", "slow", "spring"])
    return look
}
