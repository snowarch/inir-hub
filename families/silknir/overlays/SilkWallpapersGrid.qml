pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Virtualized thumbnail grid for SilkWallpapers (local & online entries, favorite star badge, video badge, 320 px bounded decode).
Item {
    id: root
    clip: true

    required property var entries
    required property int selectedIndex
    property bool searching: false

    signal itemSelected(int index)
    signal itemApplied(int index)
    signal favoriteToggled(var entry)

    readonly property int columns: wallGrid.columns

    function ensureVisible(index: int): void {
        if (wallGrid.count <= 0) return
        const safe = Math.max(0, Math.min(index, wallGrid.count - 1))
        wallGrid.positionViewAtIndex(safe, GridView.Contain)
    }

    onSelectedIndexChanged: root.ensureVisible(root.selectedIndex)
    Component.onCompleted: Qt.callLater(() => root.ensureVisible(root.selectedIndex))

    GridView {
        id: wallGrid
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 240
        readonly property int columns: Math.max(2, Math.floor(wallGrid.width / 184))
        cellWidth: Math.floor(wallGrid.width / wallGrid.columns)
        cellHeight: 126
        model: root.entries
        currentIndex: root.selectedIndex

        delegate: Item {
            id: thumbCell
            required property var modelData
            required property int index
            readonly property bool isSel: thumbCell.index === root.selectedIndex
            readonly property bool fav: Wallpapers.isFavorite(String(thumbCell.modelData?.key ?? ""))
            readonly property string imgSource: {
                const p = String(thumbCell.modelData?.path ?? "")
                if (p.length > 0) return Wallpapers.stillUrlFor(p)
                return String(thumbCell.modelData?.sample || thumbCell.modelData?.preview || "")
            }

            width: wallGrid.cellWidth
            height: wallGrid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: SilkStyle.radiusTile
                clip: true
                color: SilkStyle.colorVoid
                border.width: thumbCell.isSel ? 2 : 1
                border.color: thumbCell.isSel
                    ? SilkStyle.colorAmber
                    : (cellMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorThread)

                Image {
                    anchors.fill: parent
                    anchors.margins: 1
                    source: thumbCell.imgSource
                    sourceSize.width: 320
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                }

                // Video / GIF badge
                Rectangle {
                    visible: Boolean(thumbCell.modelData?.video || thumbCell.modelData?.gif)
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 6
                    width: badgeTxt.implicitWidth + 10
                    height: 18
                    radius: SilkStyle.radiusChip
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.78)
                    border.width: 1
                    border.color: SilkStyle.colorAmber

                    Text {
                        id: badgeTxt
                        anchors.centerIn: parent
                        text: thumbCell.modelData?.video ? "MP4" : "GIF"
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorAmber
                    }
                }

                // Bottom caption strip
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 24
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.74)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        text: String(thumbCell.modelData?.title ?? "")
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMicro
                        color: thumbCell.isSel ? SilkStyle.colorAmber : SilkStyle.colorSilk
                    }
                }

                MouseArea {
                    id: cellMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.itemSelected(thumbCell.index)
                    onDoubleClicked: root.itemApplied(thumbCell.index)
                }

                // Favorite toggle button (above cellMa)
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6
                    width: 22
                    height: 22
                    radius: 11
                    visible: thumbCell.fav || cellMa.containsMouse || favMa.containsMouse
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.78)
                    border.width: 1
                    border.color: thumbCell.fav ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Text {
                        anchors.centerIn: parent
                        text: thumbCell.fav ? "star" : "star_outline"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeFootnote
                        color: thumbCell.fav ? SilkStyle.colorAmber : SilkStyle.colorSilk
                    }

                    MouseArea {
                        id: favMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.favoriteToggled(thumbCell.modelData)
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.entries.length === 0
        text: root.searching ? Translation.tr("Searching...") : Translation.tr("No wallpapers found")
        font.family: SilkStyle.fontBody
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorMute
    }
}
