pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions

Rectangle {
    id: root
    default property alias contents: content.data
    readonly property alias contentWidth: content.width
    property var theme: null
    property color accent: theme ? theme.water : Appearance.colors.colPrimary
    property real tintStrength: 0.025
    implicitHeight: content.implicitHeight + 24
    implicitWidth: content.implicitWidth + 24
    color: theme ? theme.tint(theme.panelBase, accent, tintStrength) : Appearance.colors.colLayer1Base
    radius: Appearance.rounding.large
    border.width: 1
    border.color: theme ? theme.tint(color, theme.ink, 0.13) : Appearance.colors.colLayer0Border
    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8
    }
}
