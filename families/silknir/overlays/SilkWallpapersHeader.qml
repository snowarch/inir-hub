pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Silksong header bar for SilkWallpapers:
// Source tabs (Library / Favorites / Wallhaven / Live MP4) + explicit Desktop / Overview / Apply actions + close.
RowLayout {
    id: root

    required property string sourceTab
    required property bool onlineEnabled
    required property string applyTarget
    required property bool hasSelection
    required property bool isFavorite
    property string downloadingKey: ""
    property real downloadProgress: 0

    signal tabSelected(string tabId)
    signal favoriteToggled()
    signal applyRequested(string target)
    signal closeRequested()

    spacing: 6

    Text {
        text: "wallpaper"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeTitle
        color: SilkStyle.colorAmber
    }

    Text {
        text: Translation.tr("Wallpapers")
        font.family: SilkStyle.fontDisplay
        font.pixelSize: SilkStyle.typeTitle
        color: SilkStyle.colorSilk
    }

    Repeater {
        model: root.onlineEnabled
            ? [
                { id: "library", icon: "photo_library", label: Translation.tr("Library") },
                { id: "favorites", icon: "star", label: Translation.tr("Favorites") },
                { id: "wallhaven", icon: "public", label: "Wallhaven" },
                { id: "live", icon: "movie", label: Translation.tr("Live MP4") }
            ]
            : [
                { id: "library", icon: "photo_library", label: Translation.tr("Library") },
                { id: "favorites", icon: "star", label: Translation.tr("Favorites") }
            ]

        Rectangle {
            id: tabBtn
            required property var modelData
            readonly property bool active: root.sourceTab === String(tabBtn.modelData.id)

            implicitWidth: tabRow.implicitWidth + 14
            implicitHeight: 26
            radius: 13
            color: tabBtn.active ? SilkStyle.fillActive : (tabMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
            border.width: 1
            border.color: tabBtn.active ? SilkStyle.colorAmber : SilkStyle.colorThread

            Row {
                id: tabRow
                anchors.centerIn: parent
                spacing: 4

                Text {
                    text: String(tabBtn.modelData.icon)
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeFootnote
                    color: tabBtn.active ? SilkStyle.colorAmber : SilkStyle.colorMute
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: String(tabBtn.modelData.label)
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: tabBtn.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: tabMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.tabSelected(String(tabBtn.modelData.id))
            }
        }
    }

    Item { Layout.fillWidth: true }

    // Favorite toggle for selected wallpaper
    Rectangle {
        implicitWidth: 26
        implicitHeight: 26
        radius: 13
        color: root.isFavorite ? SilkStyle.fillActive : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.isFavorite ? SilkStyle.colorAmber : SilkStyle.colorThread

        Text {
            anchors.centerIn: parent
            text: root.isFavorite ? "star" : "star_outline"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeFootnote
            color: root.isFavorite ? SilkStyle.colorAmber : SilkStyle.colorBone
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.hasSelection
            cursorShape: Qt.PointingHandCursor
            onClicked: root.favoriteToggled()
        }
    }

    // Explicit Desktop action
    Rectangle {
        implicitWidth: deskTxt.implicitWidth + 14
        implicitHeight: 26
        radius: 13
        color: root.applyTarget === "main" ? SilkStyle.fillHover : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.applyTarget === "main" ? SilkStyle.colorAmber : SilkStyle.colorThread

        Text {
            id: deskTxt
            anchors.centerIn: parent
            text: Translation.tr("Desktop")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorSilk
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.hasSelection
            cursorShape: Qt.PointingHandCursor
            onClicked: root.applyRequested("main")
        }
    }

    // Explicit Overview backdrop action
    Rectangle {
        implicitWidth: ovTxt.implicitWidth + 14
        implicitHeight: 26
        radius: 13
        color: root.applyTarget === "backdrop" ? SilkStyle.fillHover : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.applyTarget === "backdrop" ? SilkStyle.colorAmber : SilkStyle.colorThread

        Text {
            id: ovTxt
            anchors.centerIn: parent
            text: Translation.tr("Overview")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorSilk
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.hasSelection
            cursorShape: Qt.PointingHandCursor
            onClicked: root.applyRequested("backdrop")
        }
    }

    // Explicit Apply action
    Rectangle {
        implicitWidth: applyTxt.implicitWidth + 18
        implicitHeight: 26
        radius: 13
        color: root.hasSelection ? SilkStyle.fillActive : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.hasSelection ? SilkStyle.colorAmber : SilkStyle.colorThread

        Text {
            id: applyTxt
            anchors.centerIn: parent
            text: root.downloadingKey.length > 0
                ? (Math.round(root.downloadProgress * 100) + "%")
                : Translation.tr("Apply")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            font.weight: Font.DemiBold
            color: root.hasSelection ? SilkStyle.colorSilk : SilkStyle.colorMute
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.hasSelection
            cursorShape: Qt.PointingHandCursor
            onClicked: root.applyRequested("")
        }
    }

    Rectangle {
        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
        radius: 13
        color: closeMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
        border.width: 1
        border.color: SilkStyle.colorThread

        Text {
            anchors.centerIn: parent
            text: "close"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorBone
        }

        MouseArea {
            id: closeMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeRequested()
        }
    }
}
