import QtQuick
import qs.modules.iris.style
import qs.modules.iris.components

// What a widget is known by in the gallery: its glyph in light on a small black card, one for each and all alike. By day it
// is ink on paper. In colour while it is out on the desktop or under the hand, graphite while it waits.
Rectangle {
    id: root
    property string glyph: ""
    property bool lit: false
    property real reach: 0.98
    property point centre: Qt.point(0.5, 0.5)
    radius: Math.round(root.width * 0.24)
    color: IrisTone.light ? IrisTone.ground : IrisTone.deep
    IrisLight {
        anchors.fill: parent
        glyph: root.glyph || "widgets"
        interactive: false
        apart: 0
        reach: root.reach
        centre: root.centre
        tint: root.lit ? IrisTone.spark : IrisTone.ink3
        warmth: root.lit ? IrisTone.spark2 : IrisTone.ink3
        awake: root.lit
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(IrisTone.ink, 0.09) // iris-literal: the card's edge
    }
}
