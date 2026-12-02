import QtQuick
import qs.modules.nihil.style

// One row of a list: its glyph, its name and, at the end, how it stands. Solid in the light while in use.
Item {
    id: root

    property string glyph: ""
    property string name: ""
    property string note: ""
    property bool current: false
    readonly property alias hovered: press.containsMouse

    signal tapped()
    // Up or Down by one, or nought when the row takes the keys and the list should bring it into sight.
    signal walked(int by)

    implicitHeight: NihilStyle.s(42)
    activeFocusOnTab: true
    Keys.onSpacePressed: root.tapped()
    Keys.onReturnPressed: root.tapped()
    Keys.onUpPressed: root.walked(-1)
    Keys.onDownPressed: root.walked(1)
    onActiveFocusChanged: if (root.activeFocus) root.walked(0)
    Accessible.role: Accessible.Button
    Accessible.name: root.name
    Accessible.description: root.note
    Accessible.checkable: true
    Accessible.checked: root.current

    readonly property color foreground: root.current ? NihilStyle.accentText : NihilStyle.text

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.current ? NihilStyle.accent : press.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
    }
    MouseArea {
        id: press
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tapped()
    }
    NIcon {
        id: mark
        x: NihilStyle.s(15)
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        size: NihilStyle.s(18)
        color: root.foreground
    }
    NText {
        anchors.left: mark.right
        anchors.leftMargin: NihilStyle.s(11)
        anchors.right: note.left
        anchors.rightMargin: note.visible ? NihilStyle.s(10) : 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.name
        font.weight: root.current ? Font.DemiBold : Font.Medium
        color: root.foreground
    }
    NText {
        id: note
        anchors.right: parent.right
        anchors.rightMargin: NihilStyle.s(16)
        anchors.verticalCenter: parent.verticalCenter
        visible: text.length > 0
        width: visible ? Math.min(implicitWidth, root.width * 0.45) : 0
        text: root.note
        font.pixelSize: NihilStyle.textCaption
        color: Qt.alpha(root.foreground, root.current ? 0.74 : 0.6)
    }
    NFocusRing { round: height / 2 }
}
