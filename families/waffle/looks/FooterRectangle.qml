import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.waffle.looks

Rectangle {
    Layout.fillHeight: false
    Layout.fillWidth: true
    color: Lattice.footer
    bottomLeftRadius: Math.max(0, Lattice.radiusPanel - 1)
    bottomRightRadius: bottomLeftRadius

    implicitWidth: Lattice.s(358)
    implicitHeight: Lattice.s(47)
}
