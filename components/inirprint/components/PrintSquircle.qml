pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    property color tint: PrinterStyle.gray
    property string glyph: "print"
    property real glyphShare: 0.62
    readonly property bool _inlineSmall: Math.min(root.width, root.height) <= 20

    Loader {
        id: irisLoader
        anchors.fill: parent
        active: PrinterStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisSquircleBridge.qml") : ""
        onLoaded: {
            item.tint = Qt.binding(() => root.tint)
            item.glyph = Qt.binding(() => root.glyph)
            item.glyphShare = Qt.binding(() => root.glyphShare)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !PrinterStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root._inlineSmall || PrinterStyle.isAnsi ? 0 : Math.round(Math.min(width, height) * (PrinterStyle.isNihil ? 0.5 : 0.28))
        color: root._inlineSmall ? "transparent" : (PrinterStyle.isNihil ? PrinterStyle.fillHover : (PrinterStyle.isAnsi ? PrinterStyle.fill : PrinterStyle.tintFill(root.tint)))
        border.width: PrinterStyle.isAnsi && !root._inlineSmall ? 1 : 0
        border.color: PrinterStyle.border

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.glyph
            fill: 1
            iconSize: Math.round(Math.min(root.width, root.height) * (root._inlineSmall ? 0.92 : root.glyphShare))
            color: root.tint
        }
    }
}
