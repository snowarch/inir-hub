import QtQuick
import qs.services
import qs.modules.common
import qs.modules.ansi.style

// Settings in a window of its own. The view draws its own frame, so it looks the same under Niri and Umbriel.
SettingsWindow {
    id: root

    title: Translation.tr("ANSi Settings")
    width: 1200
    height: 800
    minimumWidth: 760
    minimumHeight: 480
    color: Tui.bg
    onAsked: page => view.goTo(page)
    onLeaving: view.remember()

    AnsiSettingsView {
        id: view
        anchors.fill: parent
        focus: true
        windowed: true
        onCloseRequested: root.close()
        onOverlayRequested: index => root.toOverlay(index)
        Component.onCompleted: view.recall()
    }
}
