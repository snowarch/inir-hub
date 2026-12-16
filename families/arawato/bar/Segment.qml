pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.arawato.style
import qs.modules.arawato.shapes

Item {
    id: root

    property string segmentId: ""
    property string tier: "utility" // "anchor" | "core" | "telemetry" | "utility"
    property string label: ""
    property string glyph: ""
    readonly property string labelsMode: ArawatoStyle.labelsMode
    property string pointSide: "left" // "left" | "right"
    property bool flatStart: false
    property bool flatEnd: false
    property bool collapsible: true
    property bool collapsed: false
    property bool active: false
    property string alertBadge: ""
    default property alias bodyContent: bodySlot.data

    signal labelClicked()
    signal collapseToggled()

    readonly property bool isAnchor: tier === "anchor"
    readonly property bool isUtility: tier === "utility"
    readonly property bool isLeft: pointSide === "left"
    readonly property int notchPad: (ArawatoStyle.shapeMode === "chevron" || ArawatoStyle.shapeMode === "round" || ArawatoStyle.shapeMode === "puzzle" || ArawatoStyle.shapeMode === "step") ? ArawatoStyle.notch : 8
    readonly property int leftInset: flatStart ? 8 : notchPad + 2
    readonly property int rightInset: flatEnd ? 8 : notchPad + 2
    readonly property bool hovered: bodyMouse.containsMouse || arrowMouse.containsMouse || arrowMouseRight.containsMouse

    // Altura uniforme en toda la cadena para que los chevrones solapados encajen sin escalones
    implicitHeight: ArawatoStyle.barHeight
    implicitWidth: Math.max(38, layoutRow.implicitWidth + leftInset + rightInset)

    Behavior on implicitWidth {
        enabled: ArawatoStyle.animationsEnabled
        NumberAnimation {
            duration: ArawatoStyle.expandDuration
            easing.type: Easing.OutCubic
        }
    }

    ChevronShape {
        anchors.fill: parent
        pointSide: root.pointSide
        flatStart: root.flatStart
        flatEnd: root.flatEnd
        active: root.active
        hovered: root.hovered
    }

    MouseArea {
        id: bodyMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.labelClicked()
    }

    RowLayout {
        id: layoutRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.leftInset
        anchors.rightMargin: root.rightInset
        spacing: 6

        Item {
            visible: root.collapsible && root.isLeft
            implicitWidth: 14
            implicitHeight: root.height - 6

            Text {
                anchors.centerIn: parent
                text: root.collapsed ? "◀" : "▶"
                color: arrowMouse.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            MouseArea {
                id: arrowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true
                    root.collapseToggled()
                }
            }
        }

        Text {
            visible: text.length > 0
            text: root.labelsMode === "text" ? root.label : (root.labelsMode === "glyph" ? root.glyph : "")
            color: (root.active || root.isAnchor) ? ArawatoStyle.crimson : (root.isUtility ? ArawatoStyle.mute : ArawatoStyle.bone)
            font.family: ArawatoStyle.fontUi
            font.pixelSize: root.isUtility ? ArawatoStyle.textSmall : ArawatoStyle.textUi
            font.bold: root.active || root.isAnchor
        }

        Text {
            visible: root.collapsed && root.alertBadge.length > 0
            text: root.alertBadge
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        RowLayout {
            id: bodySlot
            visible: !root.collapsed
            spacing: 6
        }

        Item {
            visible: root.collapsible && !root.isLeft
            implicitWidth: 14
            implicitHeight: root.height - 6

            Text {
                anchors.centerIn: parent
                text: root.collapsed ? "▶" : "◀"
                color: arrowMouseRight.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            MouseArea {
                id: arrowMouseRight
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true
                    root.collapseToggled()
                }
            }
        }
    }
}
