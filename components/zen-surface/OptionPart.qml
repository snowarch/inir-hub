import QtQuick
import qs.modules.nihil.style

// One option: its name with what it is set to, a line on what it does, and its control.
Column {
    id: root

    property string label: ""
    property string detail: ""
    property string value: ""
    // What it sets: the way back shows beside the name once one of `keys` is not at its default.
    property alias holder: back.holder
    property alias base: back.base
    property alias keys: back.keys
    default property alias control: holder.data

    spacing: NihilStyle.s(8)

    Item {
        width: parent.width
        height: Math.max(name.implicitHeight, back.height)
        NText {
            id: name
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - amount.implicitWidth - back.width - NihilStyle.s(14))
            text: root.label
            font.weight: Font.DemiBold
        }
        ResetButton {
            id: back
            x: name.width + NihilStyle.s(6)
            anchors.verticalCenter: parent.verticalCenter
            name: root.label
        }
        NText {
            id: amount
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            text: root.value
            figures: true
            color: NihilStyle.textSecondary
        }
    }
    NText {
        width: parent.width
        visible: root.detail.length > 0
        text: root.detail
        wrapMode: Text.Wrap
        font.pixelSize: NihilStyle.textSmall
        color: NihilStyle.textSecondary
    }
    Item {
        id: holder
        width: parent.width
        height: childrenRect.height
    }
}
