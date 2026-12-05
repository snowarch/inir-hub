import QtQuick
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.waffle.looks

BarButton {
    id: root

    checked: GlobalStates.searchOpen && LauncherSearch.query === ""
    tip: Translation.tr("Start")
    onClicked: GlobalStates.searchOpen = !GlobalStates.searchOpen
    onContextRequested: menu.popupFrom(root)

    LEmblem {
        anchors.centerIn: parent
        size: Math.round(Lattice.barIcon * 0.84)
        lit: root.checked || root.hovered
        held: root.held
    }

    LContextMenu {
        id: menu
        rows: [
            { label: Translation.tr("Terminal"), icon: "terminal", run: () => AppLauncher.launch("terminal") },
            { label: Translation.tr("Task Manager"), icon: "monitoring", run: () => AppLauncher.launch("taskManager") },
            { label: Translation.tr("Settings"), icon: "settings", run: () => GlobalStates.toggleSettings() },
            { label: Translation.tr("File Explorer"), icon: "folder", run: () => Qt.openUrlExternally(Directories.home) },
            { line: true },
            { label: Translation.tr("Search"), icon: "search", run: () => ShellExec.ipc("overview", "toggle") }
        ]
    }
}
