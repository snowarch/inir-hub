import QtQuick
import qs.modules.iris.widgets

// A figure in Album's hand: the person's own weight, two steps bolder and set tight, in a box that is its digits' own, so it
// lines up with what stands beside it and under it. `parts` are figures with a unit each ("15 h 26 min").
Item {
    id: root
    required property var leaf
    property var parts: []
    property string text: ""
    property real size: 46
    property color tone: root.leaf.ink
    property bool rolls: true
    readonly property var shown: root.parts.length > 0 ? root.parts : [{ value: root.text, unit: "" }]
    implicitWidth: row.width
    implicitHeight: Math.round(metrics.capitalHeight)
    FontMetrics { id: metrics; font.family: root.leaf.face.fontNumbers; font.pixelSize: root.leaf.face.px(root.size); font.weight: Math.min(700, root.leaf.face.figureWeight + 200) }
    Row {
        id: row
        x: -Math.round(root.leaf.face.px(root.size) * 0.045) // a digit's own left bearing
        spacing: Math.round(root.leaf.face.px(root.size) * 0.16)
        Repeater {
            model: root.shown.length
            Row {
                id: part
                required property int index
                readonly property var entry: root.shown[part.index] ?? ({ value: "", unit: "" })
                spacing: Math.round(root.leaf.face.px(root.size) * 0.05)
                FaceFigure {
                    id: figure
                    face: root.leaf.face
                    y: root.implicitHeight - Math.round(baselineOffset)
                    text: String(part.entry.value)
                    size: root.size
                    tone: root.tone
                    rolls: root.rolls
                    font.weight: metrics.font.weight
                }
                FaceText {
                    face: root.leaf.face
                    visible: text.length > 0
                    y: root.implicitHeight - Math.round(baselineOffset)
                    text: String(part.entry.unit ?? "")
                    size: Math.max(12, root.size * 0.36)
                    weight: Font.DemiBold
                    color: root.leaf.ink2
                }
            }
        }
    }
}
