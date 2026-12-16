pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ColumnLayout {
    id: galRoot
    required property var entries
    required property var selected
    required property int selectedIndex
    signal itemSelected(int idx)
    signal itemApplied(var entry)

    spacing: 6

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.crimson
        clip: true

        Image {
            anchors.fill: parent
            source: galRoot.selected?.path ? Wallpapers.stillUrlFor(galRoot.selected.path) : String(galRoot.selected?.sample || galRoot.selected?.preview || "")
            sourceSize.width: 960
            sourceSize.height: 540
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }
    }

    ListView {
        Layout.fillWidth: true
        implicitHeight: 44
        orientation: ListView.Horizontal
        spacing: 5
        clip: true
        cacheBuffer: 240
        model: galRoot.entries
        currentIndex: galRoot.selectedIndex

        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool isSel: index === galRoot.selectedIndex
            width: 74
            height: 40
            color: ArawatoStyle.carbon
            border.width: isSel ? 2 : 1
            border.color: isSel ? ArawatoStyle.crimson : ArawatoStyle.dim
            clip: true

            Image {
                anchors.fill: parent
                source: modelData?.path ? Wallpapers.stillUrlFor(modelData.path) : String(modelData?.sample || modelData?.preview || "")
                sourceSize.width: 220
                sourceSize.height: 130
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: isSel ? galRoot.itemApplied(modelData) : galRoot.itemSelected(index)
            }
        }
    }
}
