pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// One of a few, side by side: the active family's own control, buttons where it has none. `options`: [{ value, label }].
Item {
    id: root

    property var options: []
    property var current
    property string accessibleName: ""
    readonly property bool lent: own.url.length > 0
    signal picked(var value)

    implicitHeight: root.lent ? own.implicitHeight : plain.implicitHeight

    FamilyPart {
        id: own
        anchors.left: parent.left
        anchors.right: parent.right
        visible: root.lent
        part: "control.segmented"
        props: ({ options: root.options, current: root.current, accessibleName: root.accessibleName })
        Connections {
            target: own.item
            function onPicked(value: var): void { root.picked(value) }
        }
    }
    Flow {
        id: plain
        width: parent.width
        visible: !root.lent
        spacing: Math.round(8 * FamilyStyle.density)
        Repeater {
            model: root.lent ? [] : root.options
            Press {
                required property var modelData
                label: modelData.label
                highlighted: root.current === modelData.value
                Accessible.role: Accessible.RadioButton
                Accessible.name: root.accessibleName + ": " + modelData.label
                Accessible.checked: highlighted
                onClicked: root.picked(modelData.value)
            }
        }
    }
}
