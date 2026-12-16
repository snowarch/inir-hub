pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.arawato.style

GridView {
    id: gridView
    required property var entries
    required property int selectedIndex
    signal itemSelected(int idx)
    signal itemApplied(var entry)

    clip: true
    cacheBuffer: 160
    cellWidth: Math.floor(width / 4)
    cellHeight: 88
    model: gridView.entries
    currentIndex: gridView.selectedIndex

    delegate: Item {
        required property var modelData
        required property int index
        readonly property bool isSel: index === gridView.selectedIndex
        width: gridView.cellWidth
        height: gridView.cellHeight

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            color: ArawatoStyle.carbon
            border.width: isSel ? 2 : 1
            border.color: isSel ? ArawatoStyle.crimson : ArawatoStyle.dim
            clip: true

            Image {
                anchors.fill: parent
                source: modelData?.path ? Wallpapers.stillUrlFor(modelData.path) : String(modelData?.sample || modelData?.preview || "")
                sourceSize.width: 300
                sourceSize.height: 180
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                height: 18; color: Qt.rgba(0.04, 0.04, 0.04, 0.82) // literal: dark caption scrim over thumbnail
                Text {
                    anchors.fill: parent; anchors.leftMargin: 5; anchors.rightMargin: 5
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.title
                    color: isSel ? ArawatoStyle.crimson : ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: isSel ? gridView.itemApplied(modelData) : gridView.itemSelected(index)
            }
        }
    }
}
