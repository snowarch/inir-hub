pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The round send key of a designed widget: in iRiS a disc in the accent, in Prism a quiet disc in the ink (the
// native faces' "+"). While the agent writes it stops it.
Rectangle {
    id: key

    required property var w
    // Whether there is something to send.
    property bool ready: true
    property var send: null

    readonly property bool busy: key.w.copilotService.isGenerating
    implicitWidth: Math.round((key.w.designIris ? 34 : 30) * key.w.scaleFactor)
    implicitHeight: implicitWidth
    radius: width / 2
    color: key.busy ? key.w.colError
        : key.w.designIris ? (key.ready ? key.w.colAccent : ColorUtils.applyAlpha(key.w.colAccent, 0.22))
        : key.w.prismKey
    Behavior on color { ColorAnimation { duration: key.w.motionFast } }

    MaterialSymbol {
        anchors.centerIn: parent
        text: key.busy ? "stop" : "arrow_upward"
        iconSize: Math.round(17 * key.w.scaleFactor)
        color: key.busy ? ColorUtils.ensureReadable(Appearance.colors.colOnError, key.w.colError, 4.5)
            : key.w.designIris ? (key.ready ? ColorUtils.ensureReadable(Appearance.colors.colOnPrimary, key.w.colAccent, 4.5) : key.w.colAccent)
            : ColorUtils.applyAlpha(key.w.surfaceInk, key.ready ? 1 : 0.6)
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler {
        onTapped: key.busy ? key.w.copilotService.stopGeneration() : (typeof key.send === "function" ? key.send() : undefined)
    }
}
