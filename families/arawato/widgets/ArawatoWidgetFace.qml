pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.arawato.style

Item {
    id: root

    required property var widget
    property string headerTitle: ""
    property string headerTrailing: ""
    default property alias content: body.data

    readonly property string sizeClass: String(root.widget?.sizeClass ?? "medium")
    readonly property bool small: sizeClass === "small"
    readonly property bool large: sizeClass === "large"
    readonly property bool showPlate: root.widget?.showBackground !== false

    Rectangle {
        visible: root.showPlate
        anchors.fill: parent
        radius: ArawatoStyle.effectiveCorners
        color: ArawatoStyle.panelSurface
        border.width: ArawatoStyle.borderWidth
        border.color: (root.widget?.editSelected || root.widget?.isDragging) ? ArawatoStyle.crimson : ArawatoStyle.dim

        Rectangle {
            visible: ArawatoStyle.doubleBorder
            anchors.fill: parent
            anchors.margins: 3
            radius: Math.max(0, ArawatoStyle.effectiveCorners - 2)
            color: "transparent"
            border.width: 1
            border.color: ArawatoStyle.dim
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.small ? 8 : 11
        spacing: root.small ? 4 : 6

        RowLayout {
            visible: root.headerTitle.length > 0
            Layout.fillWidth: true
            spacing: 4
            Text {
                Layout.fillWidth: true
                text: "┤ " + root.headerTitle.toUpperCase() + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                visible: root.headerTrailing.length > 0 && !root.small
                text: root.headerTrailing
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
            }
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.small ? 3 : 5
        }
    }
}
