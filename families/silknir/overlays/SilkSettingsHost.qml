pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.modules.silknir.core

// Lightweight parts.settingsHost bridge for SiLKNiR.
// Keeps zero Wayland windows alive at startup; syncs GlobalStates.settingsOverlayOpen and requested
// page keys (`inir settings`) with SilkState.settingsOpen / SilkState.settingsPage.
Scope {
    id: root

    readonly property var pageKeys: [
        "look", "bars", "quick", "widgets", "wallpapers",
        "drawer", "frame", "lock", "notifications", "system"
    ]

    function _followRequestedPage(): void {
        if (!SilkState.worn) return
        const reqKey = String(GlobalStates.settingsOverlayRequestedKey ?? "").trim().toLowerCase()
        const reqIdx = Number(GlobalStates.settingsOverlayRequestedPage ?? -1)
        if (reqKey.length > 0) {
            if (root.pageKeys.includes(reqKey))
                SilkState.settingsPage = reqKey
            else if (reqKey === "background" || reqKey === "wallpaper" || reqKey === "backdrop")
                SilkState.settingsPage = "wallpapers"
            else if (reqKey === "desktop" || reqKey === "widget")
                SilkState.settingsPage = "widgets"
            else if (reqKey === "overview" || reqKey === "launcher" || reqKey === "search")
                SilkState.settingsPage = "drawer"
            else if (reqKey === "osd" || reqKey === "notif" || reqKey === "toasts")
                SilkState.settingsPage = "notifications"
            else if (reqKey === "session" || reqKey === "idle")
                SilkState.settingsPage = "lock"
            else if (reqKey === "general" || reqKey === "about" || reqKey === "services" || reqKey === "hub")
                SilkState.settingsPage = "system"
            else
                SilkState.settingsPage = "look"
            GlobalStates.settingsOverlayRequestedKey = ""
        } else if (reqIdx >= 0 && reqIdx < root.pageKeys.length) {
            SilkState.settingsPage = root.pageKeys[reqIdx]
            GlobalStates.settingsOverlayRequestedPage = -1
        }
    }

    Binding {
        target: GlobalStates
        property: "settingsPageKeys"
        value: root.pageKeys
        when: SilkState.worn
    }

    Binding {
        target: GlobalStates
        property: "settingsOverlayCurrentPage"
        value: SilkState.settingsOpen ? Math.max(0, root.pageKeys.indexOf(SilkState.settingsPage)) : -1
        when: SilkState.worn
    }

    Component.onCompleted: {
        if (SilkState.worn && GlobalStates.settingsOverlayOpen && !SilkState.settingsOpen) {
            root._followRequestedPage()
            SilkState.open("settings")
        }
    }

    Component.onDestruction: {
        const keys = GlobalStates.settingsPageKeys ?? []
        if (keys.length === root.pageKeys.length && keys[0] === "look")
            GlobalStates.settingsPageKeys = []
    }

    Connections {
        target: SilkState.worn ? GlobalStates : null
        function onSettingsOverlayOpenChanged(): void {
            if (GlobalStates.settingsOverlayOpen) {
                root._followRequestedPage()
                if (!SilkState.settingsOpen)
                    SilkState.open("settings")
            } else if (SilkState.settingsOpen) {
                SilkState.close("settings")
            }
        }
        function onSettingsOverlayRequestedKeyChanged(): void { root._followRequestedPage() }
        function onSettingsOverlayRequestedPageChanged(): void { root._followRequestedPage() }
    }

    Connections {
        target: SilkState.worn ? SilkState : null
        function onSettingsOpenChanged(): void {
            if (SilkState.settingsOpen) {
                if (!GlobalStates.settingsOverlayOpen)
                    GlobalStates.settingsOverlayOpen = true
            } else if (GlobalStates.settingsOverlayOpen) {
                GlobalStates.settingsOverlayOpen = false
            }
        }
    }
}
