pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.services.deferred
import qs.modules.arawato.style

Item {
    id: root

    property string filter: "all"
    readonly property var shownItems: Shelf.itemsFor(root.filter)

    implicitWidth: 340
    implicitHeight: Math.min(410, col.implicitHeight + 4)

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[ALL]"); active: root.filter === "all"; onClicked: root.filter = "all" }
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[PIN]"); active: root.filter === "pinned"; onClicked: root.filter = "pinned" }
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[IMG]"); active: root.filter === "images"; onClicked: root.filter = "images" }
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[TXT]"); active: root.filter === "text"; onClicked: root.filter = "text" }
            MainMenuBtn { visible: (Shelf.items?.length ?? 0) > 0; label: "[CLR]"; onClicked: Shelf.clear() }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 36
            color: dropArea.containsDrag ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon
            border.width: 1
            border.color: dropArea.containsDrag ? ArawatoStyle.crimson : ArawatoStyle.crimsonDim

            Text {
                anchors.centerIn: parent
                text: dropArea.containsDrag
                    ? Translation.tr("▸ RELEASE TO PIN ON SHELF ◂")
                    : Translation.tr("DROP FILES / TEXT HERE TO HOLD")
                color: dropArea.containsDrag ? ArawatoStyle.crimson : ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: dropArea.containsDrag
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

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 240
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.dim

            Text {
                visible: root.shownItems.length === 0
                anchors.centerIn: parent
                text: Translation.tr("  [SHELF EMPTY]")
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            ListView {
                id: shelfList
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: root.shownItems

                delegate: Rectangle {
                    id: sRow
                    required property var modelData
                    readonly property string label: String(modelData?.label || modelData?.name || modelData?.text || modelData?.path || "Item").replace(/\s+/g, " ").trim()
                    readonly property bool pinned: Boolean(modelData?.pinned)

                    width: shelfList.width
                    height: 28
                    color: ArawatoStyle.graphite
                    border.width: 1
                    border.color: pinned ? ArawatoStyle.crimson : ArawatoStyle.dim

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 4; spacing: 5
                        Text {
                            Layout.fillWidth: true
                            text: (sRow.pinned ? "★ " : "▸ ") + sRow.label
                            color: ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                            elide: Text.ElideRight
                        }
                        MainMenuBtn { label: "[CPY]"; onClicked: Shelf.copy(sRow.modelData) }
                        MainMenuBtn { label: sRow.pinned ? "★" : "☆"; active: sRow.pinned; onClicked: Shelf.togglePin(sRow.modelData) }
                        MainMenuBtn { label: "×"; onClicked: Shelf.remove(sRow.modelData) }
                    }
                }
            }
        }
    }
}
