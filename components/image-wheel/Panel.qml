pragma ComponentBehavior: Bound

// Image Wheel: a wheel of formats; the choice writes a copy in that format beside each image selected in the file
// manager. Nothing runs until it is called (launcher, keybind or IPC).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.common
import qs.modules.common.functions

Scope {
    id: root

    property bool open: false
    // Read when the wheel opens: the file manager is still focused then, the wheel holds the focus after.
    property bool fromFileManager: false
    readonly property string helper: FileUtils.trimFileProtocol(Plugins.path("image-wheel", "scripts/image_wheel.py"))
    readonly property var formats: [
        { id: "png", label: "PNG" },
        { id: "jpg", label: "JPG" },
        { id: "webp", label: "WebP" },
        { id: "avif", label: "AVIF" }
    ]
    // Only these get a Ctrl+C pressed for them; anywhere else (a terminal!) the wheel reads the clipboard as it is.
    readonly property var fileManagers: ["inir-files", "org.gnome.nautilus", "nautilus", "nemo", "thunar", "org.xfce.thunar",
        "org.kde.dolphin", "dolphin", "pcmanfm", "pcmanfm-qt", "caja"]

    function toggle(): void {
        if (root.open) { root.open = false; return }
        if (convert.running) return
        const app = String(ToplevelManager.activeToplevel?.appId ?? "").toLowerCase()
        root.fromFileManager = root.fileManagers.indexOf(app) >= 0
        root.open = true
    }

    function choose(format: string): void {
        if (convert.running) return
        convert.format = format
        // The selection is copied after the wheel closes: Alt is up by then and the file manager has the focus back.
        convert.command = ["python3", root.helper, "run", format].concat(root.fromFileManager ? ["--copy"] : [])
        convert.running = true
        closer.start()
    }

    function tell(title: string, message: string): void {
        Quickshell.execDetached(["notify-send", "-a", "Image Wheel", "-i", "image-x-generic", title, message])
    }

    function parse(text: string): var {
        try { return JSON.parse(text) } catch (e) { return null }
    }

    // The wheel is never unloaded inside its own handler: it closes on the next turn.
    Timer {
        id: closer
        interval: 0
        onTriggered: root.open = false
    }

    Process {
        id: convert
        property string format: ""
        stdout: StdioCollector { id: convertOut }
        stderr: StdioCollector { id: convertErr }
        onExited: code => {
            const data = root.parse(convertOut.text)
            const done = data?.done ?? []
            const failed = data?.failed ?? []
            const label = convert.format.toUpperCase()
            if (done.length > 0)
                root.tell(Translation.tr("Saved %1 as %2").arg(done.length).arg(label),
                    done.map(p => p.split("/").pop()).join(", "))
            if (failed.length > 0)
                root.tell(Translation.tr("%1 not converted to %2").arg(failed.length).arg(label),
                    failed[0].path.split("/").pop() + ": " + failed[0].error)
            else if (done.length === 0)
                root.tell(Translation.tr("Nothing converted"),
                    convertErr.text.trim() || Translation.tr("Select images in your file manager, then open Image Wheel"))
        }
    }

    LazyLoader {
        active: root.open
        Wheel {
            formats: root.formats
            onChosen: format => root.choose(format)
            onCancelled: closer.start()
        }
    }

    /// Image Wheel: select images in the file manager, then open the wheel and pick a format.
    ///
    /// ```kdl
    /// Mod+Alt+Space repeat=false { spawn "inir" "image-wheel" "toggle"; }
    /// ```
    IpcHandler {
        target: "image-wheel"
        /// Open the wheel for the selected images, or close it
        function toggle(): void { root.toggle() }
        /// Close it
        function close(): void { root.open = false }
    }
}
