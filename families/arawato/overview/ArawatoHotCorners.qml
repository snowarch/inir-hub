pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Scope {
    id: root

    readonly property var cornerDefs: {
        void ArawatoConfig.revision
        const c = ArawatoStyle.cfg?.corners
        const defs = [
            { id: "topLeft", isTop: true, isLeft: true, action: String(c?.topLeft ?? "overview") },
            { id: "topRight", isTop: true, isLeft: false, action: String(c?.topRight ?? "quickpanel") },
            { id: "bottomLeft", isTop: false, isLeft: true, action: String(c?.bottomLeft ?? "none") },
            { id: "bottomRight", isTop: false, isLeft: false, action: String(c?.bottomRight ?? "none") }
        ]
        return defs.filter(d => d.action.length > 0 && d.action !== "none")
    }

    function runCornerAction(action: string, outputName: string): void {
        if (GlobalStates.screenLocked || GameMode.active) return
        if (action === "overview") {
            GlobalStates.overviewOpen = !GlobalStates.overviewOpen
        } else if (action === "quickpanel") {
            ArawatoState.togglePopup("top", "mainMenu", outputName)
        } else if (action === "wallpaper") {
            GlobalStates.wallpaperSelectorOpen = !GlobalStates.wallpaperSelectorOpen
        } else if (action === "screenshot") {
            GlobalStates.regionSelectorOpen = true
        } else if (action === "lock") {
            GlobalStates.screenLocked = true
        } else if (action === "settings") {
            GlobalStates.toggleSettings()
        }
    }

    Variants {
        model: root.cornerDefs.length > 0 ? Quickshell.screens : []

        Scope {
            id: screenScope
            required property ShellScreen modelData
            readonly property string outputName: modelData?.name ?? ""

            Variants {
                model: root.cornerDefs

                PanelWindow {
                    id: cornerWin
                    required property var modelData

                    screen: screenScope.modelData
                    visible: !GlobalStates.screenLocked && !GameMode.active
                    color: "transparent"
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "quickshell:arawato-corner-" + modelData.id
                    WlrLayershell.layer: WlrLayer.Top
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                    anchors {
                        top: modelData.isTop
                        bottom: !modelData.isTop
                        left: modelData.isLeft
                        right: !modelData.isLeft
                    }
                    implicitWidth: 10
                    implicitHeight: 10

                    Timer {
                        id: dwellTimer
                        interval: 140
                        repeat: false
                        onTriggered: root.runCornerAction(cornerWin.modelData.action, screenScope.outputName)
                    }

                    MouseArea {
                        id: cornerMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: dwellTimer.restart()
                        onExited: dwellTimer.stop()
                        onClicked: {
                            dwellTimer.stop()
                            root.runCornerAction(cornerWin.modelData.action, screenScope.outputName)
                        }
                    }
                }
            }
        }
    }
}
