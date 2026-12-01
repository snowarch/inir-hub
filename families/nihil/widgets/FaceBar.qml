import QtQuick
import qs.modules.nihil.style

// How full something is: a rounded track, filled with the accent's light up to the level.
Item {
    id: root

    property real level: 0
    property color tint: NihilStyle.accent
    property color foreground: NihilStyle.text
    readonly property bool lightFill: Qt.colorEqual(root.tint, NihilStyle.accent)
    readonly property real shown: Number.isFinite(root.level) ? NihilStyle.clamp(root.level, 0, 1) : 0

    implicitHeight: NihilStyle.s(6)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.height
        radius: height / 2
        color: Qt.alpha(root.foreground, 0.14)
    }
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(root.width, Math.max(0, Math.round(root.width * root.shown)))
        height: track.height
        clip: true
        Behavior on width { NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic } }

        Rectangle {
            width: root.width
            height: parent.height
            radius: Math.min(width, height) / 2
            color: root.tint
            gradient: root.lightFill ? fill : null
        }
        Gradient {
            id: fill
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: NihilStyle.highlight }
            GradientStop { position: 1; color: NihilStyle.highlightTint }
        }
    }
}
