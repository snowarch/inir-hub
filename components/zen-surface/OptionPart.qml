import QtQuick
import qs.modules.common
import qs.modules.common.widgets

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

    spacing: Math.round(8 * FamilyStyle.density)

    Item {
        width: parent.width
        height: Math.max(name.implicitHeight, back.height)
        Words {
            id: name
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - amount.implicitWidth - back.width - Math.round(14 * FamilyStyle.density))
            text: root.label
            font.weight: Font.DemiBold
        }
        ResetButton {
            id: back
            x: name.width + Math.round(6 * FamilyStyle.density)
            anchors.verticalCenter: parent.verticalCenter
            name: root.label
        }
        Words {
            id: amount
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            text: root.value
            color: FamilyStyle.textSecondary
        }
    }
    Words {
        width: parent.width
        visible: root.detail.length > 0
        text: root.detail
        wrapMode: Text.Wrap
        font.pixelSize: FamilyStyle.typeMeta
        color: FamilyStyle.textSecondary
    }
    Item {
        id: holder
        width: parent.width
        height: childrenRect.height
    }
}
