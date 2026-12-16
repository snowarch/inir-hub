pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Silksong skewed diagonal reel view for SilkWallpapers (zero MultiEffect/blur, animations paused when hidden).
Item {
    id: root
    clip: true

    required property var entries
    required property int selectedIndex
    required property string applyTarget
    required property string monitorName
    property bool searching: false

    signal itemSelected(int index)
    signal itemApplied(int index)
    signal favoriteToggled(var entry)

    function ensureVisible(index: int): void {
        if (reelView.count <= 0) return
        const safe = Math.max(0, Math.min(index, reelView.count - 1))
        reelView.positionViewAtIndex(safe, ListView.Center)
    }

    onSelectedIndexChanged: root.ensureVisible(root.selectedIndex)
    Component.onCompleted: Qt.callLater(() => root.ensureVisible(root.selectedIndex))

    ListView {
        id: reelView
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        orientation: ListView.Horizontal
        spacing: 10
        clip: true
        cacheBuffer: 160
        boundsBehavior: Flickable.StopAtBounds
        preferredHighlightBegin: Math.max(0, (reelView.width - 280) / 2)
        preferredHighlightEnd: Math.max(280, (reelView.width + 280) / 2)
        highlightRangeMode: ListView.ApplyRange
        highlightMoveDuration: (root.visible && SilkConfig.motionEffective) ? SilkStyle.revealDuration : 0
        model: root.entries
        currentIndex: root.selectedIndex

        delegate: Item {
            id: reelItem
            required property var modelData
            required property int index

            readonly property bool isSel: reelItem.index === root.selectedIndex
            readonly property bool fav: Wallpapers.isFavorite(String(reelItem.modelData?.key ?? ""))
            readonly property bool isCur: {
                const p = String(reelItem.modelData?.path ?? "")
                if (p.length === 0) return false
                const t = root.applyTarget === "both" ? "main" : root.applyTarget
                return Wallpapers.isCurrentWallpaperPath(p, t, root.monitorName)
            }
            readonly property string imgSource: {
                const p = String(reelItem.modelData?.path ?? "")
                if (p.length > 0) return Wallpapers.stillUrlFor(p)
                return String(reelItem.modelData?.sample || reelItem.modelData?.preview || "")
            }

            width: reelItem.isSel ? Math.min(290, Math.max(200, reelView.width * 0.42)) : 44
            height: Math.max(120, reelView.height - 10)
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined

            Behavior on width {
                enabled: root.visible && SilkConfig.motionEffective
                NumberAnimation { duration: SilkStyle.revealDuration; easing.type: Easing.OutCubic }
            }

            Rectangle {
                id: stripCard
                anchors.fill: parent
                radius: SilkStyle.radiusChip
                color: SilkStyle.colorVoid
                border.width: reelItem.isSel ? 2 : 1
                border.color: reelItem.isSel
                    ? SilkStyle.colorAmber
                    : (reelMa.containsMouse ? SilkStyle.colorSilk : ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.24))
                clip: true

                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -0.14, 0, 22, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                }

                Image {
                    anchors.fill: parent
                    anchors.leftMargin: -36
                    anchors.rightMargin: -36
                    source: reelItem.imgSource
                    sourceSize.width: reelItem.isSel ? 640 : 220
                    sourceSize.height: reelItem.isSel ? 400 : 340
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                    opacity: reelItem.isSel ? 1.0 : (reelMa.containsMouse ? 0.90 : 0.72)
                }

                // Subtle inner silk hairline on active card
                Rectangle {
                    visible: reelItem.isSel
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: Math.max(2, stripCard.radius - 2)
                    color: "transparent"
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.24)
                }

                // Clean Video / GIF badge
                Rectangle {
                    visible: Boolean(reelItem.modelData?.video || reelItem.modelData?.gif)
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 8
                    width: vidRow.implicitWidth + 10
                    height: 18
                    radius: 9
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.80)
                    border.width: 1
                    border.color: reelItem.isSel ? SilkStyle.colorAmber : ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.30)

                    Row {
                        id: vidRow
                        anchors.centerIn: parent
                        spacing: 3
                        Text {
                            text: reelItem.modelData?.video ? "play_arrow" : "gif"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorAmber
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            visible: reelItem.isSel
                            text: reelItem.modelData?.video ? Translation.tr("Video") : "GIF"
                            font.family: SilkStyle.fontMono
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorSilk
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                // Active wallpaper diamond mark
                Rectangle {
                    visible: reelItem.isCur
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.margins: 10
                    width: 18
                    height: 18
                    radius: 9
                    color: SilkStyle.colorAmber
                    Text {
                        anchors.centerIn: parent
                        text: "check"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorVoid
                    }
                }

                // Active card caption
                Rectangle {
                    visible: reelItem.isSel
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 24
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.72)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: reelItem.isCur ? 34 : 10
                        anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: String(reelItem.modelData?.title ?? "")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorSilk
                    }
                }
            }

            MouseArea {
                id: reelMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (reelItem.isSel) root.itemApplied(reelItem.index)
                    else root.itemSelected(reelItem.index)
                }
            }

            // Favorite star button on selected card
            Rectangle {
                visible: reelItem.isSel
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 8
                width: 22
                height: 22
                radius: 11
                color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.78)
                border.width: 1
                border.color: reelItem.fav ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: reelItem.fav ? "star" : "star_outline"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeFootnote
                    color: reelItem.fav ? SilkStyle.colorAmber : SilkStyle.colorSilk
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.favoriteToggled(reelItem.modelData)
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
