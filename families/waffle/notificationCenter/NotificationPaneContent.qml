import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.waffle.looks

BodyRectangle {
    id: root
    anchors.fill: parent
    // as tall as what it holds, up to the room the center gives it
    property real maxHeight: Looks.dp(560)
    readonly property real headerHeight: headerRow.implicitHeight + headerRow.Layout.topMargin + contentLayout.anchors.margins * 2
    implicitHeight: Math.min(root.maxHeight, Math.max(Looks.dp(230), contentLayout.implicitHeight + contentLayout.anchors.margins * 2))

    readonly property int notificationCount: Notifications.list.length
    readonly property bool hasNotifications: notificationCount > 0
    property string filterQuery: ""
    readonly property bool searching: filterQuery.trim().length > 0

    ColumnLayout {
        id: contentLayout
        anchors.fill: parent
        anchors.margins: 4
        spacing: 8

        // Header with count and actions
        RowLayout {
            id: headerRow
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.topMargin: 8
            spacing: 8

            WText {
                Layout.fillWidth: !root.hasNotifications
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: Translation.tr("Notifications")
                font.pixelSize: Looks.font.pixelSize.larger
                font.weight: Looks.font.weight.strong
            }

            Rectangle {
                visible: root.hasNotifications
                implicitWidth: Math.max(countLabel.implicitWidth + Looks.dp(12), Looks.dp(22))
                implicitHeight: Looks.dp(22)
                radius: height / 2
                color: Looks.colors.accent
                WText {
                    id: countLabel
                    anchors.centerIn: parent
                    text: root.notificationCount
                    color: Looks.colors.accentFg
                    font.pixelSize: Looks.font.pixelSize.small
                    font.weight: Looks.font.weight.strong
                }
            }

            Item {
                visible: root.hasNotifications
                Layout.fillWidth: true
            }

            // Do Not Disturb toggle
            SmallBorderedIconButton {
                icon.name: Notifications.silent ? "alert-off" : "alert-snooze"
                checked: Notifications.silent
                onClicked: Notifications.silent = !Notifications.silent

                WToolTip {
                    text: Notifications.silent 
                        ? Translation.tr("Do Not Disturb is on") 
                        : Translation.tr("Enable Do Not Disturb")
                    visible: parent.hovered
                }
            }

            // Mark all as read / Clear all
            SmallBorderedIconAndTextButton {
                visible: root.hasNotifications
                iconVisible: false
                text: Translation.tr("Clear all")
                onClicked: Notifications.discardAllNotifications()
            }
        }

        // Only worth showing once the history is big enough to need it.
        Rectangle {
            visible: root.notificationCount > 3
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            implicitHeight: visible ? 32 : 0
            radius: height / 2
            color: Looks.colors.inputBg
            border.width: 1
            border.color: Looks.colors.bg2Border

            onVisibleChanged: if (!visible) root.filterQuery = ""

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 6

                FluentIcon {
                    icon: "search"
                    implicitSize: 14
                    color: Looks.colors.subfg
                }

                WTextInput {
                    id: notificationSearchInput
                    Layout.fillWidth: true
                    onTextChanged: root.filterQuery = text

                    WText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        visible: notificationSearchInput.text.length === 0
                        text: Translation.tr("Search notifications")
                        color: Looks.colors.accentUnfocused
                        font.pixelSize: Looks.font.pixelSize.small
                    }
                }
            }
        }

        // DND status banner
        Rectangle {
            id: dndBanner
            visible: Notifications.silent
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            implicitHeight: visible ? dndRow.implicitHeight + 12 : 0
            radius: Looks.radius.medium
            color: ColorUtils.applyAlpha(Looks.colors.warning, 0.15)
            border.color: ColorUtils.applyAlpha(Looks.colors.warning, 0.3)
            border.width: 1

            RowLayout {
                id: dndRow
                anchors.fill: parent
                anchors.margins: 6
                spacing: 8

                FluentIcon {
                    icon: "alert-off"
                    implicitSize: 14
                    color: Looks.colors.warning
                }

                WText {
                    Layout.fillWidth: true
                    text: Translation.tr("Do Not Disturb is enabled")
                    font.pixelSize: Looks.font.pixelSize.small
                    color: Looks.colors.warning
                }

                WBorderlessButton {
                    implicitWidth: turnOffText.implicitWidth + 16
                    implicitHeight: 24
                    onClicked: Notifications.silent = false

                    contentItem: WText {
                        id: turnOffText
                        anchors.centerIn: parent
                        text: Translation.tr("Turn off")
                        font.pixelSize: Looks.font.pixelSize.small
                        color: Looks.colors.accent
                    }
                }
            }
        }

        // Notification list
        ListView {
            id: notificationListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            // the empty state's mascot and words need their room
            implicitHeight: count > 0 ? contentHeight : Looks.dp(200)
            clip: true
            spacing: 4
            cacheBuffer: 200

            // Smooth transitions
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Looks.transition.enabled ? Looks.transition.duration.medium : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.decelerate }
                    NumberAnimation { property: "x"; from: 30; to: 0; duration: Looks.transition.enabled ? Looks.transition.duration.medium : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.decelerate }
                }
            }
            
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: Looks.transition.enabled ? Looks.transition.duration.normal : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.accelerate }
                    NumberAnimation { property: "x"; to: 50; duration: Looks.transition.enabled ? Looks.transition.duration.normal : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.accelerate }
                }
            }
            
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: Looks.transition.enabled ? Looks.transition.duration.medium : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.standard }
            }

            model: Notifications.appNamesMatching(root.filterQuery)
            delegate: WNotificationGroup {
                required property int index
                required property var modelData
                width: ListView.view.width
                notificationGroup: Notifications.groupsByAppName[modelData]
            }

            // Empty state — also covers "search matched nothing"
            Item {
                visible: notificationListView.count === 0 && notificationListView.height >= emptyColumn.implicitHeight
                anchors.fill: parent

                ColumnLayout {
                    id: emptyColumn
                    anchors.centerIn: parent
                    spacing: 12

                    MascotImage {
                        id: emptyMascot
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 128
                        Layout.preferredHeight: 128
                        visible: notificationListView.height >= Looks.dp(200)
                        surface: "notifications"
                        fallbackSurface: "emptyStates"
                        pose: "cleanup-sweep-loop"
                    }

                    FluentIcon {
                        Layout.alignment: Qt.AlignHCenter
                        visible: !emptyMascot.active && emptyMascot.visible
                        icon: "alert"
                        implicitSize: 48
                    }

                    WText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("No new notifications")
                        font.pixelSize: Looks.font.pixelSize.large
                        color: Looks.colors.subfg
                    }

                    WText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("You're all caught up!")
                        font.pixelSize: Looks.font.pixelSize.normal
                        color: Looks.colors.inactiveIcon
                    }
                }
            }
        }
    }
}
