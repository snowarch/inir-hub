.pragma library

// What is written into a Zen profile, as text in and text out. Only the lines between the marks are this component's.

// What lets a window be seen through, and what Zen has without it.
const wants = {
    "zen.widget.linux.transparency": { on: true, off: false },
    "browser.tabs.allow_transparent_browser": { on: true, off: false },
    "toolkit.legacyUserProfileCustomizations.stylesheets": { on: true, off: false },
    "zen.view.grey-out-inactive-windows": { on: false, off: true }
}
const names = Object.keys(wants)

// The folder of the profile Zen opens, relative to the one profiles.ini is in: the installation's own, or the default.
function profileOf(ini) {
    let section = "", path = "", isDefault = false, own = "", fallback = ""
    const close = () => { if (section.startsWith("Profile") && path && (isDefault || !fallback)) fallback = path }
    for (const line of ini.split("\n")) {
        const head = line.match(/^\[(.+)\]\s*$/)
        if (head) { close(); section = head[1]; path = ""; isDefault = false; continue }
        const pair = line.match(/^(\w+)=(.*?)\s*$/)
        if (!pair) continue
        if (section.startsWith("Install") && pair[1] === "Default" && !own) own = pair[2]
        if (pair[1] === "Path") path = pair[2]
        if (pair[1] === "Default" && pair[2] === "1") isDefault = true
    }
    close()
    return own || fallback
}

const opens = "// zen-surface:start", closes = "// zen-surface:end"
function withoutBlock(prefs) {
    return prefs.replace(/(^|\n)\/\/ zen-surface:start[\s\S]*?\/\/ zen-surface:end[^\n]*(\n|$)/, "$1")
}
function valueOf(prefs, name) {
    const lines = prefs.split("\n").filter(line => line.startsWith('user_pref("' + name + '",'))
    const said = lines.length === 0 ? null : lines[lines.length - 1].match(/,\s*(true|false)\s*\)/)
    return said ? said[1] === "true" : wants[name].off
}
// The settings that are not yet as they have to be: the ones to give back later.
function lacking(prefs) { return names.filter(name => valueOf(prefs, name) !== wants[name].on) }

// user.js with the settings in it (`how` is "on"), or with those in `list` put back ("off"). An empty list takes the block out.
// `dim` keeps Zen's own greying of a window that is not in use.
function prefsWith(prefs, list, how, dim) {
    const rest = withoutBlock(prefs)
    if (list.length === 0) return rest
    return rest + (rest.length > 0 && !rest.endsWith("\n") ? "\n" : "") + opens + " (written by iNiR's Zen Surface)\n"
        + list.map(name => 'user_pref("' + name + '", ' + (wants[name][how] || (dim === true && name === "zen.view.grey-out-inactive-windows")) + ");\n").join("") + closes + "\n"
}

// userChrome.css with the sheet at `url` taken in, or without it when that is empty. An import has to come first.
function sheetWith(css, url) {
    const rest = css.replace(/^@import url\("[^"\n]*zen-surface\/zen\.css"\);[^\n]*\n?/gm, "")
    if (url.length === 0) return rest
    const charset = (rest.match(/^@charset "[^"\n]*";[^\n]*\n?/) || [""])[0]
    return charset + '@import url("' + url + '"); /* iNiR: Zen Surface */\n' + rest.slice(charset.length)
}
