import QtQuick
import qs.services
import qs.modules.common

// A line to type in. `value` is what is kept: `edited` follows each key, `committed` is Enter or leaving the field. Escape
// puts the kept value back, and so does a line `accepts` turns down.
Rectangle {
    id: root

    property string value: ""
    property string placeholder: ""
    property var accepts: null
    signal edited(string text)
    signal committed(string text)

    onValueChanged: if (!input.activeFocus) input.text = root.value
    Component.onCompleted: input.text = root.value

    implicitHeight: Math.round(38 * FamilyStyle.density)
    radius: Math.min(height / 2, FamilyStyle.radiusRow)
    color: FamilyStyle.fill
    border.width: input.activeFocus ? 2 : 0
    border.color: FamilyStyle.accent

    TextInput {
        id: input
        anchors.left: parent.left
        anchors.right: wipe.visible ? wipe.left : parent.right
        anchors.margins: Math.round(14 * FamilyStyle.density)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        selectByMouse: true
        activeFocusOnTab: true
        color: FamilyStyle.text
        selectionColor: FamilyStyle.accent
        selectedTextColor: FamilyStyle.inkOnAccent
        font.family: FamilyStyle.fontMain
        font.pixelSize: FamilyStyle.typeLabel
        Accessible.role: Accessible.EditableText
        Accessible.name: root.placeholder
        onTextEdited: root.edited(input.text)
        onEditingFinished: {
            if (input.text === root.value) return
            if (root.accepts && !root.accepts(input.text)) { input.text = root.value; return }
            root.committed(input.text)
        }
        Keys.onEscapePressed: event => { event.accepted = input.text !== root.value; input.text = root.value }
    }
    Words { anchors.fill: input; visible: input.text.length === 0; text: root.placeholder; color: FamilyStyle.textSecondary; elide: Text.ElideRight }
    Press {
        id: wipe
        visible: input.text.length > 0
        anchors.right: parent.right
        anchors.rightMargin: Math.round((root.height - height) / 2)
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(28 * FamilyStyle.density)
        width: height
        bare: true
        icon: "close"
        iconSize: Math.round(16 * FamilyStyle.density)
        Accessible.name: Translation.tr("Clear")
        onClicked: { input.text = ""; root.edited(""); input.forceActiveFocus() }
    }
}
