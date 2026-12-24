import QtQuick
import qs.modules.iris.style

// A clock face with nothing on it but twelve marks and its hands.
Item {
    id: root
    required property var leaf
    property var time: new Date()
    property bool seconds: true
    readonly property real r: Math.min(root.width, root.height) / 2
    readonly property real minute: root.time.getMinutes() + (root.seconds ? root.time.getSeconds() / 60 : 0)

    Repeater {
        model: 12
        Item {
            required property int index
            x: root.width / 2
            y: root.height / 2
            rotation: index * 30
            Rectangle {
                readonly property bool quarter: parent.index % 3 === 0
                width: root.r * (quarter ? 0.055 : 0.04)
                height: root.r * (quarter ? 0.17 : 0.1)
                x: -width / 2
                y: -root.r * 0.98
                radius: width / 2
                antialiasing: true
                color: quarter ? root.leaf.ink : Qt.alpha(root.leaf.ink, 0.4)
            }
        }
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
    Hand { reach: 0.52; weight: 0.095; rotation: ((root.time.getHours() % 12) + root.time.getMinutes() / 60) * 30 }
    Hand { reach: 0.84; weight: 0.075; rotation: root.minute * 6 }
    Item {
        visible: root.seconds
        x: root.width / 2
        y: root.height / 2
        rotation: root.time.getSeconds() * 6
        Rectangle { width: Math.max(1.5, root.r * 0.022); height: root.r * 1.06; x: -width / 2; y: -root.r * 0.88; radius: width / 2; antialiasing: true; color: root.leaf.spark }
    }
    Rectangle { anchors.centerIn: parent; width: Math.round(root.r * 0.11); height: width; radius: width / 2; color: root.seconds ? root.leaf.spark : root.leaf.ink }
}
