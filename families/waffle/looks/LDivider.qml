import QtQuick

Rectangle {
    property bool vertical: false

    implicitWidth: vertical ? 1 : Lattice.s(16)
    implicitHeight: vertical ? Lattice.s(16) : 1
    color: Lattice.divider
}
