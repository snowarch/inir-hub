import QtQuick
import qs
import qs.services
import qs.services.deferred
import qs.modules.waffle.looks

BarButton {
    id: root

    checked: GlobalStates.searchOpen && LauncherSearch.query !== ""
    squeeze: true
    tip: Translation.tr("Search")
    onClicked: GlobalStates.searchOpen = !GlobalStates.searchOpen

    LIcon {
        anchors.centerIn: parent
        name: "search"
        filled: root.checked
        size: Lattice.s(20)
    }
}
