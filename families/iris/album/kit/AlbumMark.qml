import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.style

// A glyph that acts, bare: under the hand it takes a soft plate, and pressed it gives a little, as Music's keys do. The one
// that plays is `solid`: a disc of the page's ink with the glyph cut in its paper.
MouseArea {
    id: root

    property string glyph: ""
    property string label: ""
    property bool filled: true
    property bool on: false
    property real size: Math.round(22 * IrisStyle.density)
    property color ink: root.on ? IrisStyle.accent : IrisStyle.text
    property bool plate: true
    property bool solid: false
    property color cut: IrisTone.solidInk

    implicitWidth: Math.round(root.size * 1.75)
    implicitHeight: implicitWidth
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    opacity: root.enabled ? 1 : 0.35
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Keys.onReturnPressed: root.clicked(null)
    Keys.onSpacePressed: root.clicked(null)

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: root.solid ? root.ink : root.pressed ? Qt.alpha(root.ink, 0.18) : Qt.alpha(root.ink, 0.1) // iris-literal: a plate of the glyph's own ink
        scale: root.solid && root.pressed ? 0.94 : 1
        opacity: root.solid ? root.containsMouse ? 0.86 : 1 : root.plate && (root.containsMouse || root.activeFocus) ? 1 : 0
        Behavior on scale { NumberAnimation { duration: IrisStyle.duration(160); easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root.solid && root.activeFocus
        radius: Math.min(width, height) / 2
        color: "transparent"
        border.width: 2
        border.color: root.ink
    }
    MaterialSymbol {
        anchors.centerIn: parent
        text: root.glyph
        fill: root.filled ? 1 : 0
        iconSize: root.size
        color: root.solid ? root.cut : root.ink
        scale: root.pressed ? 0.86 : 1
        Behavior on scale { NumberAnimation { duration: IrisStyle.duration(160); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }
}
