pragma ComponentBehavior: Bound

// Zen Surface: the active family's own glass behind Zen Browser's windows, one pane per window, on the desktop
// layer under every window. Nothing is drawn while it is off or while Zen has no window on the screen.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import "defaults.js" as Defaults
import "zenSheet.js" as Sheet

Scope {
    id: root

    property bool open: false

    // Options the person changes live in this file; removing the component leaves their settings as they were.
    FileView {
        id: file
        path: Directories.pluginFile("zen-surface")
        watchChanges: true
        printErrors: false
        blockWrites: true
        // Many changes at once are one write, and what was read back of an earlier one does not undo the later ones.
        onFileChanged: if (!keep.running) reload()
        onAdapterUpdated: keep.restart()
        // The options have their values a moment after the file was read.
        onLoaded: Qt.callLater(() => root.told = true)
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { writeAdapter(); root.told = true } }
        JsonAdapter {
            id: options
            property bool on: true
            // One of NiHiL's materials; empty follows the bar's. The other families' choices stand beside it.
            property string material: ""
            property JsonObject others: JsonObject {
                property string ii: ""
                property string iris: ""
                property string waffle: ""
            }
            // The wallpaper's colour in the glass, 0 to 1.
            property real tone: 0
            // How much of the bar's own tint the pane carries, 0 to 1: an app that paints a veil of its own needs less.
            property real density: 1
            // Over other windows: the same glass as anywhere, with the wallpaper in it, or Niri's blur of those windows.
            property bool through: true
            // Whether Zen's own window is made see-through, and the settings of Zen's that were otherwise before.
            property bool zen: false
            property list<string> zenBefore: []
            // What the person had set when everything went back to the defaults: { glass, look }, until they take it back.
            property var before: null
            // How Zen looks then (zenSheet.js). `taken` once the Transparent Zen mod's settings were taken over, if any.
            property JsonObject zenLook: JsonObject {
                property bool taken: false
                property real veil: 0
                property string colour: ""
                property string page: "clear"
                property bool shadow: false
                property bool sidebar: true
                property bool glance: true
                property bool dim: false
                property bool bar: true
                property real barVeil: 0.35
                property bool barFade: false
                property real barFadeBy: 0.7
                property string pictureWhen: "off"
                property string picture: ""
                property real pictureOpacity: 0.8
                property real pictureBlur: 3
                property string logoStyle: "off"
                property string logo: ""
                property real logoSize: 150
                property real logoOpacity: 1
                property string compact: "zen"
                property real compactWidth: 165
                property bool tabs: false
                property bool address: false
                property bool swipe: false
                property string pace: "smooth"
            }
        }
    }

    Timer { id: keep; interval: 60; onTriggered: file.writeAdapter() }
    property bool told: false
    // A change of family takes this panel down and makes it anew: what was set just before is kept.
    Component.onDestruction: if (keep.running) file.writeAdapter()

    // Niri's gaps, struts and corners, which every pane's place is worked out from. Read once here and again each time
    // Niri loads its config.
    function readNiri(): void {
        if (options.on && CompositorService.niriNative) CompositorConfig.reload(["layout", "window-rules"])
    }
    Connections {
        target: options
        function onOnChanged(): void { root.readNiri() }
    }
    Connections {
        target: NiriService
        function onConfigLoadFinished(ok: bool): void { if (ok && !rule.loading) root.readNiri() }
    }
    Component.onCompleted: { root.wear(); root.readNiri() }

    // The active family's glass. While one family gives way to the next there is none, and no pane.
    readonly property string family: Plugins.active
    readonly property string lookFile: ({ nihil: "LookNihil.qml", iris: "LookIris.qml", waffle: "LookWaffle.qml", ii: "LookMaterial.qml" })[root.family] ?? "FamilyLook.qml"
    onLookFileChanged: root.wear()
    function wear(): void {
        looks.active = false
        looks.source = Qt.resolvedUrl(root.lookFile)
        looks.active = true
    }
    LazyLoader { id: looks }
    readonly property var look: looks.item
    // Where the family's choice of material is kept.
    readonly property var slot: root.family === "nihil" ? { holder: options, key: "material" }
        : { holder: options.others, key: root.family in Defaults.others ? root.family : "ii" }
    readonly property string picked: String(root.slot.holder[root.slot.key] ?? "")
    readonly property string material: root.look?.materials.includes(root.picked) ? root.picked : root.look?.bar ?? "blur"
    readonly property color tint: root.look ? Qt.alpha(ColorUtils.mix(root.look.base, Appearance.wallpaperAccent, 1 - options.tone),
        root.look.opacity * options.density) : "transparent"
    NiriRule {
        id: rule
        options: options
        tint: root.tint
        highlight: root.look?.highlight ?? FamilyStyle.onMedia
        material: root.material
        over: screens.instances.reduce((ids, screen) => ids.concat(screen.over), [])
        kept: screens.instances.reduce((ids, screen) => ids.concat(screen.kept), [])
    }

    Variants {
        id: screens
        model: root.told && options.on && root.look && CompositorService.niriNative ? Quickshell.screens : []
        GlassScreen {
            options: options
            tint: root.tint
            material: root.material
            family: root.look
            niriHelps: rule.active
            blurred: rule.held
            through: rule.through
        }
    }

    // Read before the options are, it would take Zen's glass out and put it back.
    Variants {
        id: zens
        model: root.told ? [`${Directories.configPath}/zen`, `${Directories.homePath}/.zen`] : []
        ZenProfile {
            required property string modelData
            folder: modelData
            clear: options.zen
            dim: options.zenLook.dim
            onWrote: root.zenWrote()
            gave: options.zenBefore
            // Later, because what is set while the options are being read is not written down.
            onGiven: list => Qt.callLater(() => options.zenBefore = Array.from(new Set(Array.from(options.zenBefore).concat(list))))
        }
    }

    // Zen reads what is written for it when it starts: until its windows are gone, it still looks as before.
    readonly property bool zenOpen: NiriService.liveWindows.some(window => Defaults.zens.includes(window.app_id))
    property bool zenWaits: false
    onZenOpenChanged: if (!root.zenOpen) root.zenWaits = false
    function zenWrote(): void { if (root.zenOpen) root.zenWaits = true }

    readonly property string zenSheet: options.zen ? Sheet.text(options.zenLook) : ""
    onZenSheetChanged: zenSoon.restart()
    Timer {
        id: zenSoon
        interval: 300
        onTriggered: {
            if (!root.told || !options.zen || sheet.text() === root.zenSheet) return
            sheet.setText(root.zenSheet)
            root.zenWrote()
        }
    }
    FileView {
        id: sheet
        path: Quickshell.shellPath("modules/zen-surface/zen.css")
        printErrors: false
        blockLoading: true
        blockWrites: true
    }
    // The first time it is turned on, a person who has set up Transparent Zen gets their window as they made it.
    onOpenChanged: if (root.open) for (const zen of zens.instances) zen.look()
    function flipZen(): void {
        if (!options.zen && !options.zenLook.taken) root.takeMod()
        options.zen = !options.zen
    }
    function takeMod(): void {
        const looks = zens.instances.map(zen => Sheet.fromMod(zen.told())).filter(look => look !== null)
        if (looks.length > 0) Object.assign(options.zenLook, looks[0])
        options.zenLook.taken = true
    }

    LazyLoader {
        active: root.open && root.look !== null
        SettingsWindow {
            options: options
            look: root.look
            slot: root.slot
            picked: root.picked
            niriHelps: rule.active
            line: rule.line
            zenFound: zens.instances.some(zen => zen.found)
            zenWaits: root.zenWaits
            onZenFlipped: root.flipZen()
            onCloseRequested: closeSoon.start()
        }
    }
    // A control is never unloaded inside its own click.
    Timer { id: closeSoon; interval: 0; onTriggered: root.open = false }

    /// Zen Surface: the shell's own glass behind Zen Browser.
    ///
    /// ```kdl
    /// Mod+Shift+G { spawn "inir" "zen-surface" "flip"; }
    /// ```
    IpcHandler {
        target: "zen-surface"
        /// Open or close its options
        function toggle(): void { root.open = !root.open }
        /// Close its options
        function close(): void { root.open = false }
        /// Turn the glass itself on or off
        function flip(): void { options.on = !options.on }
        /// Make Zen see-through, or give it its own look back; Zen shows it when it starts again
        function zen(): string { root.flipZen(); return options.zen ? "on" : "off" }
        /// Choose the glass for the family worn now: smoke, frost, fluted, prism, glass, liquid, blur (glass, liquid or blur
        /// outside NiHiL), or bar to follow the bar
        function material(name: string): string {
            const offered = root.look?.materials ?? []
            if (name !== "bar" && !offered.includes(name)) return "bar " + offered.join(" ")
            root.slot.holder[root.slot.key] = name === "bar" ? "" : name
            return name
        }
    }
}
