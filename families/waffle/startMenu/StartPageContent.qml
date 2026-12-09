pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.waffle.looks

// Start uses the same Fluent kit as the taskbar and Settings. Pins are a viewport,
// not a truncated list: every configured application remains reachable.
ColumnLayout {
    id: root
    spacing: 0
    signal allAppsClicked()
    readonly property var options: Config.options?.waffles?.startMenu ?? ({})
    readonly property var pinnedApps: Config.options?.apps?.pinned ?? []
    readonly property bool showLabels: root.options.showLabels ?? true
    readonly property real textScale: Math.max(0.8, Math.min(1.5, root.options.scale ?? 1))
    readonly property bool showRunning: (root.options.layout ?? "balanced") === "balanced" && height >= Lattice.s(300)
    readonly property var openApps: TaskbarApps.apps.filter(app => (app?.toplevels?.length ?? 0) > 0)
        .slice(0, root.height >= Lattice.s(480) ? 4 : root.height >= Lattice.s(400) ? 2 : 1)

    function close(): void { GlobalStates.searchOpen = false }
    function focusApp(app: var): void {
        const toplevel = app?.toplevels?.[0] ?? null
        const niriId = Number(toplevel?.niriWindowId ?? -1)
        if (CompositorService.isNiri && niriId > 0) NiriService.focusWindow(niriId)
        else toplevel?.activate()
        root.close()
    }
    function launch(id: string): void {
        const entry = DesktopEntries.heuristicLookup(id)
        if (entry) { AppSearch.launchEntry(entry); root.close() }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: Lattice.space7
        Layout.rightMargin: Lattice.space7
        Layout.bottomMargin: Lattice.space5
        spacing: Lattice.space4

        RowLayout {
            Layout.fillWidth: true
            LText { text: Translation.tr("Pinned"); strong: true; Layout.fillWidth: true }
            LButton {
                text: Translation.tr("All apps")
                icon: "chevron-right"
                onClicked: root.allAppsClicked()
            }
        }

        GridView {
            id: pins
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Lattice.s(80)
            readonly property int columns: Math.max(1, Math.min(Math.max(3, Math.min(8, root.options.columns ?? 6)), Math.floor(width / Lattice.s(76))))
            cellWidth: Math.floor(width / columns)
            cellHeight: root.showLabels ? Lattice.s(68 + 20 * root.textScale) : Lattice.s(64)
            model: root.pinnedApps
            clip: true
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            currentIndex: count > 0 ? 0 : -1
            ScrollBar.vertical: LScrollBar {}

            function focusIndex(next: int): void {
                if (!count) return
                currentIndex = Math.max(0, Math.min(count - 1, next))
                positionViewAtIndex(currentIndex, GridView.Contain)
                currentItem?.forceActiveFocus()
            }

            delegate: LButton {
                id: tile
                required property string modelData
                required property int index
                readonly property var entry: DesktopEntries.heuristicLookup(tile.modelData)
                width: pins.cellWidth - Lattice.space2
                height: pins.cellHeight - Lattice.space2
                kind: "subtle"
                radius: Lattice.radiusCard
                tip: tile.entry?.name ?? tile.modelData
                activeFocusOnTab: tile.index === pins.currentIndex
                onClicked: { pins.currentIndex = tile.index; root.launch(tile.modelData) }
                onContextRequested: { appMenu.appId = tile.modelData; appMenu.popupFrom(tile) }
                Keys.onLeftPressed: pins.focusIndex(tile.index - 1)
                Keys.onRightPressed: pins.focusIndex(tile.index + 1)
                Keys.onUpPressed: pins.focusIndex(tile.index - pins.columns)
                Keys.onDownPressed: pins.focusIndex(tile.index + pins.columns)
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Home) pins.focusIndex(0)
                    else if (event.key === Qt.Key_End) pins.focusIndex(pins.count - 1)
                    else return
                    event.accepted = true
                }
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - Lattice.space3
                    spacing: Lattice.space3
                    LAppIcon { appId: tile.modelData; size: Lattice.s(36); Layout.alignment: Qt.AlignHCenter }
                    LText {
                        visible: root.showLabels
                        Layout.fillWidth: true
                        text: tile.tip
                        kind: "caption"
                        font.pixelSize: Math.round(Lattice.caption * root.textScale)
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
            LText {
                visible: pins.count === 0
                anchors.centerIn: parent
                width: parent.width
                text: Translation.tr("Pin apps from All apps")
                color: Lattice.textSecondary
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        LText {
            visible: root.showRunning
            Layout.fillWidth: true
            text: Translation.tr("Running apps")
            strong: true
        }
        GridLayout {
            visible: root.showRunning && root.openApps.length > 0
            Layout.fillWidth: true
            columns: width < Lattice.s(420) ? 1 : 2
            rowSpacing: Lattice.space2
            columnSpacing: Lattice.space3
            Repeater {
                model: root.openApps
                LButton {
                    id: running
                    required property var modelData
                    readonly property string appId: running.modelData?.appId ?? ""
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: Lattice.s(48)
                    kind: "subtle"
                    tip: DesktopEntries.heuristicLookup(running.appId)?.name ?? running.appId
                    onClicked: root.focusApp(running.modelData)
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Lattice.space3
                        spacing: Lattice.space3
                        LAppIcon { appId: running.appId; size: Lattice.s(28) }
                        LText { Layout.fillWidth: true; text: running.tip }
                        Rectangle { width: Lattice.s(5); height: width; radius: width / 2; color: Lattice.accent }
                    }
                }
            }
        }
        LText {
            visible: root.showRunning && root.openApps.length === 0
            Layout.fillWidth: true
            Layout.bottomMargin: Lattice.space3
            text: Translation.tr("Apps you open show up here")
            color: Lattice.textSecondary
            wrapMode: Text.WordWrap
        }
    }

    LDivider { Layout.fillWidth: true }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Lattice.space5
        Layout.rightMargin: Lattice.space5
        Layout.topMargin: Lattice.space3
        Layout.bottomMargin: Lattice.space3
        spacing: Lattice.space2
        LButton {
            id: account
            Layout.fillWidth: true
            Layout.maximumWidth: Lattice.s(260)
            implicitHeight: Lattice.s(40)
            kind: "subtle"
            tip: SystemInfo.displayName || SystemInfo.username
            onClicked: userMenu.popupFrom(account)
            RowLayout {
                anchors.fill: parent
                anchors.margins: Lattice.space2
                spacing: Lattice.space3
                LAvatar { size: Lattice.s(30) }
                LText { Layout.fillWidth: true; text: account.tip }
            }
        }
        Item { Layout.fillWidth: true }
        LButton {
            icon: "folder"; kind: "subtle"; tip: Translation.tr("Files")
            onClicked: { Qt.openUrlExternally(Directories.home); root.close() }
        }
        LButton {
            icon: "settings"; kind: "subtle"; tip: Translation.tr("Settings")
            onClicked: { GlobalStates.openSettings(); root.close() }
        }
        LButton {
            id: power
            icon: "power"; kind: "subtle"; tip: Translation.tr("Power")
            onClicked: powerMenu.popupFrom(power)
        }
    }

    LContextMenu {
        id: appMenu
        property string appId: ""
        namespace: "waffle-start-app-menu"
        rows: [
            { label: Translation.tr("Open"), icon: "open", run: () => root.launch(appMenu.appId) },
            { label: Translation.tr("Move to front"), icon: "arrow-up", run: () => Config.setNestedValue("apps.pinned", [appMenu.appId].concat(root.pinnedApps.filter(id => id !== appMenu.appId))) },
            { label: Translation.tr("Unpin"), icon: "pin-off", run: () => Config.setNestedValue("apps.pinned", root.pinnedApps.filter(id => id !== appMenu.appId)) }
        ]
    }
    LContextMenu {
        id: userMenu
        namespace: "waffle-start-account-menu"
        rows: [
            { label: SystemInfo.hostname || SystemInfo.username, detail: Translation.tr("Local account"), enabled: false },
            { label: Translation.tr("Manage my account"), icon: "person", run: () => { AppLauncher.launch("manageUser"); root.close() } },
            { line: true },
            { label: Translation.tr("Sign out"), icon: "sign-out", run: () => Session.logout() }
        ]
    }
    LContextMenu {
        id: powerMenu
        namespace: "waffle-start-power-menu"
        rows: [
            { label: Translation.tr("Lock"), icon: "lock-closed", run: () => Session.lock() },
            { label: Translation.tr("Sleep"), icon: "weather-moon", run: () => Session.suspend() },
            { label: Translation.tr("Shut down"), icon: "power", run: () => Session.poweroff() },
            { label: Translation.tr("Restart"), icon: "arrow-counterclockwise", run: () => Session.reboot() }
        ]
    }
}
