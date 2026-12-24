import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// One option: its name and a line on what it does, a switch or what it is set to across from them, and under them a
// control that needs the width.
Column {
    id: root

    property string label: ""
    property string detail: ""
    property string value: ""
    // What it sets: the way back shows beside the name once one of `keys` is not at its default.
    property alias holder: back.holder
    property alias base: back.base
    property alias keys: back.keys
    property alias aside: side.data
    default property alias control: holder.data

    width: parent?.width ?? 0
    spacing: Math.round(8 * FamilyStyle.density)

    Item {
        width: parent.width
        height: Math.max(told.height, side.height)
        Column {
            id: told
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - side.width - Math.round(16 * FamilyStyle.density)
            spacing: Math.round(3 * FamilyStyle.density)
            Item {
                width: parent.width
                height: Math.max(name.implicitHeight, back.height)
                Words {
                    id: name
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - back.width - Math.round(6 * FamilyStyle.density))
                    text: root.label
                    elide: Text.ElideRight
                }
                ResetButton {
                    id: back
                    x: name.width + Math.round(6 * FamilyStyle.density)
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.label
                }
            }
            Words {
                width: parent.width
                visible: root.detail.length > 0
                text: root.detail
                quiet: true
                wrapMode: Text.Wrap
            }
        }
        Row {
            id: side
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Words { visible: root.value.length > 0; text: root.value; color: FamilyStyle.textSecondary }
        }
    }
    Item {
        id: holder
        width: parent.width
        height: childrenRect.height
        visible: children.length > 0
    }
}
