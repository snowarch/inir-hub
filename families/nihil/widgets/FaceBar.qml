import QtQuick
import qs.modules.nihil.style

Item {
    id: root

    property real level: 0
    property real start: 0
    property color tint: NihilStyle.accent
    property color foreground: NihilStyle.text
    property bool animated: true
    readonly property real shown: Number.isFinite(root.level) ? NihilStyle.clamp(root.level, 0, 1) : 0
    readonly property real origin: Number.isFinite(root.start) ? Math.min(root.shown, NihilStyle.clamp(root.start, 0, 1)) : 0
    readonly property real radius: Math.max(0, Math.min(width, height) / 2)
    readonly property real leading: Math.round(width * origin)
    property real painted: shown
    readonly property real trailing: Math.round(width * Math.max(origin, Math.min(1, painted)))
    Behavior on painted {
        enabled: root.animated && root.visible
        NumberAnimation { duration: NihilStyle.durationMedium; easing.type: Easing.OutCubic }
    }

    implicitHeight: NihilStyle.s(6)

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Qt.alpha(root.foreground, 0.14)
    }

    Rectangle {
        x: root.leading
        width: Math.max(0, Math.min(root.width - x, root.trailing - x))
        height: root.height
        radius: Math.min(width, height) / 2
        visible: width > 0 && height > 0
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(root.tint, root.tint.a * 0.65) }
            GradientStop { position: 1; color: root.tint }
        }
    }
}
