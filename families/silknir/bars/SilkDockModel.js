.pragma library

// Pure multi-compositor dock model builder (Niri / Umbriel / Hyprland via NiriService.windows).
// Groups running windows under pinned apps first, then adds a separator and unpinned running apps.
function buildModel(rawPins, rawWins, resolveIdentityFn, appIdentityFn) {
    var pins = []
    if (rawPins && typeof rawPins.length === "number") {
        for (var p = 0; p < rawPins.length; p++) {
            var s = String(rawPins[p] === undefined || rawPins[p] === null ? "" : rawPins[p]).trim()
            if (s.length > 0) pins.push(s)
        }
    }
    var wins = (rawWins && typeof rawWins.length === "number") ? rawWins : []
    var entries = []
    var matchedIds = {}

    for (var i = 0; i < pins.length; i++) {
        var pin = pins[i]
        var pinLow = pin.toLowerCase().replace(/\.desktop$/, "")
        var matched = []
        for (var j = 0; j < wins.length; j++) {
            var w = wins[j]
            if (!w) continue
            var resolved = String(resolveIdentityFn(w) || w.app_id || "").toLowerCase()
            if (resolved.length > 0 && (resolved === pinLow || resolved.indexOf(pinLow) >= 0 || pinLow.indexOf(resolved) >= 0)) {
                matched.push(w)
                matchedIds[String(w.id)] = true
            }
        }
        var hints = [pin]
        if (matched.length > 0 && matched[0].app_id) hints.push(String(matched[0].app_id))
        var ident = appIdentityFn(hints, "application-x-executable")
        var anyFocused = false
        for (var f = 0; f < matched.length; f++) {
            if (matched[f].is_focused) { anyFocused = true; break }
        }
        entries.push({
            kind: "app",
            key: "pin:" + pinLow,
            appId: pin,
            name: (ident && ident.name) ? ident.name : pin,
            icon: (ident && ident.icon) ? ident.icon : "",
            entry: ident ? ident.entry : null,
            pinned: true,
            windows: matched,
            running: matched.length > 0,
            focused: anyFocused
        })
    }

    var extraMap = {}
    var extraOrder = []
    for (var k = 0; k < wins.length; k++) {
        var win = wins[k]
        if (!win || matchedIds[String(win.id)]) continue
        var aid = String(resolveIdentityFn(win) || win.app_id || "").trim()
        if (aid.length === 0) continue
        var low = aid.toLowerCase()
        if (!extraMap[low]) {
            extraMap[low] = { appId: aid, windows: [] }
            extraOrder.push(low)
        }
        extraMap[low].windows.push(win)
    }

    if (pins.length > 0 && extraOrder.length > 0) {
        entries.push({ kind: "sep", key: "sep:main" })
    }

    for (var m = 0; m < extraOrder.length; m++) {
        var group = extraMap[extraOrder[m]]
        var eIdent = appIdentityFn([group.appId], "application-x-executable")
        var eFocused = false
        for (var ef = 0; ef < group.windows.length; ef++) {
            if (group.windows[ef].is_focused) { eFocused = true; break }
        }
        entries.push({
            kind: "app",
            key: "win:" + extraOrder[m],
            appId: group.appId,
            name: (eIdent && eIdent.name) ? eIdent.name : group.appId,
            icon: (eIdent && eIdent.icon) ? eIdent.icon : "",
            entry: eIdent ? eIdent.entry : null,
            pinned: false,
            windows: group.windows,
            running: true,
            focused: eFocused
        })
    }
    return entries
}
