import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.ansi.style

// Settings in a window of its own. The view draws its own frame, so it looks the same under Niri and Umbriel.
Window {
    id: root

    visible: true
    title: Translation.tr("ANSi Settings")
    width: 1200
    height: 800
    minimumWidth: 760
    minimumHeight: 480
    color: Tui.bg
    onClosing: { view.remember(); Qt.quit() }

    Connections {
        target: Hub
        ignoreUnknownSignals: true
        function onNavigationRequested(): void { view.goTo("hub") }
    }
    AnsiSettingsView {
        id: view
        anchors.fill: parent
        focus: true
        windowed: true
        onCloseRequested: root.close()
        onOverlayRequested: index => {
            view.remember()
            Quickshell.execDetached([Quickshell.shellPath("scripts/inir"), "ipc", "settings", "openOverlayAt", String(index)])
            Qt.quit()
        }
        // The page a link named, else where it was left.
        Component.onCompleted: {
            const start = Quickshell.env("QS_SETTINGS_PAGE") ?? ""
            view.recall()
            if (start.length > 0) view.goTo(start)
        }
    }
}
