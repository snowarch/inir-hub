import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// A button in the active family's fills and corners: a sign, a word or both. `bare` has no fill until it is pointed at.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool highlighted: false
    property bool bare: false
    property real iconSize: Math.round(18 * FamilyStyle.density)
    property color ink: root.highlighted ? FamilyStyle.inkOnAccent : FamilyStyle.text
    signal clicked()

    implicitHeight: Math.round(34 * FamilyStyle.density)
    implicitWidth: root.label.length === 0 ? implicitHeight : face.implicitWidth + Math.round(28 * FamilyStyle.density)
    radius: Math.min(height / 2, FamilyStyle.radiusRow)
    color: root.highlighted ? FamilyStyle.accent : touch.pressed ? FamilyStyle.fillActive : touch.containsMouse ? FamilyStyle.fillHover
        : root.bare ? "transparent" : FamilyStyle.fill
    // Some families' fill is all but their page's colour in a light scheme.
    border.width: root.activeFocus ? 2 : root.bare || root.highlighted ? 0 : 1
    border.color: !root.activeFocus ? FamilyStyle.border : root.highlighted ? FamilyStyle.text : FamilyStyle.accent
    Behavior on color { ColorAnimation { duration: FamilyStyle.feedbackDuration } }

    activeFocusOnTab: true
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.clicked()

    Row {
        id: face
        anchors.centerIn: parent
        spacing: Math.round(7 * FamilyStyle.density)
        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon.length > 0
            text: root.icon
            iconSize: root.iconSize
            color: root.ink
        }
        Words {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label.length > 0
            text: root.label
            color: root.ink
        }
    }
    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
