pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core

// Virtualized result list for SilkDrawer with keyboard selection synchronization and empty state.
Item {
    id: root
    clip: true

    required property var items
    required property int selectedIndex
    property string emptyMessage: Translation.tr("No matching applications")

    signal itemActivated(var item)
    signal itemHovered(int index)

    function ensureSelectedVisible(): void {
        const count = listView.count
        if (count <= 0) return
        if (root.selectedIndex <= 0) {
            listView.positionViewAtBeginning()
            return
        }
        const idx = Math.max(0, Math.min(root.selectedIndex, count - 1))
        listView.positionViewAtIndex(idx, ListView.Contain)
    }

    onSelectedIndexChanged: root.ensureSelectedVisible()
    onItemsChanged: root.ensureSelectedVisible()

    ListView {
        id: listView
        anchors.fill: parent
        clip: true
        model: root.items
        currentIndex: root.selectedIndex
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        highlightMoveDuration: 0
        cacheBuffer: 100
        spacing: 2

        delegate: SilkDrawerRow {
            id: rowDelegate
            required property var modelData
            required property int index

            width: listView.width
            itemData: rowDelegate.modelData
            selected: rowDelegate.index === root.selectedIndex
            onHovered: root.itemHovered(rowDelegate.index)
            onActivated: root.itemActivated(rowDelegate.modelData)
        }
    }

    // Empty state
    Column {
        anchors.centerIn: parent
        visible: listView.count === 0
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "search_off"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeHero
            color: SilkStyle.colorMute
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.emptyMessage
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorMute
        }
    }
}
