import QtQuick
import Quickshell
import qs.services
import qs.modules.arawato.style
Window {
    id: root; visible: true; title: Translation.tr("aRaWaTo Settings"); width: 1040; height: 700; minimumWidth: 760; minimumHeight: 460; color: ArawatoStyle.carbon; onClosing: Qt.quit()
    ArawatoSettingsView { id: view; anchors.fill: parent; windowed: true; onCloseRequested: root.close(); Component.onCompleted: { const start = Quickshell.env("QS_SETTINGS_PAGE") ?? ""; if (start.length > 0) view.goTo(start) } }
}

