pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

// 5-family squircle emblem matching PrintSquircle / CalSquircle / ConnectSquircle (bridges IrisSquircle in iRiS!).
Item {
    id: root

    property color tint: VoiceStyle.accent
    property string glyph: "mic"
    property real glyphShare: 0.62
    readonly property bool _inlineSmall: Math.min(root.width, root.height) <= 20

    Loader {
        id: irisLoader
        anchors.fill: parent
        active: VoiceStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisSquircleBridge.qml") : ""
        onLoaded: {
            item.tint = Qt.binding(() => root.tint)
            item.glyph = Qt.binding(() => root.glyph)
            item.glyphShare = Qt.binding(() => root.glyphShare)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !VoiceStyle.isIris || irisLoader.status !== Loader.Ready
        radius: root._inlineSmall || VoiceStyle.isAnsi ? 0 : Math.round(Math.min(width, height) * (VoiceStyle.isNihil ? 0.5 : 0.28))
        color: root._inlineSmall ? "transparent"
            : (VoiceStyle.isNihil ? VoiceStyle.fillHover : (VoiceStyle.isAnsi ? VoiceStyle.fill : VoiceStyle.tintFill(root.tint)))
        border.width: VoiceStyle.isAnsi && !root._inlineSmall ? 1 : 0
        border.color: VoiceStyle.border

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.glyph
            fill: 1
            iconSize: Math.round(Math.min(root.width, root.height) * (root._inlineSmall ? 0.92 : root.glyphShare))
            color: root.tint
        }
    }
}
