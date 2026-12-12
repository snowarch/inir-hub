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

ColumnLayout {
    id: root
    spacing: 0
    function close(): void { GlobalStates.searchOpen = false }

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
                LAvatar { size: Lattice.s(32); accountName: account.tip }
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
