import QtQuick
import qs.services
import qs.modules.common
import qs.modules.nihil.style

// NiHiL's Settings as its own window. It draws no frame of its own besides the view's head (move, fill the screen,
// close), so it looks the same under Niri and Umbriel, which leave decorations to the app.
SettingsWindow {
    id: root

    title: Translation.tr("NiHiL Settings")
    width: 1260
    height: 830
    minimumWidth: 860
    minimumHeight: 520
    color: NihilStyle.background
    onAsked: page => view.goTo(page)
    onLeaving: view.remember()

    NihilSettingsView {
        id: view
        anchors.fill: parent
        focus: true
        windowed: true
        onCloseRequested: root.close()
        onOverlayRequested: index => root.toOverlay(index)
        Component.onCompleted: view.recall()
    }
}
