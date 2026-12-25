pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs.modules.ansi.style
import qs.modules.ansi.state

// The status lines: one along the top, one along the bottom, on every screen Settings lists.
Scope {
    id: root
    Variants {
        model: AnsiBars.enabledEdges.reduce((all, edge) => all.concat(Quickshell.screens.filter(screen => AnsiBars.on(edge, screen.name)).map(screen => ({ edge, screen }))), [])
        LazyLoader {
            id: slot
            required property var modelData
            active: true
            component: PanelWindow {
                id: window
                readonly property string edge: slot.modelData.edge
                screen: slot.modelData.screen
                color: "transparent"
                anchors { top: window.edge === "top"; bottom: window.edge === "bottom"; left: true; right: true }
                implicitHeight: AnsiBars.space
                exclusiveZone: AnsiBars.space
                WlrLayershell.namespace: "quickshell:ansi-bar"
                WlrLayershell.layer: WlrLayer.Top
                BackgroundEffect.blurRegion: CompositorService.blurRegions && Tui.nativeBlur && sheet.ground !== null ? zone : null
                Region { id: zone; item: sheet.ground }

                BarSheet {
                    id: sheet
                    anchors.fill: parent
                    edge: window.edge
                    output: window.screen?.name ?? ""
                    screen: window.screen
                    onMenu: (item, at) => menu.show(item, at, window.screen, window.edge)
                }
            }
        }
    }
    TrayMenu { id: menu }
}
