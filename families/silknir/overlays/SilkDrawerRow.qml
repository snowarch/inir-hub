pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.models
import qs.modules.silknir.core

// Lightweight single result row for SilkDrawer.
// Resolves system app icons strictly via AppSearch.iconSource() with glyph fallback and zero GPU effects.
Item {
    id: root

    required property var itemData
    required property bool selected

    signal activated()
    signal hovered()

    implicitHeight: 50
    height: 50
    clip: true

    readonly property int iconKind: Number(root.itemData?.iconType ?? LauncherSearchResult.IconType.System)
    readonly property string rawIcon: String(root.itemData?.iconName ?? root.itemData?.icon ?? "")
    readonly property string systemIconUrl: root.iconKind === LauncherSearchResult.IconType.System
        ? AppSearch.iconSource([root.rawIcon], "application-x-executable")
        : ""
    readonly property bool isTextIcon: root.iconKind === LauncherSearchResult.IconType.Text
    readonly property bool isMaterialIcon: root.iconKind === LauncherSearchResult.IconType.Material
    readonly property string titleText: String(root.itemData?.name ?? "")
    readonly property string subtitleText: String(root.itemData?.comment ?? root.itemData?.genericName ?? "")
    readonly property string badgeText: String(root.selected
        ? (root.itemData?.verb ?? root.itemData?.type ?? "")
        : (root.itemData?.type ?? ""))

    Rectangle {
        id: rowCard
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        radius: SilkStyle.radiusRow
        color: root.selected
            ? SilkStyle.fillActive
            : (rowMouse.containsMouse ? SilkStyle.fillHover : "transparent")
        border.width: 1
        border.color: root.selected
            ? SilkStyle.colorAmber
            : (rowMouse.containsMouse ? SilkStyle.colorThread : "transparent")

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10

            // App / provider icon container
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignVCenter
                radius: SilkStyle.radiusChip
                color: root.selected ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.selected ? SilkStyle.colorAmber : SilkStyle.colorThread

                Image {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    visible: root.systemIconUrl.length > 0
                    source: root.systemIconUrl
                    sourceSize.width: 22
                    sourceSize.height: 22
                    asynchronous: true
                    smooth: true
                    fillMode: Image.PreserveAspectFit
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.systemIconUrl.length === 0 && root.isTextIcon
                    text: root.rawIcon
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeTitle
                    color: SilkStyle.colorSilk
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.systemIconUrl.length === 0 && !root.isTextIcon
                    text: (root.isMaterialIcon && root.rawIcon.length > 0) ? root.rawIcon : "apps"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeTitle
                    color: root.selected ? SilkStyle.colorAmber : SilkStyle.colorBone
                }
            }

            // Title + optional comment
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.titleText
                    elide: Text.ElideRight
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeLabel
                    font.weight: root.selected ? Font.DemiBold : Font.Normal
                    color: root.selected ? SilkStyle.colorSilk : SilkStyle.colorBone
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.subtitleText.length > 0
                    text: root.subtitleText
                    elide: Text.ElideRight
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }
            }

            // Action / category chip
            Rectangle {
                visible: root.badgeText.length > 0
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: badgeLabel.implicitWidth + 12
                implicitHeight: badgeLabel.implicitHeight + 6
                radius: SilkStyle.radiusChip
                color: root.selected ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.selected ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    id: badgeLabel
                    anchors.centerIn: parent
                    text: root.badgeText
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: root.selected ? SilkStyle.colorAmber : SilkStyle.colorMute
                }
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.hovered()
            onClicked: root.activated()
        }
    }
}
