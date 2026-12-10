import QtQuick
import QtQuick.Layouts
import qs.modules.waffle.looks

ColumnLayout {
    id: root

    property alias context: searchResults.context
    property alias currentIndex: searchResults.currentIndex

    spacing: Lattice.space4

    TagStrip {
        context: root.context
        Layout.fillWidth: true
        Layout.leftMargin: Lattice.space7
        Layout.rightMargin: Lattice.space7
    }

    SearchResults {
        id: searchResults
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: Lattice.space7
        Layout.rightMargin: Lattice.space7
        Layout.bottomMargin: Lattice.space5
    }
}
