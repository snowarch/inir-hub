pragma ComponentBehavior: Bound

import QtQuick
import "../state"

Item {
    id: root

    property color color: "transparent"
    property real radius: 0
    property color strokeColor: "transparent"
    property real strokeWidth: 0
    default property alias content: host.data

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.color
        border.width: root.strokeWidth
        border.color: root.strokeColor

        Behavior on color {
            enabled: CalendarStyle.motionEnabled
            ColorAnimation { duration: CalendarStyle.feedbackDuration }
        }
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
