pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.services.deferred
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded Shelf capsule body: drag-and-drop file/text holder backed by deferred Shelf service.
Item {
    id: root
    property var targetScreen: null

    property string filter: "all"
    readonly property var shownItems: Shelf.itemsFor(root.filter)

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: [
                    { id: "all", label: Translation.tr("All") },
                    { id: "pinned", label: Translation.tr("Pinned") },
                    { id: "images", label: Translation.tr("Images") },
                    { id: "text", label: Translation.tr("Text") }
                ]
                delegate: Rectangle {
                    id: fChip
                    required property var modelData
                    readonly property bool active: root.filter === fChip.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 24
                    radius: SilkStyle.radiusChip
                    color: fChip.active ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: fChip.active ? SilkStyle.colorAmber : SilkStyle.colorThread
                    Text {
                        anchors.centerIn: parent
                        text: fChip.modelData.label
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: fChip.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.filter = fChip.modelData.id }
                }
            }

            Rectangle {
                visible: (Shelf.items?.length ?? 0) > 0
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: clrMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "delete_sweep"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorMute }
                MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.clear() }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: SilkStyle.radiusRow
            color: dropArea.containsDrag ? SilkStyle.fillActive : SilkStyle.fillQuiet
            border.width: 1
            border.color: dropArea.containsDrag ? SilkStyle.colorAmber : SilkStyle.colorThread

            Text {
                anchors.centerIn: parent
                text: dropArea.containsDrag
                    ? Translation.tr("Release to pin on Shelf")
                    : Translation.tr("Drop files or text here to hold")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: dropArea.containsDrag ? SilkStyle.colorSilk : SilkStyle.colorMute
            }

            DropArea {
                id: dropArea
                anchors.fill: parent
                onDropped: drop => {
                    if (drop.hasUrls && drop.urls.length > 0) Shelf.keepUrls(drop.urls)
                    else if (drop.hasText && drop.text.length > 0) Shelf.keepText(drop.text)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            Text {
                visible: root.shownItems.length === 0
                anchors.centerIn: parent
                text: Translation.tr("Shelf is empty")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            ListView {
                id: shelfList
                anchors.fill: parent
                clip: true
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds
                model: root.shownItems

                delegate: Rectangle {
                    id: sRow
                    required property var modelData
                    readonly property string label: String(sRow.modelData?.label || sRow.modelData?.name || sRow.modelData?.text || sRow.modelData?.path || "Item").replace(/\s+/g, " ").trim()
                    readonly property bool pinned: Boolean(sRow.modelData?.pinned)

                    width: shelfList.width
                    height: 32
                    radius: SilkStyle.radiusChip
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: sRow.pinned ? SilkStyle.colorAmber : SilkStyle.colorThread

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: sRow.label
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorSilk
                        }

                        Text {
                            text: "content_copy"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: cpMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorMute
                            MouseArea { id: cpMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.copy(sRow.modelData) }
                        }

                        Text {
                            text: sRow.pinned ? "push_pin" : "keep"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: sRow.pinned ? SilkStyle.colorAmber : SilkStyle.colorMute
                            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.togglePin(sRow.modelData) }
                        }

                        Text {
                            text: "close"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: rmMa.containsMouse ? SilkStyle.colorCrimson : SilkStyle.colorMute
                            MouseArea { id: rmMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shelf.remove(sRow.modelData) }
                        }
                    }
                }
            }
        }
    }
}
