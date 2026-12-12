import QtQuick

// What a page shows while it has nothing: its glyph as a body of light coming apart, a line that says so and one that
// says what will appear.
Column {
    id: root

    property string icon: ""
    property string title: ""
    property string note: ""

    width: NihilStyle.s(340)
    spacing: NihilStyle.s(6)

    NLight {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.icon.length > 0
        width: NihilStyle.s(210)
        height: NihilStyle.s(150)
        centre: Qt.point(0.44, 0.54)
        reach: 0.95
        paper: !NihilStyle.dark
        icon: root.icon
    }
    NText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.title
        font.pixelSize: NihilStyle.textLarge
        font.weight: Font.Medium
    }
    NText {
        width: parent.width
        visible: root.note.length > 0
        horizontalAlignment: Text.AlignHCenter
        text: root.note
        font.pixelSize: NihilStyle.textSmall
        color: NihilStyle.textSecondary
        wrapMode: Text.Wrap
        maximumLineCount: 2
    }
}
