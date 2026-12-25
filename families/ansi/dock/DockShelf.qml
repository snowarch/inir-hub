pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common
import qs.services
import qs.modules.ansi.style

// The shelf: the apps the person keeps, a line, and the others that are open. The one under the pointer is named in the
// frame.
Item {
    id: root

    property real room: 0
    readonly property var options: Config.options?.ansi?.dock
    readonly property bool named: Tui.oneOf(root.options?.style ?? "icons", ["icons", "names"]) === "names"
    readonly property int iconRows: Math.round(Tui.clamp(Number(root.options?.size ?? 2), 2, 5))
    readonly property var apps: TaskbarApps.apps
    readonly property bool empty: !root.apps.some(app => app.appId !== "SEPARATOR")
    property string pointed: ""
    signal menuAsked(var app, real at)

    implicitWidth: Tui.snapW(Math.min(root.room, line.implicitWidth + Tui.cw * 2))
    implicitHeight: line.implicitHeight + Tui.ch * 2

    TFrame {
        anchors.fill: parent
        ground: true
        padX: 0
        raw: true
        titleSide: "center"
        title: root.pointed
        Flickable {
            anchors.fill: parent
            contentWidth: line.implicitWidth
            interactive: contentWidth > width
            clip: interactive
            Row {
                id: line
                Repeater {
                    model: ScriptModel { values: root.apps; objectProp: "appId" }
                    Loader {
                        id: slot
                        required property var modelData
                        readonly property bool gap: slot.modelData.appId === "SEPARATOR"
                        active: true
                        sourceComponent: slot.gap ? seam : tile
                        visible: !slot.gap || root.apps.length > 1 && root.apps[root.apps.length - 1].appId !== "SEPARATOR"
                        Component {
                            id: tile
                            DockTile {
                                id: key
                                app: slot.modelData
                                named: root.named
                                iconRows: root.iconRows
                                onOverChanged: { if (key.over) root.pointed = root.named ? "" : key.title; else if (root.pointed === key.title) root.pointed = "" }
                                onMenuAsked: root.menuAsked(slot.modelData, key.mapToItem(root, key.width / 2, 0).x)
                            }
                        }
                        Component {
                            id: seam
                            Item {
                                implicitWidth: Tui.cw
                                implicitHeight: (root.named ? 1 : root.iconRows + 1) * Tui.ch
                                Rectangle { x: Math.floor(Tui.cw / 2); width: 1; height: parent.height; color: Tui.line }
                            }
                        }
                    }
                }
            }
        }
    }
}
