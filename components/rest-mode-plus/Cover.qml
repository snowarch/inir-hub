pragma ComponentBehavior: Bound

// The song's cover with round corners and a soft shadow, or a note in its place

import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property real d: 1
    property real corner: 0
    property real full: root.width // its biggest size

    height: root.width
    RectangularShadow {
        anchors.fill: parent
        radius: root.corner
        blur: 40 * root.d
        offset.y: 10 * root.d
        color: FamilyStyle.inkOnLight
        opacity: 0.6
    }
    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: FamilyStyle.veilStrong
        visible: art.status !== Image.Ready
        MaterialSymbol {
            anchors.centerIn: parent
            text: "music_note"
            iconSize: Math.round(root.width * 0.31)
            color: FamilyStyle.onMediaSecondary
        }
    }
    Image {
        id: art
        anchors.fill: parent
        visible: false
        layer.enabled: true
        source: MediaArtwork.displaySource
        sourceSize: Qt.size(root.full, root.full) // not loaded again as it shrinks
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }
    Rectangle { id: artMask; anchors.fill: parent; radius: root.corner; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent
        visible: art.status === Image.Ready
        source: art
        maskEnabled: true
        maskSource: artMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
