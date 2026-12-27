pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Item {
    id: root
    readonly property real d: ConnectStyle.density
    readonly property bool compact: root.width > 0 && root.width < Math.round(520 * root.d)
    readonly property int inlineBtnCount: (AndroidState.isHeaderButtonVisible("mirror") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("notifications") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("media") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("wireless") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("unlock") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("layout") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("windowed") ? 1 : 0)
        + (!AndroidState.windowed && AndroidState.isHeaderButtonVisible("pin") ? 1 : 0)
        + (AndroidState.isHeaderButtonVisible("refresh") ? 1 : 0)
    readonly property real inlineNeededW: root.inlineBtnCount * Math.round(30 * root.d) + coreActions.implicitWidth + Math.round(180 * root.d)
    readonly property bool wrapActions: root.width > 0 && root.inlineBtnCount > 0 && root.width < root.inlineNeededW
    readonly property bool ultraCompact: root.width > 0 && root.width < Math.round(350 * root.d)
    implicitHeight: outerCol.implicitHeight

    ColumnLayout {
        id: outerCol
        anchors.fill: parent
        spacing: Math.round(6 * root.d)

        RowLayout {
            id: mainRow
            Layout.fillWidth: true
            spacing: Math.round((root.compact ? 6 : 10) * root.d)

            ConnectSquircle {
                Layout.preferredWidth: Math.round((root.compact ? 28 : 34) * root.d)
                Layout.preferredHeight: Math.round((root.compact ? 28 : 34) * root.d)
                glyph: AndroidState.connected ? "phone_android" : "smartphone"
                tint: AndroidState.connected ? ConnectStyle.accent : ConnectStyle.gray
            }

            ColumnLayout {
                id: titleCol
                Layout.fillWidth: true
                Layout.minimumWidth: Math.round(90 * root.d)
                spacing: Math.round(1 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    StyledText {
                        id: titleLabel
                        Layout.fillWidth: true
                        Layout.minimumWidth: Math.round(48 * root.d)
                        Layout.maximumWidth: Math.max(Math.round(48 * root.d), implicitWidth)
                        elide: Text.ElideRight
                        text: AndroidState.connected ? AndroidState.deviceName : Translation.tr("No device connected")
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontTitle
                        font.pixelSize: root.compact ? ConnectStyle.typeBody : ConnectStyle.typeHeadline
                        font.weight: ConnectStyle.weight(Font.Bold)
                    }

                    ConnectPlate {
                        id: devBadge
                        visible: AndroidState.devices.length > 0
                        readonly property int badgeW: devBadgeRow.implicitWidth + Math.round(10 * root.d)
                        Layout.preferredWidth: badgeW
                        Layout.minimumWidth: badgeW
                        Layout.maximumWidth: badgeW
                        Layout.preferredHeight: Math.round(18 * root.d)
                        implicitWidth: badgeW
                        implicitHeight: Math.round(18 * root.d)
                        radius: ConnectStyle.compactRadius(9)
                        lit: AndroidState.devicesOpen
                        color: AndroidState.devicesOpen ? ConnectStyle.accentFill : ConnectStyle.formPlate

                        Row {
                            id: devBadgeRow
                            anchors.centerIn: parent
                            spacing: Math.round(2 * root.d)

                            StyledText {
                                visible: !root.ultraCompact
                                anchors.verticalCenter: parent.verticalCenter
                                text: AndroidState.devices.length > 1
                                    ? Translation.tr("%1 dev.").arg(AndroidState.devices.length)
                                    : Translation.tr("Switch")
                                color: AndroidState.devicesOpen ? ConnectStyle.inkOnAccentFill : ConnectStyle.subtext
                                font.family: ConnectStyle.fontMain
                                font.pixelSize: Math.max(9, Math.round(10 * root.d))
                                font.weight: ConnectStyle.weight(Font.Bold)
                            }

                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                text: AndroidState.devicesOpen ? "expand_less" : "expand_more"
                                iconSize: Math.round(13 * root.d)
                                color: AndroidState.devicesOpen ? ConnectStyle.inkOnAccentFill : ConnectStyle.subtext
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AndroidState.toggleSheet("devices")
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 0
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * root.d)

                    Rectangle {
                        width: Math.round(6 * root.d)
                        height: width
                        radius: width / 2
                        color: AndroidState.connected ? ConnectStyle.success : ConnectStyle.muted
                        Behavior on color { ColorAnimation { duration: ConnectStyle.revealDuration } }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: {
                            if (!AndroidState.connected)
                                return Translation.tr("Offline")
                            if (AndroidState.hasAdb && AndroidState.hasKde)
                                return "ADB + KDE Connect"
                            if (AndroidState.connectionType === "wireless")
                                return Translation.tr("Wireless ADB")
                            if (AndroidState.connectionType === "adb")
                                return Translation.tr("ADB connected")
                            return AndroidState.deviceIp.length > 0
                                ? `KDE Connect (${AndroidState.deviceIp})`
                                : "KDE Connect"
                        }
                        color: ConnectStyle.subtext
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: ConnectStyle.typeCaption
                    }
                }
            }

            Row {
                id: inlineActions
                visible: !root.wrapActions
                Layout.alignment: Qt.AlignVCenter
                spacing: Math.round(2 * root.d)

                readonly property int btnSize: Math.round((root.compact ? 26 : 28) * root.d)
                readonly property int glyphSize: Math.round((root.compact ? 15 : 16) * root.d)

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("mirror")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: AndroidState.mirrorRunning ? "cast_connected" : "cast"
                    selected: AndroidState.mirrorRunning
                    Accessible.name: AndroidState.mirrorRunning ? Translation.tr("Stop mirror") : Translation.tr("Screen mirror")
                    onClicked: AndroidState.openScrcpyWindow()
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("notifications")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "notifications"
                    selected: AndroidState.notificationsOpen
                    Accessible.name: Translation.tr("Phone notifications")
                    onClicked: AndroidState.toggleSheet("notifications")
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("media")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "music_note"
                    selected: AndroidState.mediaVisible
                    Accessible.name: Translation.tr("Media controls")
                    onClicked: AndroidState.mediaVisible = !AndroidState.mediaVisible
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("wireless")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "wifi"
                    selected: AndroidState.wirelessOpen
                    Accessible.name: Translation.tr("Wireless pairing")
                    onClicked: AndroidState.toggleSheet("wireless")
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("unlock")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "lock_open"
                    Accessible.name: Translation.tr("Wake and unlock")
                    onClicked: AndroidState.wakeAndUnlock()
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("layout")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: AndroidState.verticalLayout ? "view_column" : "view_agenda"
                    selected: AndroidState.verticalLayout
                    Accessible.name: Translation.tr("Layout")
                    onClicked: AndroidState.verticalLayout = !AndroidState.verticalLayout
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("windowed")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: AndroidState.windowed ? "close_fullscreen" : "open_in_new"
                    selected: AndroidState.windowed
                    Accessible.name: AndroidState.windowed ? Translation.tr("Open over the desktop") : Translation.tr("Open in window")
                    onClicked: AndroidState.windowed = !AndroidState.windowed
                }

                ConnectIconButton {
                    visible: !AndroidState.windowed && AndroidState.isHeaderButtonVisible("pin")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "keep"
                    selected: AndroidState.pinned
                    Accessible.name: AndroidState.pinned ? Translation.tr("Stop keeping open") : Translation.tr("Keep open")
                    onClicked: AndroidState.pinned = !AndroidState.pinned
                }

                ConnectIconButton {
                    visible: AndroidState.isHeaderButtonVisible("refresh")
                    implicitWidth: inlineActions.btnSize
                    implicitHeight: inlineActions.btnSize
                    iconSize: inlineActions.glyphSize
                    materialIcon: "refresh"
                    Accessible.name: Translation.tr("Refresh devices")
                    onClicked: AndroidState.refresh()
                }
            }

            Row {
                id: coreActions
                Layout.alignment: Qt.AlignVCenter
                spacing: Math.round(2 * root.d)

                readonly property int btnSize: Math.round((root.compact ? 26 : 28) * root.d)
                readonly property int glyphSize: Math.round((root.compact ? 15 : 16) * root.d)

                ConnectIconButton {
                    implicitWidth: coreActions.btnSize
                    implicitHeight: coreActions.btnSize
                    iconSize: coreActions.glyphSize
                    materialIcon: "tune"
                    selected: AndroidState.customizeOpen
                    Accessible.name: Translation.tr("Customize layout")
                    onClicked: AndroidState.toggleSheet("customize")
                }

                ConnectIconButton {
                    visible: !AndroidState.windowed
                    implicitWidth: coreActions.btnSize
                    implicitHeight: coreActions.btnSize
                    iconSize: coreActions.glyphSize
                    materialIcon: "close"
                    Accessible.name: Translation.tr("Close")
                    onClicked: AndroidState.open = false
                }
            }
        }

        Flow {
            id: wrappedActions
            visible: root.wrapActions
            Layout.fillWidth: true
            spacing: Math.round(3 * root.d)

            readonly property int btnSize: Math.round(27 * root.d)
            readonly property int glyphSize: Math.round(15 * root.d)

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("mirror")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: AndroidState.mirrorRunning ? "cast_connected" : "cast"
                selected: AndroidState.mirrorRunning
                Accessible.name: AndroidState.mirrorRunning ? Translation.tr("Stop mirror") : Translation.tr("Screen mirror")
                onClicked: AndroidState.openScrcpyWindow()
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("notifications")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "notifications"
                selected: AndroidState.notificationsOpen
                Accessible.name: Translation.tr("Phone notifications")
                onClicked: AndroidState.toggleSheet("notifications")
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("media")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "music_note"
                selected: AndroidState.mediaVisible
                Accessible.name: Translation.tr("Media controls")
                onClicked: AndroidState.mediaVisible = !AndroidState.mediaVisible
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("wireless")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "wifi"
                selected: AndroidState.wirelessOpen
                Accessible.name: Translation.tr("Wireless pairing")
                onClicked: AndroidState.toggleSheet("wireless")
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("unlock")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "lock_open"
                Accessible.name: Translation.tr("Wake and unlock")
                onClicked: AndroidState.wakeAndUnlock()
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("layout")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: AndroidState.verticalLayout ? "view_column" : "view_agenda"
                selected: AndroidState.verticalLayout
                Accessible.name: Translation.tr("Layout")
                onClicked: AndroidState.verticalLayout = !AndroidState.verticalLayout
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("windowed")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: AndroidState.windowed ? "close_fullscreen" : "open_in_new"
                selected: AndroidState.windowed
                Accessible.name: AndroidState.windowed ? Translation.tr("Open over the desktop") : Translation.tr("Open in window")
                onClicked: AndroidState.windowed = !AndroidState.windowed
            }

            ConnectIconButton {
                visible: !AndroidState.windowed && AndroidState.isHeaderButtonVisible("pin")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "keep"
                selected: AndroidState.pinned
                Accessible.name: AndroidState.pinned ? Translation.tr("Stop keeping open") : Translation.tr("Keep open")
                onClicked: AndroidState.pinned = !AndroidState.pinned
            }

            ConnectIconButton {
                visible: AndroidState.isHeaderButtonVisible("refresh")
                implicitWidth: wrappedActions.btnSize
                implicitHeight: wrappedActions.btnSize
                iconSize: wrappedActions.glyphSize
                materialIcon: "refresh"
                Accessible.name: Translation.tr("Refresh devices")
                onClicked: AndroidState.refresh()
            }
        }
    }
}
