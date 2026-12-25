import QtQuick
import Quickshell
import Quickshell.Io
import "zenFiles.js" as Zen

// One place Zen keeps its profiles in. Zen paints over any glass until its own window is see-through: `clear` asks for
// that, in user.js and userChrome.css of the profile it opens, and takes it out again. Zen reads both when it starts.
Scope {
    id: root

    required property string folder
    required property bool clear
    // The settings that were otherwise before, to be given back.
    required property var gave
    signal given(var list)
    required property bool dim
    // Something Zen only reads when it starts was written.
    signal wrote()

    readonly property string profile: Zen.profileOf(profiles.text())
    readonly property bool found: root.profile.length > 0
    readonly property string at: root.profile.startsWith("/") ? root.profile : `${root.folder}/${root.profile}`

    component Kept: FileView { printErrors: false; blockLoading: true; blockWrites: true }
    Kept { id: profiles; path: `${root.folder}/profiles.ini` }
    Kept { id: seen; path: root.found ? `${root.at}/prefs.js` : "" }
    Kept { id: prefs; path: root.found ? `${root.at}/user.js` : "" }
    Kept { id: sheet; path: root.found ? `${root.at}/chrome/userChrome.css` : "" }

    function put(file: var, text: string): void { if (file.text() !== text) { file.setText(text); root.wrote() } }
    // prefs.js as it is now: what Zen and its mods are set to.
    function told(): string { root.look(); if (!root.found) return ""; seen.reload(); return seen.text() }
    // Zen may have been installed, or given another profile, since.
    function look(): void { profiles.reload(); profiles.waitForJob() }
    function apply(): void {
        root.look()
        if (!root.found) return
        for (const file of [seen, prefs, sheet]) file.reload()
        const own = Zen.withoutBlock(prefs.text()), had = own.length !== prefs.text().length
        if (root.clear) {
            // What Zen has now counts as before only while none of it is ours.
            if (!had) root.given(Zen.lacking(seen.text() + "\n" + own))
            root.put(prefs, Zen.prefsWith(prefs.text(), Zen.names, "on", root.dim))
        } else if (had) {
            // Zen keeps what user.js told it. Told the old values once, it has them, and the block can go.
            const left = Array.from(root.gave).filter(name => Zen.valueOf(seen.text(), name) === Zen.wants[name].on
                && Zen.valueOf(own, name) !== Zen.wants[name].on)
            root.put(prefs, Zen.prefsWith(prefs.text(), left, "off"))
        }
        root.put(sheet, Zen.sheetWith(sheet.text(), root.clear ? encodeURI("file://" + Quickshell.shellPath("modules/zen-surface/zen.css")) : ""))
    }
    onClearChanged: root.apply()
    onDimChanged: root.apply()
    Component.onCompleted: root.apply()
}
