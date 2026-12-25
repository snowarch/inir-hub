import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import "defaults.js" as Defaults
import "niriRule.js" as Rule

// Behind a floating window there may be other windows, which this component's panes are under, and while the mouse carries
// a window nobody knows where it is. Only Niri can put glass there, and only then: anywhere else its blur would cover the
// pane. The overview is the third such place. So this writes Niri a rule when a window needs one and takes it out after, in the component's own folder. Niri
// takes it in once the person has added `line` to its config. Removing the component removes the rule with it.
Scope {
    id: root

    required property var options
    required property color tint
    required property string material
    required property color highlight
    // The ids of the floating windows with others under them.
    required property var over
    // Those whose pane stays in the overview.
    required property var kept

    readonly property string line: 'include optional=true "~/.local/share/inir/plugins/zen-surface/niri.kdl"'
    readonly property bool active: root.options.on && (Rule.included(main.text()) || Rule.included(extra.text()))

    // The panes lie on the background layer, which Niri can show through every window in between.
    readonly property bool through: root.active && root.options.through

    readonly property var chosen: root.active ? NiriService.liveWindows.filter(window => Defaults.zens.includes(window.app_id)) : []
    // A window the mouse carries is on no workspace. In the overview one layer of panes is seen on every workspace, so only
    // some can stay.
    function needs(window: var): bool {
        return (NiriService.inOverview && !root.kept.includes(window.id)) || (window.workspace_id ?? null) === null || root.over.includes(window.id)
    }
    function told(window: var): var { return { app: window.app_id, title: window.title ?? "", floating: window.is_floating === true } }
    readonly property string wanted: Rule.text(root.chosen.filter(window => root.needs(window)).map(root.told),
        root.chosen.filter(window => !root.needs(window)).map(root.told), root.tint, root.highlight, Defaults.materials.indexOf(root.material),
        root.through ? Defaults.zens : [])

    // The windows the rule was last written for, and those Niri has it in force for.
    property var asked: []
    property var held: []
    // Whether it was last written in the overview.
    property bool toured: false
    // True while Niri loads its config again for this rule and nothing else.
    property bool loading: false

    // A window that needs the rule gets it at once. Going back waits until the pane is there again, but not out of
    // the overview, where the pane waits for Niri.
    onWantedChanged: {
        if (root.chosen.some(window => root.needs(window) && !root.asked.includes(window.id))) root.write()
        else {
            later.interval = root.toured && !NiriService.inOverview ? 20 : 180
            later.restart()
        }
    }
    Component.onCompleted: later.restart()
    Timer { id: later; interval: 180; onTriggered: root.write() }
    function write(): void {
        later.stop()
        root.toured = NiriService.inOverview
        root.asked = root.chosen.filter(window => root.needs(window)).map(window => window.id)
        if (rule.text() !== root.wanted) rule.setText(root.wanted)
        else if (!root.loading) root.held = root.asked
    }
    FileView {
        id: rule
        path: Quickshell.shellPath("modules/zen-surface/niri.kdl")
        printErrors: false
        blockLoading: true
        onSaved: {
            if (!root.active) return
            // As GameMode does for its own changes: this is no news to the person. A failed load still shows.
            GameMode.suppressNiriToast = true
            loud.restart()
            root.loading = NiriService.send({ Action: { LoadConfigFile: {} } })
        }
    }
    Timer { id: loud; interval: 2000; onTriggered: GameMode.suppressNiriToast = false }
    Connections {
        target: NiriService
        function onConfigLoadFinished(ok: bool): void {
            if (ok) root.held = root.asked
            Qt.callLater(() => root.loading = false)
        }
    }

    // The two files of Niri's config that are the person's own in iNiR.
    readonly property string niri: `${FileUtils.trimFileProtocol(Directories.config.toString())}/niri`
    component Config: FileView {
        printErrors: false
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    Config { id: main; path: `${root.niri}/config.kdl` }
    Config { id: extra; path: `${root.niri}/config.d/90-user-extra.kdl` }
}
