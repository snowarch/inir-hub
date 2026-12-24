pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets

// On or off: the active family's own switch, Material's where it has none.
Item {
    id: root

    property bool on: false
    property string name: ""
    readonly property bool lent: own.url.length > 0
    signal toggled()

    implicitWidth: root.lent ? own.width : plain.width
    implicitHeight: root.lent ? own.height : plain.height

    FamilyPart {
        id: own
        visible: root.lent
        part: "control.switch"
        props: ({ on: root.on, name: root.name })
        Connections {
            target: own.item
            function onToggled(): void { soon.restart() }
        }
    }
    StyledSwitch {
        id: plain
        visible: !root.lent
        checked: root.on
        Accessible.name: root.name
        onClicked: { soon.restart(); plain.checked = Qt.binding(() => root.on) }
    }
    // After the click is over: what it changes may take the switch away.
    Timer { id: soon; interval: 0; onTriggered: root.toggled() }
}
