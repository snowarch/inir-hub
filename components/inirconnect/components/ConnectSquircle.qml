pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    property color tint: ConnectStyle.gray
    property string glyph: "settings"
    property real glyphShare: 0.64
    readonly property bool _inlineSmall: Math.min(root.width, root.height) <= 20

    Loader {
        id: irisLoader
        anchors.fill: parent
        active: ConnectStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisSquircleBridge.qml") : ""
        onLoaded: {
            item.tint = Qt.binding(() => root.tint)
            item.glyph = Qt.binding(() => root.glyph)
            item.glyphShare = Qt.binding(() => root.glyphShare)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !ConnectStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root._inlineSmall || ConnectStyle.isAnsi ? 0 : Math.round(Math.min(width, height) * (ConnectStyle.isNihil ? 0.5 : 0.28))
        color: root._inlineSmall ? "transparent" : (ConnectStyle.isNihil ? ConnectStyle.fillHover : (ConnectStyle.isAnsi ? ConnectStyle.fill : ConnectStyle.tintFill(root.tint)))
        border.width: ConnectStyle.isAnsi && !root._inlineSmall ? 1 : 0
        border.color: ConnectStyle.border

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.glyph
            fill: 1
            iconSize: Math.round(Math.min(root.width, root.height) * (root._inlineSmall ? 0.92 : root.glyphShare))
            color: root.tint
        }
    }
}
