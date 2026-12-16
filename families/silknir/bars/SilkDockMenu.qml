pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Inline quick context menu for SilkDock items (New window, Pin/Unpin, Close window).
Rectangle {
    id: root

    property var itemData: null

    signal launchRequested(var data)
    signal togglePinRequested(var data)
    signal closeWindowRequested(var data)

    visible: root.itemData !== null
    width: 172
    implicitHeight: ctxCol.implicitHeight + 14
    radius: SilkStyle.radiusCard
    clip: true
    color: SilkStyle.surfaceCardFill(Math.max(86, SilkConfig.panelAlpha))
    border.width: 1
    border.color: SilkStyle.colorAmber

    SilkSurfaceEffect {
        enabled: root.visible
        targetRadius: root.radius
        alphaPercent: Math.max(86, SilkConfig.panelAlpha)
        accentActive: true
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    component MenuRow: Rectangle {
        id: actBtn
        required property string iconName
        required property string label
        property bool danger: false

        signal triggered()

        Layout.fillWidth: true
        implicitHeight: 26
        radius: SilkStyle.radiusChip
        color: actMa.containsMouse
            ? (actBtn.danger ? SilkStyle.tintFillHover(SilkStyle.colorCrimson) : SilkStyle.fillHover)
            : "transparent"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 6

            Text {
                text: actBtn.iconName
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeMeta
                color: actBtn.danger ? SilkStyle.colorCrimson : SilkStyle.colorBone
            }

            Text {
                Layout.fillWidth: true
                text: actBtn.label
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: actBtn.danger ? SilkStyle.colorCrimson : SilkStyle.colorSilk
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: actMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: actBtn.triggered()
        }
    }

    ColumnLayout {
        id: ctxCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 7
        spacing: 4

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            text: String(root.itemData?.name ?? "")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeFootnote
            font.weight: Font.DemiBold
            color: SilkStyle.colorAmber
            elide: Text.ElideRight
        }

        MenuRow {
            iconName: "open_in_new"
            label: Translation.tr("New window")
            onTriggered: root.launchRequested(root.itemData)
        }

        MenuRow {
            iconName: root.itemData?.pinned ? "keep_off" : "keep"
            label: root.itemData?.pinned
                ? Translation.tr("Unpin from dock")
                : Translation.tr("Pin to dock")
            onTriggered: root.togglePinRequested(root.itemData)
        }

        MenuRow {
            visible: Boolean(root.itemData?.running)
            iconName: "close"
            label: Translation.tr("Close window")
            danger: true
            onTriggered: root.closeWindowRequested(root.itemData)
        }
    }
}
