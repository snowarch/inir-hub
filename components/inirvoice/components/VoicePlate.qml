pragma ComponentBehavior: Bound

import QtQuick
import "../state"

// 5-family adaptive surface plate (1:1 twin of PrintPlate / CalPlate / ConnectPlate):
// Delegates to IrisPlate in iRiS, transparent hairline frame in ANSi, borderless lit glow
// in NiHiL, and crisp plateEdge cards in Material ii & Waffle.
Item {
    id: root

    property color color: "transparent"
    property real radius: 0
    property bool lit: false
    default property alias content: host.data

    Loader {
        id: irisLoader
        anchors.fill: parent
        active: VoiceStyle.isIris
        source: active ? Qt.resolvedUrl("iris/IrisPlateBridge.qml") : ""
        onLoaded: {
            item.color = Qt.binding(() => root.color)
            item.radius = Qt.binding(() => root.radius)
            item.lit = Qt.binding(() => root.lit)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !VoiceStyle.isIris || irisLoader.status !== Loader.Ready
        radius: VoiceStyle.isAnsi ? 0 : root.radius
        color: VoiceStyle.isAnsi && !root.lit
            && (Qt.colorEqual(root.color, VoiceStyle.formPlate) || Qt.colorEqual(root.color, VoiceStyle.fill))
            ? "transparent"
            : root.color
        border.width: root.color.a > 0 && !(VoiceStyle.isNihil && root.lit) ? 1 : 0
        border.color: VoiceStyle.isAnsi && root.lit ? VoiceStyle.accent : VoiceStyle.plateEdge
    }

    Item {
        id: host
        anchors.fill: parent
    }
}
