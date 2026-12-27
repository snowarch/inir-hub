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
        active: PrinterStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisPlateBridge.qml") : ""
        onLoaded: {
            item.color = Qt.binding(() => root.color)
            item.radius = Qt.binding(() => root.radius)
            item.lit = Qt.binding(() => root.lit)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !PrinterStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root.radius
        color: PrinterStyle.isAnsi && !root.lit
            && (Qt.colorEqual(root.color, PrinterStyle.formPlate) || Qt.colorEqual(root.color, PrinterStyle.fill))
            ? "transparent"
            : root.color
        border.width: root.color.a > 0 && !(PrinterStyle.isNihil && root.lit) ? 1 : 0
        border.color: PrinterStyle.isAnsi && root.lit ? PrinterStyle.accent : PrinterStyle.plateEdge
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
