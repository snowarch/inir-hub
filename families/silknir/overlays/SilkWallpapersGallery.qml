pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Silksong centered horizontal gallery view for SilkWallpapers (zero MultiEffect/blur, animations paused when hidden).
ColumnLayout {
    id: root

    required property var entries
    required property var selected
    required property int selectedIndex
    property bool searching: false

    signal itemSelected(int index)
    signal itemApplied(int index)
    signal favoriteToggled(var entry)

    function ensureVisible(index: int): void {
        if (stripView.count <= 0) return
        const safe = Math.max(0, Math.min(index, stripView.count - 1))
        stripView.positionViewAtIndex(safe, ListView.Center)
    }

    onSelectedIndexChanged: root.ensureVisible(root.selectedIndex)
    Component.onCompleted: Qt.callLater(() => root.ensureVisible(root.selectedIndex))

    readonly property bool selectedFav: root.selected ? Wallpapers.isFavorite(String(root.selected.key ?? "")) : false
    readonly property string selectedImg: {
        if (!root.selected) return ""
        const p = String(root.selected.path ?? "")
        if (p.length > 0) return Wallpapers.stillUrlFor(p)
        return String(root.selected.sample || root.selected.preview || "")
    }

    spacing: 8

    // Hero centered preview frame
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        radius: SilkStyle.radiusTile
        color: SilkStyle.colorVoid
        border.width: 1
        border.color: root.selected ? SilkStyle.colorAmber : SilkStyle.colorThread
        clip: true

        Image {
            anchors.fill: parent
            anchors.margins: 2
            source: root.selectedImg
            sourceSize.width: 960
            sourceSize.height: 540
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
            smooth: true
        }

        // Subtle Silksong corner diamond accents
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 7
            width: 5
            height: 5
            rotation: 45
            color: SilkStyle.colorAmber
            opacity: 0.72
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: 7
            width: 5
            height: 5
            rotation: 45
            color: SilkStyle.colorAmber
            opacity: 0.72
        }

        // Video / GIF badge
        Rectangle {
            visible: Boolean(root.selected?.video || root.selected?.gif)
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: 10
            width: gVidTxt.implicitWidth + 14
            height: 20
            radius: 10
            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.80)
            border.width: 1
            border.color: SilkStyle.colorAmber
            Text {
                id: gVidTxt
                anchors.centerIn: parent
                text: root.selected?.video ? Translation.tr("▶ Video") : "GIF"
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeMicro
                color: SilkStyle.colorSilk
            }
        }

        // Favorite star button
        Rectangle {
            visible: root.selected !== null
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 10
            width: 24
            height: 24
            radius: 12
            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.80)
            border.width: 1
            border.color: root.selectedFav ? SilkStyle.colorAmber : SilkStyle.colorThread

            Text {
                anchors.centerIn: parent
                text: root.selectedFav ? "star" : "star_outline"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeFootnote
                color: root.selectedFav ? SilkStyle.colorAmber : SilkStyle.colorSilk
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.selected) root.favoriteToggled(root.selected)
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

        MouseArea {
            anchors.fill: parent
            z: -1
            enabled: root.selected !== null
            cursorShape: Qt.PointingHandCursor
            onDoubleClicked: root.itemApplied(root.selectedIndex)
        }
    }

    // Centered horizontal thumbnail carousel
    ListView {
        id: stripView
        Layout.fillWidth: true
        implicitHeight: 54
        orientation: ListView.Horizontal
        spacing: 6
        clip: true
        cacheBuffer: 240
        boundsBehavior: Flickable.StopAtBounds
        preferredHighlightBegin: Math.max(0, (stripView.width - 84) / 2)
        preferredHighlightEnd: Math.max(84, (stripView.width + 84) / 2)
        highlightRangeMode: ListView.ApplyRange
        highlightMoveDuration: (root.visible && SilkConfig.motionEffective) ? SilkStyle.revealDuration : 0
        model: root.entries
        currentIndex: root.selectedIndex

        delegate: Rectangle {
            id: thumb
            required property var modelData
            required property int index
            readonly property bool isSel: thumb.index === root.selectedIndex
            readonly property string tUrl: {
                const p = String(thumb.modelData?.path ?? "")
                if (p.length > 0) return Wallpapers.stillUrlFor(p)
                return String(thumb.modelData?.sample || thumb.modelData?.preview || "")
            }

            width: thumb.isSel ? 86 : 74
            height: 48
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            radius: SilkStyle.radiusChip
            color: SilkStyle.colorVoid
            border.width: thumb.isSel ? 2 : 1
            border.color: thumb.isSel
                ? SilkStyle.colorAmber
                : (tMa.containsMouse ? SilkStyle.colorSilk : ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.24))
            clip: true

            Image {
                anchors.fill: parent
                anchors.margins: 1
                source: thumb.tUrl
                sourceSize.width: 220
                sourceSize.height: 130
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: thumb.isSel ? 1.0 : 0.78
            }

            MouseArea {
                id: tMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: thumb.isSel ? root.itemApplied(thumb.index) : root.itemSelected(thumb.index)
            }
        }
    }
}
