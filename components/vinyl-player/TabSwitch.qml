pragma ComponentBehavior: Bound

// Two segments, Equalizer and Lyrics, on one quiet plate; an accent block slides under the one that is picked.

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Rectangle {
    id: root

    property string current: "lyrics"
    signal picked(string name)

    readonly property var tabs: [
        { id: "equalizer", label: Translation.tr("Equalizer") },
        { id: "lyrics", label: Translation.tr("Lyrics") }
    ]
    readonly property int pad: 3 // literal: the gap between the plate and the sliding block
    readonly property int currentIndex: Math.max(0, root.tabs.findIndex(t => t.id === root.current))
    readonly property real segmentWidth: (root.width - root.pad * 2) / root.tabs.length

    implicitWidth: 92 * root.tabs.length + root.pad * 2 // literal: room for the longer label in each segment
    implicitHeight: 30
    radius: Skin.radiusSmall
    color: Skin.plate
    border.width: 1
    border.color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.08) // a hairline, so the plate reads on glass too

    Rectangle {
        x: root.pad + root.currentIndex * root.segmentWidth
        y: root.pad
        width: root.segmentWidth
        height: root.height - root.pad * 2
        radius: Math.max(0, root.radius - root.pad / 2)
        color: Skin.accent
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors { fill: parent; margins: root.pad }
        spacing: 0

        Repeater {
            model: root.tabs
            MouseArea {
                id: segment
                required property var modelData
                required property int index
                readonly property bool selected: root.currentIndex === segment.index
                Layout.fillWidth: true
                Layout.fillHeight: true
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(segment.modelData.id)

                StyledText {
                    anchors.centerIn: parent
                    text: Skin.ansi ? `[ ${Skin.say(segment.modelData.label)} ]` : Skin.say(segment.modelData.label)
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: segment.selected ? Font.DemiBold : Font.Normal
                    color: segment.selected ? Skin.accentInk
                        : segment.containsMouse ? Skin.text : Skin.subtext
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }
    }
}
