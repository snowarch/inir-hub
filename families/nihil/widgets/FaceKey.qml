import QtQuick
import qs.modules.nihil.style

// A key on a face, in the face's own inks so it reads on glass and bare on the wallpaper: a glyph, a word, or both.
// `lit` fills it with the accent (what runs, what is chosen).
MouseArea {
    id: root

    required property var face
    property string glyph: ""
    property string label: ""
    property bool lit: false
    property real glyphSize: root.face.dp(15)
    readonly property color ink: root.lit ? root.face.accentForeground : root.face.foreground

    implicitWidth: root.label.length > 0 ? row.implicitWidth + root.face.dp(22) : root.face.dp(30)
    implicitHeight: root.face.dp(30)
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    Accessible.role: Accessible.Button
    Accessible.name: root.label

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.lit ? root.face.accent : Qt.alpha(root.face.foreground, root.pressed ? 0.2 : root.containsMouse ? 0.14 : 0.07)
        scale: root.pressed ? 0.95 : 1
        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
        Behavior on scale { NumberAnimation { duration: NihilStyle.durationShort } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.face.dp(6)
        NIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph.length > 0
            text: root.glyph
            size: root.glyphSize
            color: root.ink
        }
        NText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label.length > 0
            text: root.label
            font.pixelSize: root.face.dp(12)
            font.weight: Font.Medium
            color: root.ink
        }
    }
}
