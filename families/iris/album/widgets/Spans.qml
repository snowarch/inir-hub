import QtQuick
import qs.modules.iris.widgets

// A length of time as its figures, each with its unit in small beside it: [{ value, unit }].
Row {
    id: root
    required property var leaf
    property var parts: []
    property real size: 48
    x: -root.leaf.face.dp(2)
    spacing: root.leaf.face.dp(7)
    Repeater {
        model: root.parts
        Row {
            id: part
            required property var modelData
            spacing: root.leaf.face.dp(2)
            Figure { id: figure; face: root.leaf.face; text: part.modelData.value; size: root.size; tone: root.leaf.ink }
            FaceText { face: root.leaf.face; anchors.baseline: figure.baseline; text: part.modelData.unit; size: Math.max(13, root.size * 0.3); weight: Font.DemiBold; color: root.leaf.ink2 }
        }
    }
}
