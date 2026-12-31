pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.iris.style
import qs.modules.iris.components

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: window
        required property var modelData
        // While locked, IrisLockSurface hosts IrisSessionStage inside WlSessionLockSurface; a layer-shell window cannot render over it.
        readonly property bool open: GlobalStates.sessionOpen && !GlobalStates.screenLocked
        property bool presentationVisible: window.open
        readonly property bool presentationShown: window.open && entrance.entered
        IrisEntrance { id: entrance; open: window.open; progress: closePresentation.running ? 1 : 0 }
        visible: window.presentationVisible
        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell:iris-session"
        // iris-menus: none. Its keys are its own: lock, sleep, restart, no menu over them.
        WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None : window.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        function runAction(action: string): void {
            GlobalStates.sessionOpen = false
            switch (action) {
            case "lock": Session.lock(); break
            case "suspend": Session.suspend(); break
            case "hibernate": Session.hibernate(); break
            case "logout": Session.logout(); break
            case "reboot": Session.reboot(); break
            case "poweroff": Session.poweroff(); break
            }
        }

        onOpenChanged: {
            if (window.open) {
                closePresentation.stop()
                window.presentationVisible = true
            } else if (window.presentationVisible) {
                closePresentation.restart()
            }
        }

        Timer {
            id: closePresentation
            interval: IrisStyle.duration(160)
            onTriggered: window.presentationVisible = false
        }

        Shortcut {
            enabled: window.open
            sequences: [StandardKey.Cancel]
            onActivated: {
                if ((sessionLoader.item?.pending ?? "").length > 0) sessionLoader.item.pending = ""
                else GlobalStates.sessionOpen = false
            }
        }

        Loader {
            id: sessionLoader
            anchors.fill: parent
            sourceComponent: IrisSessionStage {
                screen: window.modelData
                open: window.open
                shown: window.presentationShown
                unseen: entrance.unseen
                onActionChosen: action => window.runAction(action)
            }
        }
    }
}
