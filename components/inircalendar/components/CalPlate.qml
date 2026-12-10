pragma ComponentBehavior: Bound

import QtQuick
import "../state"

Item {
    id: root

    property color color: "transparent"
    property real radius: 0
    property bool lit: false
    default property alias content: host.data

    Loader {
        id: irisLoader
        anchors.fill: parent
        active: CalendarStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisPlateBridge.qml") : ""
        onLoaded: {
            item.color = Qt.binding(() => root.color)
            item.radius = Qt.binding(() => root.radius)
            item.lit = Qt.binding(() => root.lit)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !CalendarStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root.radius
        color: root.color
        border.width: root.color.a > 0 && !(CalendarStyle.isNihil && root.lit) ? 1 : 0
        border.color: CalendarStyle.plateEdge
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
