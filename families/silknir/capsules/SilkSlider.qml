pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.silknir.core

// Lightweight dark-glass slider row (zero Behaviors on drag, wheel & pointer scrub).
RowLayout {
    id: root

    required property string label
    required property real value
    property real minValue: 0.0
    property real maxValue: 1.0
    property real stepSize: 0.05
    property bool interactive: true
    property string valueText: Math.round(root.value * 100) + "%"
    property color fillColor: SilkStyle.colorAmber

    signal moved(real nextValue)

    spacing: 8
    opacity: root.interactive ? 1.0 : 0.45

    readonly property real fraction: {
        const span = root.maxValue - root.minValue
        if (span <= 0) return 0
        return Math.max(0, Math.min(1, (root.value - root.minValue) / span))
    }

    function _emitFromX(posX: real): void {
        if (!root.interactive || track.width <= 0) return
        const ratio = Math.max(0, Math.min(1, posX / track.width))
        root.moved(root.minValue + ratio * (root.maxValue - root.minValue))
    }

    Text {
        Layout.preferredWidth: 66
        text: root.label
        font.family: SilkStyle.fontBody
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorBone
        elide: Text.ElideRight
    }

    Item {
        id: track
        Layout.fillWidth: true
        implicitHeight: 20

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: 4
            radius: 2
            color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.18)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(0, Math.min(parent.width, parent.width * root.fraction))
                radius: 2
                color: root.fillColor
            }
        }

        Rectangle {
            width: 13
            height: 13
            radius: 7
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(track.width - width, track.width * root.fraction - width / 2))
            color: SilkStyle.colorSilk
            border.width: 2
            border.color: SilkStyle.colorCrimson
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
            preventStealing: true

            onPressed: mouse => root._emitFromX(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) root._emitFromX(mouse.x)
            }
            onWheel: wheel => {
                if (!root.interactive) return
                const delta = wheel.angleDelta.y > 0 ? root.stepSize : -root.stepSize
                const next = Math.max(root.minValue, Math.min(root.maxValue, root.value + delta))
                root.moved(next)
            }
        }
    }

    Text {
        Layout.preferredWidth: 40
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeFootnote
        color: SilkStyle.colorBone
    }
}
