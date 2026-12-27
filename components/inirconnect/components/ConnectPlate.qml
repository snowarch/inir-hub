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
        active: ConnectStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisPlateBridge.qml") : ""
        onLoaded: {
            item.color = Qt.binding(() => root.color)
            item.radius = Qt.binding(() => root.radius)
            item.lit = Qt.binding(() => root.lit)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !ConnectStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root.radius
        color: ConnectStyle.isAnsi && !root.lit && Qt.colorEqual(root.color, ConnectStyle.formPlate) ? "transparent" : root.color
        border.width: root.color.a > 0 && !(ConnectStyle.isNihil && root.lit) ? 1 : 0
        border.color: ConnectStyle.isAnsi && root.lit ? ConnectStyle.accent : ConnectStyle.plateEdge
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
