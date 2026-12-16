pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core
import qs.modules.silknir.frame

// Interior two-column Crest menu view for SilkSession (translated 1:1 from game_menu.png).
Item {
    id: root

    required property var actions
    required property int columnsCount
    required property int selectedIndex
    required property string confirmActionId
    required property bool packageManagerRunning
    required property bool downloadRunning

    signal closeRequested()
    signal indexHovered(int idx)
    signal indexActivated(int idx)
    signal confirmCancelled()
    signal confirmAccepted(string actionId)

    readonly property var selectedAction: root.actions[Math.max(0, Math.min(root.selectedIndex, root.actions.length - 1))] ?? null

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 28
        anchors.bottomMargin: 22
        anchors.leftMargin: 34
        anchors.rightMargin: 28
        spacing: 14

        // Top header bar (serif title + hairline flourish + warnings + close)
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: Translation.tr("Session")
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeTitle
                font.letterSpacing: 1.4
                color: SilkStyle.colorSilk
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: SilkStyle.colorThread
            }

            Rectangle {
                visible: root.packageManagerRunning
                radius: SilkStyle.radiusChip
                color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.16)
                border.width: 1
                border.color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.55)
                implicitHeight: 24
                implicitWidth: pkgRow.implicitWidth + 14

                RowLayout {
                    id: pkgRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: "inventory_2"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorAmber
                    }
                    Text {
                        text: Translation.tr("Package update active")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorAmber
                    }
                }
            }

            Rectangle {
                visible: root.downloadRunning
                radius: SilkStyle.radiusChip
                color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.16)
                border.width: 1
                border.color: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.55)
                implicitHeight: 24
                implicitWidth: dlRow.implicitWidth + 14

                RowLayout {
                    id: dlRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: "downloading"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorAmber
                    }
                    Text {
                        text: Translation.tr("Download active")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorAmber
                    }
                }
            }

            Rectangle {
                width: 28
                height: 28
                radius: SilkStyle.radiusChip
                color: closeMa.containsMouse ? SilkStyle.fillHover : "transparent"
                border.width: 1
                border.color: closeMa.containsMouse ? SilkStyle.colorPanelBorder : SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: "close"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeLabel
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

        // Top 1:1 Silksong ornamental bar (Hornet mask + interlaced silk arms)
        SilkOrnamentBar {
            Layout.fillWidth: true
            variant: "top"
            strokeColor: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorSilk
        }

        // Central Crest two-column layout: medallion grid (~55%) | hairline | detail inspector (~45%)
        RowLayout {
            id: contentRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20

            readonly property int usableWidth: Math.max(540, contentRow.width - 41)
            readonly property int gridPanelWidth: Math.max(448, Math.round(contentRow.usableWidth * 0.56))

            Item {
                id: gridHost
                Layout.preferredWidth: contentRow.gridPanelWidth
                Layout.minimumWidth: 448
                Layout.fillHeight: true
                clip: true

                readonly property int cols: Math.max(1, root.columnsCount)
                readonly property int colGap: 8
                readonly property int insetLeft: 10
                readonly property int insetTop: 12
                readonly property int cellWidth: Math.max(
                    104,
                    Math.floor((gridHost.width - gridHost.insetLeft - 4 - (gridHost.cols - 1) * gridHost.colGap) / gridHost.cols)
                )

                GridLayout {
                    id: actionGrid
                    anchors.fill: parent
                    anchors.leftMargin: gridHost.insetLeft
                    anchors.topMargin: gridHost.insetTop
                    anchors.rightMargin: 4
                    anchors.bottomMargin: 4
                    columns: gridHost.cols
                    rowSpacing: 12
                    columnSpacing: gridHost.colGap

                    Repeater {
                        model: root.actions

                        Item {
                            id: slotItem
                            required property var modelData
                            required property int index

                            readonly property bool selected: root.selectedIndex === slotItem.index
                            readonly property bool confirming: root.confirmActionId === slotItem.modelData.id
                            readonly property color ringColor: slotItem.confirming
                                ? SilkStyle.colorCrimson
                                : (slotItem.selected
                                    ? (slotItem.modelData.destructive ? SilkStyle.colorCrimson : SilkStyle.colorAmber)
                                    : SilkStyle.colorThread)

                            Layout.preferredWidth: gridHost.cellWidth
                            Layout.minimumWidth: 104
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 106
                            clip: true

                            MouseArea {
                                id: slotMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.indexHovered(slotItem.index)
                                onClicked: root.indexActivated(slotItem.index)
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                spacing: 6

                                Item {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 70
                                    height: 70

                                    // Sharp L-shaped corner selection brackets (from game_menu.png)
                                    Rectangle { visible: slotItem.selected || slotMa.containsMouse; anchors.left: parent.left; anchors.top: parent.top; width: 11; height: 2; color: slotItem.ringColor }
                                    Rectangle { visible: slotItem.selected || slotMa.containsMouse; anchors.left: parent.left; anchors.top: parent.top; width: 2; height: 11; color: slotItem.ringColor }
                                    Rectangle { visible: slotItem.selected || slotMa.containsMouse; anchors.right: parent.right; anchors.bottom: parent.bottom; width: 11; height: 2; color: slotItem.ringColor }
                                    Rectangle { visible: slotItem.selected || slotMa.containsMouse; anchors.right: parent.right; anchors.bottom: parent.bottom; width: 2; height: 11; color: slotItem.ringColor }

                                    // Top diamond crest crown above medallion
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.top
                                        anchors.topMargin: 1
                                        width: 7
                                        height: 7
                                        rotation: 45
                                        color: slotItem.selected ? slotItem.ringColor : SilkStyle.colorThread
                                    }

                                    // Circular tool medallion
                                    Rectangle {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: 2
                                        width: 54
                                        height: 54
                                        radius: 27
                                        color: slotItem.confirming
                                            ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.22)
                                            : (slotItem.selected
                                                ? ColorUtils.applyAlpha(slotItem.ringColor, 0.16)
                                                : ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.72))
                                        border.width: slotItem.selected ? 2 : 1
                                        border.color: slotItem.ringColor

                                        Text {
                                            anchors.centerIn: parent
                                            text: slotItem.modelData.icon
                                            font.family: SilkStyle.fontIcon
                                            font.pixelSize: SilkStyle.typeHero
                                            color: slotItem.selected ? SilkStyle.colorSilk : SilkStyle.colorBone
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    text: slotItem.modelData.label
                                    font.family: SilkStyle.fontBody
                                    font.pixelSize: SilkStyle.typeFootnote
                                    color: slotItem.confirming
                                        ? SilkStyle.colorCrimson
                                        : (slotItem.selected ? SilkStyle.colorSilk : SilkStyle.colorMute)
                                }
                            }
                        }
                    }
                }
            }

            // Vertical hairline divider (from game_menu.png)
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                color: SilkStyle.colorThread
            }

            // Right detail & 2-step confirmation inspector (~44% of usable width)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: Math.max(220, contentRow.usableWidth - contentRow.gridPanelWidth)
                Layout.minimumWidth: 210
                Layout.fillHeight: true
                spacing: 12

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 68
                    height: 68
                    radius: 34
                    color: root.confirmActionId.length > 0
                        ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.20)
                        : ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.80)
                    border.width: 2
                    border.color: root.confirmActionId.length > 0
                        ? SilkStyle.colorCrimson
                        : ((root.selectedAction?.destructive ?? false) ? SilkStyle.colorCrimson : SilkStyle.colorAmber)

                    Text {
                        anchors.centerIn: parent
                        text: root.selectedAction?.icon ?? "power_settings_new"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeHero
                        color: SilkStyle.colorSilk
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.selectedAction?.label ?? ""
                    font.family: SilkStyle.fontDisplay
                    font.pixelSize: SilkStyle.typeTitle
                    font.letterSpacing: 0.8
                    color: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorSilk
                }

                SilkCrest {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 112
                    implicitHeight: 14
                    strokeColor: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorThread
                }

                Text {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    text: root.confirmActionId.length > 0
                        ? Translation.tr("Press Enter or click Confirm to proceed.")
                        : (root.selectedAction?.description ?? "")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMeta
                    color: root.confirmActionId.length > 0 ? SilkStyle.colorSilk : SilkStyle.colorBone
                }

                RowLayout {
                    visible: root.confirmActionId.length > 0
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: SilkStyle.radiusRow
                        color: cancelBtnMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: SilkStyle.colorThread

                        Text {
                            anchors.centerIn: parent
                            text: Translation.tr("Cancel")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeMeta
                            color: SilkStyle.colorBone
                        }
                        MouseArea {
                            id: cancelBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.confirmCancelled()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        radius: SilkStyle.radiusRow
                        color: confirmBtnMa.containsMouse
                            ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.42)
                            : ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.28)
                        border.width: 1
                        border.color: SilkStyle.colorCrimson

                        Text {
                            anchors.centerIn: parent
                            text: Translation.tr("Confirm")
                            font.family: SilkStyle.fontDisplay
                            font.pixelSize: SilkStyle.typeMeta
                            color: SilkStyle.colorSilk
                        }
                        MouseArea {
                            id: confirmBtnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.confirmAccepted(root.confirmActionId)
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // Bottom 1:1 Silksong ornamental bar (carved oval emblem + interlaced silk arms)
        SilkOrnamentBar {
            Layout.fillWidth: true
            variant: "bottom"
            strokeColor: root.confirmActionId.length > 0 ? SilkStyle.colorCrimson : SilkStyle.colorSilk
        }

        // Bottom keybind hints footer (from game_menu.png)
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: Translation.tr("Arrows: Navigate · Enter: Confirm")
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.confirmActionId.length > 0
                    ? Translation.tr("Esc: Cancel confirmation")
                    : Translation.tr("Esc: Close")
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }
        }
    }
}
