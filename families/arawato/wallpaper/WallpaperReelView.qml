pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.arawato.style

ListView {
    id: reelView
    required property var entries
    required property int selectedIndex
    required property string applyTarget
    required property string monitorName
    signal itemSelected(int idx)
    signal itemApplied(var entry)

    orientation: ListView.Horizontal
    spacing: 10
    clip: true
    cacheBuffer: 120
    preferredHighlightBegin: Math.max(0, (width - 230) / 2)
    preferredHighlightEnd: Math.max(230, (width + 230) / 2)
    highlightRangeMode: ListView.ApplyRange
    highlightMoveDuration: ArawatoStyle.animationsEnabled ? 180 : 0
    model: reelView.entries
    currentIndex: reelView.selectedIndex

    delegate: Item {
        id: reelItem
        required property var modelData
        required property int index
        readonly property bool isSel: index === reelView.selectedIndex
        readonly property bool isCur: {
            if (!modelData || !modelData.path) return false
            const t = reelView.applyTarget === "both" ? "main" : reelView.applyTarget
            return Wallpapers.isCurrentWallpaperPath(modelData.path, t, reelView.monitorName)
        }

        width: isSel ? Math.min(240, reelView.width * 0.44) : 38
        height: reelView.height - 8
        anchors.verticalCenter: parent.verticalCenter

        Behavior on width {
            enabled: ArawatoStyle.animationsEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            color: ArawatoStyle.carbon
            border.width: reelItem.isSel ? 2 : 1
            border.color: reelItem.isSel ? ArawatoStyle.crimson : ArawatoStyle.dim
            clip: true

            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.14, 0, 22, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }

            Image {
                anchors.fill: parent; anchors.leftMargin: -34; anchors.rightMargin: -34
                source: reelItem.modelData?.path ? Wallpapers.stillUrlFor(reelItem.modelData.path) : String(reelItem.modelData?.sample || reelItem.modelData?.preview || "")
                sourceSize.width: reelItem.isSel ? 640 : 220
                sourceSize.height: reelItem.isSel ? 400 : 340
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                opacity: reelItem.isSel ? 1.0 : 0.72
            }

            Rectangle {
                visible: reelItem.modelData?.video ?? false
                anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                width: vidTag.implicitWidth + 8; height: 18
                color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.crimson
                Text { id: vidTag; anchors.centerIn: parent; text: Translation.tr("▶ VIDEO"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
            }

            Rectangle {
                visible: reelItem.isCur
                anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.margins: 8
                width: 18; height: 18; color: ArawatoStyle.crimson
                Text { anchors.centerIn: parent; text: "✓"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
            }
        }

        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (reelItem.isSel) reelView.itemApplied(reelItem.modelData)
                else reelView.itemSelected(reelItem.index)
            }
        }
    }
}
