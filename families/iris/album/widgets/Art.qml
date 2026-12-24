import QtQuick
import qs.modules.iris.components

// The one drawing of a card, in light: it stands off the words and runs past the edge.
IrisLight {
    id: root
    required property var leaf
    paper: root.leaf.bare ? false : root.leaf.tone.light
    tint: root.leaf.spark
    warmth: root.leaf.spark2
    interactive: root.leaf.face?.moving ?? false
}
