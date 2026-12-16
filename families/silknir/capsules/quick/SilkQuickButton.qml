pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.silknir.core

// Compact dark-glass action/toggle pill for SiLKNiR Quick Panel sections.
// Zero GPU effects, zero literal colors or pixel sizes.
Rectangle {
    id: root

    property string iconName: ""
    property string label: ""
    property string valueText: ""
    property bool active: false
    property bool danger: false
    property bool interactive: true
    property color activeAccent: SilkStyle.colorAmber

    signal triggered()

    readonly property color effectiveAccent: root.danger ? SilkStyle.colorCrimson : root.activeAccent

    implicitWidth: Math.max(44, contentRow.implicitWidth + 16)
    implicitHeight: 30
    radius: SilkStyle.radiusChip
    clip: true
    opacity: root.interactive ? 1.0 : 0.45

    color: root.active
        ? ColorUtils.applyAlpha(root.effectiveAccent, 0.22)
        : (btnMouse.containsMouse && root.interactive ? SilkStyle.fillHover : SilkStyle.fillQuiet)
    border.width: 1
    border.color: root.active
        ? root.effectiveAccent
        : (btnMouse.containsMouse && root.interactive ? SilkStyle.colorPanelBorder : SilkStyle.colorThread)

    Behavior on color {
        enabled: root.visible && SilkConfig.motionEffective
        ColorAnimation { duration: SilkStyle.feedbackDuration }
    }

    Behavior on border.color {
        enabled: root.visible && SilkConfig.motionEffective
        ColorAnimation { duration: SilkStyle.feedbackDuration }
    }

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 5

        Text {
            visible: root.iconName.length > 0
            text: root.iconName
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeMeta
            color: root.active ? root.effectiveAccent : SilkStyle.colorBone
        }

        Text {
            visible: root.label.length > 0
            Layout.fillWidth: true
            horizontalAlignment: (root.iconName.length === 0 && root.valueText.length === 0)
                ? Text.AlignHCenter
                : Text.AlignLeft
            text: root.label
            elide: Text.ElideRight
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            font.weight: root.active ? Font.DemiBold : Font.Normal
            color: root.active ? SilkStyle.colorSilk : SilkStyle.colorBone
        }

        Text {
            visible: root.valueText.length > 0
            text: root.valueText
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            color: root.active ? root.effectiveAccent : SilkStyle.colorMute
        }
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.triggered()
    }
}
