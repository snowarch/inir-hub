import QtQuick
import qs.modules.nihil.style

// A face's head: its glyph in the accent, what it is, and one short fact at the right. `keys` holds what acts on it.
Item {
    id: root

    required property var face
    property string glyph: ""
    property string title: ""
    property string trailing: ""
    property color trailingColor: root.face.foregroundTertiary
    default property alias keys: holder.data

    width: parent ? parent.width : 0
    height: root.face.dp(22)

    NIcon {
        id: icon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.glyph.length > 0
        text: root.glyph
        size: root.face.dp(16)
        color: root.face.accent
    }
    NText {
        anchors.left: icon.visible ? icon.right : parent.left
        anchors.leftMargin: icon.visible ? root.face.dp(6) : 0
        anchors.right: fact.left
        anchors.rightMargin: root.face.dp(8)
        anchors.verticalCenter: parent.verticalCenter
        text: root.title
        font.pixelSize: root.face.dp(13)
        font.weight: Font.DemiBold
        color: root.face.foreground
    }
    NText {
        id: fact
        anchors.right: holder.left
        anchors.rightMargin: holder.width > 0 ? root.face.dp(6) : 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.trailing
        figures: true
        font.pixelSize: root.face.dp(12)
        color: root.trailingColor
    }
    Row {
        id: holder
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.face.dp(4)
    }
}
