pragma ComponentBehavior: Bound
import qs
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.common
import qs.modules.arawato.style
import "ArawatoOptions.js" as Options
Scope {
    id: root
    readonly property bool overlayEnabled: Config.options?.arawato?.settings?.overlay ?? false
    Binding { target: GlobalStates; property: "settingsPageKeys"; value: Options.pages.map(p => p.id) }
    Component.onDestruction: GlobalStates.settingsPageKeys = []
    LazyLoader {
        active: root.overlayEnabled && GlobalStates.settingsOverlayOpen
        component: PanelWindow {
            id: overlayWin
            anchors { top: true; bottom: true; left: true; right: true }
            color: Qt.rgba(ArawatoStyle.carbon.r, ArawatoStyle.carbon.g, ArawatoStyle.carbon.b, 0.55)
            WlrLayershell.namespace: "arawatoSettings"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            function followRequested(): void { const key = GlobalStates.settingsOverlayRequestedKey; const idx = GlobalStates.settingsOverlayRequestedPage; if (key.length === 0 && idx < 0) return; view.goTo(key.length > 0 ? key : idx); GlobalStates.settingsOverlayRequestedKey = ""; GlobalStates.settingsOverlayRequestedPage = -1 }
            Component.onCompleted: overlayWin.followRequested()
            Connections { target: GlobalStates; function onSettingsOverlayRequestedKeyChanged(): void { overlayWin.followRequested() } function onSettingsOverlayRequestedPageChanged(): void { overlayWin.followRequested() } }
            Binding { target: GlobalStates; property: "settingsOverlayCurrentPage"; value: view.pageIndex }
            MouseArea { anchors.fill: parent; onClicked: GlobalStates.settingsOverlayOpen = false }
            ArawatoSettingsView { id: view; anchors.centerIn: parent; width: Math.min(1040, parent.width - 48); height: Math.min(700, parent.height - 48); windowed: false; focus: true; onCloseRequested: GlobalStates.settingsOverlayOpen = false }
        }
    }
}

