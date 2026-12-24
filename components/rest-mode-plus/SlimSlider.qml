pragma ComponentBehavior: Bound

// A slim slider with a small glyph at each end, as on a phone's music screen: it thickens under the pointer. Click,
// drag or scroll. Scrolling may go past its end, up to `most`; the glyph on the right then turns into the percentage.

import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property real d: 1
    property string label
    property string less        // the glyphs
    property string more
    property real value: 0     // 0 to 1, as the system has it
    property real most: 1
    property bool usable: true
    property bool quiet: false // muted: greyed out
    property bool lessActs: false
    readonly property bool pressed: slide.pressed
    signal moved(real value)
    signal lessPressed()

    // While dragging, and until the system catches up, show what was asked for
    property real wanted: -1
    readonly property real current: root.wanted >= 0 ? root.wanted : root.value
    function ask(v: real, top: real): void {
        if (!root.usable) return
        root.wanted = Math.round(Math.max(0, Math.min(top, v)) * 100) / 100
        root.moved(root.wanted)
        settle.restart()
    }
    Timer { id: settle; interval: 1500; onTriggered: if (slide.pressed) settle.restart(); else root.wanted = -1 }

    height: Math.round(34 * root.d)
    opacity: root.usable ? 1 : 0.35
    Accessible.role: Accessible.Slider
    Accessible.name: root.label

    component Glyph: MaterialSymbol {
        anchors.verticalCenter: parent.verticalCenter
        fill: 1
        iconSize: Math.round(24 * root.d)
        color: FamilyStyle.onMediaSecondary
    }
    MouseArea {
        id: slide
        anchors.fill: parent
        enabled: root.usable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(x: real): real { return (x - track.x) / track.width }
        onPressed: mouse => root.ask(slide.at(mouse.x), 1)
        onPositionChanged: mouse => { if (slide.pressed) root.ask(slide.at(mouse.x), 1) }
        onWheel: wheel => { if (wheel.angleDelta.y !== 0) root.ask(root.current + (wheel.angleDelta.y > 0 ? 0.05 : -0.05), root.most) }
    }
    Glyph {
        text: root.less
        color: lessTouch.containsMouse ? FamilyStyle.onMedia : FamilyStyle.onMediaSecondary
        MouseArea {
            id: lessTouch
            anchors.fill: parent
            anchors.margins: -Math.round(5 * root.d)
            enabled: root.lessActs && root.usable
            hoverEnabled: enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: root.lessPressed()
        }
    }
    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(40 * root.d)
        width: root.width - 2 * x
        height: Math.round((slide.containsMouse || slide.pressed ? 14 : 8) * root.d)
        Behavior on height { NumberAnimation { duration: FamilyStyle.feedbackDuration; easing.type: FamilyStyle.feedbackEasing } }
        radius: height / 2
        color: FamilyStyle.onMediaFill
        Rectangle {
            readonly property real past: Math.max(0, width - (track.width - track.radius)) // into the round end
            height: parent.height
            width: parent.width * Math.max(0, Math.min(1, root.current))
            color: root.quiet ? FamilyStyle.onMediaSecondary : FamilyStyle.onMedia
            topLeftRadius: track.radius
            bottomLeftRadius: track.radius
            topRightRadius: past
            bottomRightRadius: past
        }
    }
    Glyph {
        x: root.width - width
        visible: !(root.current > 1.005) // also when there is no value to read
        text: root.more
    }
    Text {
        x: root.width - Math.round(30 * root.d)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.current > 1.005
        text: Math.round(root.current * 100) + "%"
        color: FamilyStyle.onMedia
        font.family: FamilyStyle.fontMain
        font.pixelSize: Math.round(17 * root.d)
        font.weight: FamilyStyle.weight(Font.DemiBold)
        font.features: ({ "tnum": 1 })
    }
}
