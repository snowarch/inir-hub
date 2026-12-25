pragma ComponentBehavior: Bound

// The desktop once more, only where panes lie, for the overview on an empty workspace: Niri draws the panes' layer on every
// workspace, and there they would be seen on the desktop too. It lies over them and under every window, and shows what iNiR
// shows there: the wallpaper as it is, coming out of the blur it has behind windows at iNiR's own pace, and the widgets.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

PanelWindow {
    id: root

    // Where panes lie: [{ x, y, w, h }].
    required property var places
    // Whether it is seen. Until then it is ready, too faint to see: what it takes the place of goes at once.
    required property bool wanted
    // Whether the workspace shown is empty, and how far iNiR blurs the wallpaper on one that is not.
    required property bool empty
    required property real calm
    readonly property bool up: root.wanted && still.ready

    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell:zen-surface-cover"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // iNiR's own fade between the two (Background.qml's focusPresenceProgress).
    property real sharp: root.empty ? 1 : 0
    Behavior on sharp {
        enabled: Appearance.animationsEnabled
        animation: NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }
    // iNiR's option: how far the widgets fade while windows are open.
    readonly property real dims: Math.max(0, Math.min(100, Number(Config.options?.background?.widgets?.dynamicOpacity) || 0)) / 100

    component Wallpaper: LiquidGlass {
        radius: 0
        depth: 0
        bulge: 0
        rimStrength: 0
        tintOpacity: 0
        readable: false
        adapt: 0
    }
    // Read before any place is known.
    Wallpaper { id: still; width: 1; height: 1; blur: 0; opacity: 0.002 }

    Item {
        anchors.fill: parent
        opacity: root.up && (root.empty || root.sharp > 0) ? 1 : 0.002
        Repeater {
            model: root.places
            Item {
                id: place
                required property var modelData
                // A little wider than the pane, whose edge would show as a hair where the overview scales both down.
                x: place.modelData.x - 2
                y: place.modelData.y - 2
                width: place.modelData.w + 4
                height: place.modelData.h + 4
                clip: true
                Wallpaper {
                    anchors.fill: parent
                    visible: root.sharp < 1
                    screenX: place.x
                    screenY: place.y
                    blur: root.calm * 1.5
                }
                Wallpaper {
                    anchors.fill: parent
                    screenX: place.x
                    screenY: place.y
                    blur: 0
                    opacity: root.sharp
                }
                Repeater {
                    model: root.widgets
                    Image {
                        required property var modelData
                        x: modelData.x - place.x
                        y: modelData.y - place.y
                        width: modelData.w
                        height: modelData.h
                        source: modelData.picture
                        cache: false
                        retainWhileLoading: true
                        opacity: 1 - root.dims * (1 - root.sharp)
                    }
                }
            }
        }
    }

    // The widgets belong to iNiR's own window. It tells where they stand and takes their picture: once when the cover is made
    // ready, and again while it is seen, for a clock goes on.
    property var widgets: []
    readonly property string folder: FileUtils.trimFileProtocol(Directories.cache) + "/zen-surface"
    function look(): void { if (!pictures.running) pictures.running = true }
    onUpChanged: if (root.up) root.look()
    Component.onCompleted: root.look()
    Timer { interval: 5000; repeat: true; running: root.up && root.empty && root.widgets.length > 0; onTriggered: root.look() }
    Process {
        id: pictures
        command: ["sh", "-c", `mkdir -p "$1" || exit
            all=$(inir background widgetRects) || exit
            printf '%s' "$all" | jq -r --arg o "$2" '.[] | select(.output == $o) | .widget' | while IFS= read -r name; do
                inir background widgetSnapshot "$name" "$1/$2-$name.png" >/dev/null
            done
            printf '%s' "$all"`, "zen-surface", root.folder, root.screen.name]
        stdout: StdioCollector {
            onStreamFinished: {
                let all = []
                try { all = JSON.parse(this.text) } catch (e) { return }
                const now = Date.now()
                root.widgets = all.filter(widget => widget.output === root.screen.name).map(widget => Object.assign(widget,
                    { picture: `file://${root.folder}/${root.screen.name}-${widget.widget}.png?${now}` }))
            }
        }
    }
}
