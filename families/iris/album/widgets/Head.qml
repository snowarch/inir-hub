import QtQuick
import qs.modules.iris.widgets

// How every widget of Album opens: what it is at the left, how it stands at the right, both small and in one line.
Item {
    id: root
    required property var leaf
    property string title: ""
    property string state: ""
    property bool loud: false
    height: name.height
    width: parent?.width ?? 0
    FaceText {
        id: name
        face: root.leaf.face
        width: Math.min(Math.ceil(implicitWidth), root.width)
        text: root.title
        size: 13.5
        weight: Font.DemiBold
        color: root.leaf.ink
    }
    FaceText {
        id: said
        face: root.leaf.face
        visible: text.length > 0 && width > root.leaf.face.dp(28)
        anchors.right: parent.right
        anchors.baseline: name.baseline
        width: Math.min(Math.ceil(implicitWidth), root.width - name.width - root.leaf.face.dp(8))
        horizontalAlignment: Text.AlignRight
        text: root.state
        size: 12.5
        font.features: ({ "tnum": 1 })
        color: root.loud ? root.leaf.spark : root.leaf.ink3
    }
}
