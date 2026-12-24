import QtQuick
import qs.modules.iris.style
import qs.modules.iris.album.kit

// A clock face: its sixty minutes in light and its hands.
Item {
    id: root
    required property var leaf
    property var time: new Date()
    property bool seconds: true
    readonly property real r: Math.min(root.width, root.height) / 2
    readonly property real minute: root.time.getMinutes() + (root.seconds ? root.time.getSeconds() / 60 : 0)

    // The hour as sixty marks, lit as far as the minute hand has come.
    AlbumMeter {
        anchors.fill: parent
        marks: 60
        every: 5
        stroke: root.r * 0.11
        weight: Math.max(1.5, root.r * 0.026)
        value: (Math.floor(root.minute) + 1) / 60
        tint: root.leaf.spark
        hot: root.leaf.ink
        rest: Qt.alpha(root.leaf.ink, 0.2) // iris-literal: the minutes to come
    }
    component Hand: Item {
        id: hand
        property real reach: 0.5
        property real weight: 0.09
        x: root.width / 2
        y: root.height / 2
        Rectangle { width: root.r * 0.035; height: root.r * 0.2; x: -width / 2; y: -height; radius: width / 2; antialiasing: true; color: root.leaf.ink }
        Rectangle { width: root.r * hand.weight; height: root.r * (hand.reach - 0.14); x: -width / 2; y: -root.r * hand.reach; radius: width / 2; antialiasing: true; color: root.leaf.ink }
    }
    Hand { reach: 0.46; weight: 0.085; rotation: ((root.time.getHours() % 12) + root.time.getMinutes() / 60) * 30 }
    Hand { reach: 0.74; weight: 0.07; rotation: root.minute * 6 }
    Item {
        visible: root.seconds
        x: root.width / 2
        y: root.height / 2
        rotation: root.time.getSeconds() * 6
        Rectangle { width: Math.max(1.5, root.r * 0.022); height: root.r * 1.06; x: -width / 2; y: -root.r * 0.88; radius: width / 2; antialiasing: true; color: root.leaf.spark }
    }
    Rectangle { anchors.centerIn: parent; width: Math.round(root.r * 0.11); height: width; radius: width / 2; color: root.seconds ? root.leaf.spark : root.leaf.ink }
}
