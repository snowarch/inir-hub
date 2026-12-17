pragma ComponentBehavior: Bound

// One option: its name, what it does, and its answers side by side

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Column {
    id: root
    property string label
    property string detail
    property var answers: [] // [{ text, value }]
    property var value
    signal picked(var value)

    spacing: 8 * FamilyStyle.density
    StyledText {
        width: parent.width
        text: root.label
        wrapMode: Text.Wrap
        color: FamilyStyle.text
        font.family: FamilyStyle.fontMain
        font.pixelSize: FamilyStyle.typeLabel
        font.weight: FamilyStyle.weight(Font.DemiBold)
    }
    Flow {
        width: parent.width
        spacing: 6 * FamilyStyle.density
        Repeater {
            model: root.answers
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool on: root.value === chip.modelData.value
                width: name.implicitWidth + 28 * FamilyStyle.density
                height: Math.round(34 * FamilyStyle.density)
                radius: Math.min(height / 2, FamilyStyle.radiusRow)
                color: chip.on ? FamilyStyle.accent : touch.containsMouse ? FamilyStyle.fillHover : FamilyStyle.fillQuiet
                border.width: chip.activeFocus ? 2 : 0
                border.color: FamilyStyle.text
                Behavior on color { ColorAnimation { duration: FamilyStyle.feedbackDuration } }
                activeFocusOnTab: true
                Keys.onSpacePressed: root.picked(chip.modelData.value)
                Keys.onReturnPressed: root.picked(chip.modelData.value)
                Accessible.role: Accessible.RadioButton
                Accessible.name: root.label + ": " + chip.modelData.text
                Accessible.checked: chip.on
                Accessible.onPressAction: root.picked(chip.modelData.value)
                StyledText {
                    id: name
                    anchors.centerIn: parent
                    text: chip.modelData.text
                    color: chip.on ? FamilyStyle.inkOnAccent : FamilyStyle.text
                    font.family: FamilyStyle.fontMain
                    font.pixelSize: FamilyStyle.typeLabel
                }
                MouseArea {
                    id: touch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(chip.modelData.value)
                }
            }
        }
    }
    StyledText {
        width: parent.width
        visible: text.length > 0
        text: root.detail
        wrapMode: Text.Wrap
        color: FamilyStyle.subtext
        font.family: FamilyStyle.fontMain
        font.pixelSize: FamilyStyle.typeMeta
    }
}
