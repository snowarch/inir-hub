.pragma library

// What every option is set to until it is changed, and the way back there. The same values stand in Panel's adapter, which
// has to have them before its file is read.

// In the order niriRule.js has their looks. NiHiL has all of them, the other families the last three.
const materials = ["smoke", "frost", "fluted", "prism", "glass", "liquid", "blur"]

// `material` is NiHiL's; each other family remembers a choice of its own.
const others = { ii: "", iris: "", waffle: "" }
const glass = { material: "", tone: 0, density: 1, through: true }
const look = { veil: 0, colour: "", page: "clear", shadow: false, sidebar: true, glance: true, dim: false,
    bar: true, barVeil: 0.35, barFade: false, barFadeBy: 0.7, pictureWhen: "off", picture: "", pictureOpacity: 0.8, pictureBlur: 3,
    logoStyle: "off", logo: "", logoSize: 150, logoOpacity: 1, compact: "zen", compactWidth: 165,
    tabs: false, address: false, swipe: false, pace: "smooth" }

function plain(value) { return value !== null && typeof value === "object" ? Array.from(value) : value }
function same(a, b) {
    return typeof a === "number" && typeof b === "number" ? Math.abs(a - b) < 0.001 : JSON.stringify(plain(a)) === JSON.stringify(plain(b))
}
// Whether any of `keys` in `holder` is not as in `base`.
function changed(holder, base, keys) { return holder ? keys.some(key => !same(holder[key], base[key])) : false }
function taken(holder, keys) {
    const values = {}
    for (const key of keys) values[key] = plain(holder[key])
    return values
}
function put(holder, base, keys) { for (const key of keys) if (!same(holder[key], base[key])) holder[key] = plain(base[key]) }

// What Zen's windows call themselves: the release, the two test channels, and Flatpak's.
const zens = ["zen", "zen-beta", "zen-twilight", "app.zen_browser.zen"]
