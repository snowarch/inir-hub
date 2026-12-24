pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// A level: the active family's own slider, Material's where it has none. A family's runs from 0 to 1.
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property string name: ""
    readonly property real span: Math.max(0.0001, root.to - root.from)
    readonly property bool lent: own.url.length > 0
    signal moved(real value)

    function told(value: real): void {
        const next = root.from + Math.round((value - root.from) / root.stepSize) * root.stepSize
        root.moved(Math.max(root.from, Math.min(root.to, Number(next.toFixed(4)))))
    }

    implicitHeight: Math.max(Math.round(20 * FamilyStyle.density), root.lent ? own.implicitHeight : plain.implicitHeight)

    FamilyPart {
        id: own
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.lent
        part: "control.scrubber"
        // iRiS calls the name `voice`; each takes what it knows. The wheel is the page's.
        props: ({ knob: true, wheelEnabled: false, fillColor: FamilyStyle.accent, name: root.name, voice: root.name,
            stepSize: root.stepSize / root.span, value: (root.value - root.from) / root.span })
        Connections {
            target: own.item
            function onMoved(value: real): void { root.told(root.from + value * root.span) }
            function onSeekRequested(value: real): void { root.told(root.from + value * root.span) }
        }
    }
    StyledSlider {
        id: plain
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.lent
        enableSettingsSearch: false
        scrollable: false
        configuration: StyledSlider.Configuration.XS
        stopIndicatorValues: []
        from: root.from
        to: root.to
        stepSize: root.stepSize
        value: root.value
        Accessible.name: root.name
        onMoved: root.told(plain.value)
        onPressedChanged: if (!plain.pressed) plain.value = Qt.binding(() => root.value)
    }
}
