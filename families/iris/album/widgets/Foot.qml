import QtQuick
import qs.modules.iris.widgets

// The two lines every widget of Album signs with: what it is, or what it says, and the detail under it.
Column {
    id: root
    required property var leaf
    property string title: ""
    property string detail: ""
    property real size: 14.5
    property bool trailing: false
    FaceText {
        face: root.leaf.face
        width: root.width
        visible: text.length > 0
        horizontalAlignment: root.trailing ? Text.AlignRight : Text.AlignLeft
        text: root.title
        size: root.size
        weight: Font.DemiBold
        color: root.leaf.ink
    }
    FaceText {
        face: root.leaf.face
        width: root.width
        visible: text.length > 0
        horizontalAlignment: root.trailing ? Text.AlignRight : Text.AlignLeft
        text: root.detail
        size: 12
        color: root.leaf.ink2
    }
}
