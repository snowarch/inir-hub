pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import "ArawatoOptions.js" as Options

// In-shell Settings host for aRaWaTo (registered via plugin.json parts.settingsHost).
// Supports both desktop overlay (PanelWindow) and floating window (Window) controlled by
// ArawatoConfig.options.settings.overlay — zero cold-start process overhead on Intel N100.
Scope {
    id: root

    readonly property bool worn: Plugins.active === "arawato"
    readonly property bool overlayMode: {
        void ArawatoConfig.revision
        return ArawatoConfig.options?.settings?.overlay ?? true
    }
    readonly property var pageKeys: Options.pages.map(p => p.id)

    Binding {
        target: GlobalStates
        property: "settingsPageKeys"
        value: root.pageKeys
        when: root.worn
    }

    Component.onDestruction: {
        const cur = GlobalStates.settingsPageKeys ?? []
        if (cur.length === root.pageKeys.length && cur[0] === "look")
            GlobalStates.settingsPageKeys = []
    }

    readonly property bool overlayWanted: root.worn && root.overlayMode && GlobalStates.settingsOverlayOpen && !GlobalStates.screenLocked

    LazyLoader {
        id: overlayLoader
        active: root.overlayWanted
        component: PanelWindow {
            id: overlayWin
            property real reveal: 1.0
            NumberAnimation {
                id: openAnim
                target: overlayWin
                property: "reveal"
                from: 0.0
                to: 1.0
                duration: ArawatoStyle.panelTransitionDuration
                easing.type: Easing.OutCubic
            }

            screen: GlobalStates.focusedScreen ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.55 * overlayWin.reveal)
            WlrLayershell.namespace: "arawatoSettings"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

            function followRequested(): void {
                const key = String(GlobalStates.settingsOverlayRequestedKey ?? "")
                const idx = Number(GlobalStates.settingsOverlayRequestedPage ?? -1)
                if (key.length === 0 && idx < 0) return
                view.goTo(key.length > 0 ? key : idx)
                GlobalStates.settingsOverlayRequestedKey = ""
                GlobalStates.settingsOverlayRequestedPage = -1
            }

            Component.onCompleted: {
                overlayWin.followRequested()
                if (ArawatoStyle.panelTransitionsEnabled) {
                    overlayWin.reveal = 0.0
                    openAnim.start()
                } else {
                    overlayWin.reveal = 1.0
                }
            }
            Connections {
                target: GlobalStates
                function onSettingsOverlayRequestedKeyChanged(): void { overlayWin.followRequested() }
                function onSettingsOverlayRequestedPageChanged(): void { overlayWin.followRequested() }
            }
            Binding { target: GlobalStates; property: "settingsOverlayCurrentPage"; value: view.pageIndex }

            MouseArea { anchors.fill: parent; onClicked: GlobalStates.settingsOverlayOpen = false }
            ArawatoSettingsView {
                id: view
                anchors.centerIn: parent
                width: Math.min(1080, parent.width - 48)
                height: Math.min(720, parent.height - 48)
                windowed: false
                focus: true
                opacity: overlayWin.reveal
                transform: Translate {
                    y: (1.0 - overlayWin.reveal) * -8
                }
                onCloseRequested: GlobalStates.settingsOverlayOpen = false
            }
        }
    }

    LazyLoader {
        id: windowLoader
        active: root.worn && !root.overlayMode && GlobalStates.settingsOverlayOpen && !GlobalStates.screenLocked
        component: Window {
            id: floatWin
            visible: true
            title: Translation.tr("aRaWaTo Settings")
            width: 1080
            height: 720
            minimumWidth: 760
            minimumHeight: 460
            color: ArawatoStyle.carbon

            onClosing: close => {
                close.accepted = true
                GlobalStates.settingsOverlayOpen = false
            }

            function followRequested(): void {
                const key = String(GlobalStates.settingsOverlayRequestedKey ?? "")
                const idx = Number(GlobalStates.settingsOverlayRequestedPage ?? -1)
                if (key.length === 0 && idx < 0) return
                winView.goTo(key.length > 0 ? key : idx)
                GlobalStates.settingsOverlayRequestedKey = ""
                GlobalStates.settingsOverlayRequestedPage = -1
            }

            Component.onCompleted: floatWin.followRequested()
            Connections {
                target: GlobalStates
                function onSettingsOverlayRequestedKeyChanged(): void { floatWin.followRequested() }
                function onSettingsOverlayRequestedPageChanged(): void { floatWin.followRequested() }
                function onSettingsRaiseRequestChanged(): void { floatWin.requestActivate() }
            }
            Binding { target: GlobalStates; property: "settingsOverlayCurrentPage"; value: winView.pageIndex }

            ArawatoSettingsView {
                id: winView
                anchors.fill: parent
                windowed: true
                focus: true
                onCloseRequested: GlobalStates.settingsOverlayOpen = false
            }
        }
    }
}
