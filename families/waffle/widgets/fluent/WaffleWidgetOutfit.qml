pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.waffle.looks

Item {
    id: root
    property var widget: null
    // The sheet host owns the inspector, not the widget's selection ring.
    property bool hostedElsewhere: false
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: (root.widget?.editSelected ?? false) || (root.widget?.editHovered ?? false)
        radius: Looks.radius.large
        color: "transparent"
        border.width: root.widget?.editSelected ? 2 : 1
        border.color: root.widget?.editSelected ? Looks.colors.accent : Looks.settings.strokeStrong
        antialiasing: true
    }
}
