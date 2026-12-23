import QtQuick
import qs.modules.iris.style

// The day as its twenty-four hours, a capsule each: how much of one was used is how tall it stands, the hour that runs is
// the brightest. `levels` are 0 to 1, by hour.
Item {
    id: root
    required property var leaf
    property var levels: []
    property int hour: -1
    readonly property real step: root.width / 24
    readonly property real bar: Math.max(2, Math.round(root.step * 0.62))
    Repeater {
        model: 24
        Rectangle {
            required property int index
            readonly property real level: Math.max(0, Math.min(1, Number(root.levels[index]) || 0))
            width: root.bar
            height: Math.max(width, Math.round(root.height * level))
            x: Math.round(index * root.step + (root.step - width) / 2)
            y: root.height - height
            radius: width / 2
            color: level > 0.001 ? (index === root.hour ? root.leaf.ink : root.leaf.spark) : root.leaf.key
        }
    }
}
