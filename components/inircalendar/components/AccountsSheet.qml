pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    readonly property real d: CalendarStyle.density
    property string activePage: "signin"
    property bool entered: false

    readonly property bool isSubpage: root.activePage === "google" || root.activePage === "microsoft" || root.activePage === "caldav" || root.activePage === "ics"
    readonly property string pageTitle: {
        if (root.activePage === "google") return Translation.tr("Google OAuth")
        if (root.activePage === "microsoft") return Translation.tr("Microsoft OAuth")
        if (root.activePage === "caldav") return Translation.tr("CalDAV")
        if (root.activePage === "ics") return Translation.tr("ICS Feeds")
        if (root.activePage === "local") return Translation.tr("Local Calendars")
        if (root.activePage === "prefs") return Translation.tr("Preferences")
        return Translation.tr("Online Accounts")
    }
    readonly property var topTabs: [
        { id: "signin", icon: "cloud_sync", label: Translation.tr("Accounts") },
        { id: "local", icon: "calendar_today", label: Translation.tr("Local") },
        { id: "prefs", icon: "settings", label: Translation.tr("Preferences") }
    ]

    Component.onCompleted: root.entered = true

    Rectangle {
        anchors.fill: parent
        color: CalendarStyle.surface
        opacity: root.entered ? 0.68 : 0.0
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: CalendarState.accountsOpen = false
    }

    CalPlate {
        id: card
        anchors.centerIn: parent
        width: Math.min(root.width - Math.round(48 * root.d), Math.round(560 * root.d))
        height: Math.min(root.height - Math.round(48 * root.d), Math.round(610 * root.d))
        radius: CalendarStyle.radiusCard
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.95

        transform: Translate {
            y: root.entered ? 0 : Math.round(14 * root.d)
            Behavior on y {
                enabled: CalendarStyle.motionEnabled
                NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
            }
        }
        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
            spacing: Math.round(12 * root.d)

            // GNOME-style AdwHeaderBar (Back button on subpages + centered title + Close)
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                Item {
                    implicitWidth: Math.round(30 * root.d)
                    implicitHeight: Math.round(30 * root.d)

                    CalIconButton {
                        visible: root.isSubpage
                        anchors.centerIn: parent
                        icon: "arrow_back"
                        tooltip: Translation.tr("Back")
                        size: 28
                        onClicked: root.activePage = "signin"
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.pageTitle
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeHeadline
                    font.weight: CalendarStyle.weight(Font.Bold)
                    elide: Text.ElideRight
                }

                CalIconButton {
                    icon: "close"
                    tooltip: Translation.tr("Close")
                    size: 28
                    onClicked: CalendarState.accountsOpen = false
                }
            }

            // GNOME-style centered AdwViewSwitcher (visible on top-level views)
            CalPlate {
                id: tabBar
                visible: !root.isSubpage
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: Math.round(34 * root.d)
                implicitWidth: tabRow.implicitWidth + Math.round(6 * root.d)
                radius: CalendarStyle.isNihil ? Math.round(height / 2) : CalendarStyle.radiusButton
                color: CalendarStyle.fill

                readonly property int activeIndex: {
                    for (let i = 0; i < root.topTabs.length; i++) {
                        if (root.topTabs[i].id === root.activePage) return i
                    }
                    return 0
                }
                readonly property Item activeTabItem: topTabRep.itemAt(tabBar.activeIndex)

                Rectangle {
                    visible: tabBar.activeTabItem !== null
                    x: tabRow.x + (tabBar.activeTabItem ? tabBar.activeTabItem.x : 0)
                    y: Math.round(3 * root.d)
                    width: tabBar.activeTabItem ? tabBar.activeTabItem.width : 0
                    height: Math.round(28 * root.d)
                    radius: CalendarStyle.isNihil ? Math.round(height / 2) : Math.max(4, CalendarStyle.radiusButton - 2)
                    color: CalendarStyle.accentFill
                    Behavior on x {
                        enabled: CalendarStyle.motionEnabled
                        NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
                    }
                    Behavior on width {
                        enabled: CalendarStyle.motionEnabled
                        NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
                    }
                }

                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: Math.round(2 * root.d)

                    Repeater {
                        id: topTabRep
                        model: root.topTabs
                        delegate: MouseArea {
                            id: tBtn
                            required property var modelData
                            readonly property bool selected: root.activePage === modelData.id
                            height: Math.round(28 * root.d)
                            width: Math.round(tContent.implicitWidth + 20 * root.d)
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activePage = modelData.id

                            Row {
                                id: tContent
                                anchors.centerIn: parent
                                spacing: Math.round(6 * root.d)

                                MaterialSymbol {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tBtn.modelData.icon
                                    iconSize: Math.round(15 * root.d)
                                    color: tBtn.selected ? CalendarStyle.inkOnAccentFill : CalendarStyle.subtext
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tBtn.modelData.label
                                    color: tBtn.selected ? CalendarStyle.inkOnAccentFill : CalendarStyle.text
                                    font.family: CalendarStyle.fontLabel
                                    font.pixelSize: CalendarStyle.typeMeta
                                    font.weight: CalendarStyle.weight(tBtn.selected ? Font.DemiBold : Font.Medium)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: CalendarStyle.hairline
                opacity: 0.55
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: tabCol.implicitHeight + Math.round(8 * root.d)
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: tabCol
                    width: parent.width
                    spacing: Math.round(12 * root.d)

                    AccountsSignInTab {
                        visible: root.activePage === "signin"
                        Layout.fillWidth: true
                        onOpenSubpage: tabId => { root.activePage = tabId }
                    }

                    AccountsGoogleTab {
                        visible: root.activePage === "google"
                        Layout.fillWidth: true
                        onOpenIcsTab: root.activePage = "ics"
                    }

                    AccountsMicrosoftTab {
                        visible: root.activePage === "microsoft"
                        Layout.fillWidth: true
                    }

                    AccountsCaldavTab {
                        visible: root.activePage === "caldav"
                        Layout.fillWidth: true
                    }

                    AccountsLocalTab {
                        visible: root.activePage === "local"
                        Layout.fillWidth: true
                    }

                    AccountsIcsTab {
                        visible: root.activePage === "ics"
                        Layout.fillWidth: true
                    }

                    // GNOME boxed Preferences group
                    CalPlate {
                        visible: root.activePage === "prefs"
                        Layout.fillWidth: true
                        implicitHeight: prefsCol.implicitHeight
                        radius: CalendarStyle.radiusCard
                        color: CalendarStyle.fill
                        clip: true

                        ColumnLayout {
                            id: prefsCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            spacing: 0

                            Repeater {
                                model: [
                                    { id: "windowed", title: Translation.tr("Open as standalone window"), sub: Translation.tr("Use a full resizable Niri window instead of a desktop overlay"), val: CalendarState.windowed },
                                    { id: "monday", title: Translation.tr("Week starts on Monday"), sub: Translation.tr("Disable to start weeks on Sunday"), val: CalendarState.weekStartsMonday },
                                    { id: "24h", title: Translation.tr("24-hour time format"), sub: Translation.tr("Show 14:00 instead of 2:00 PM"), val: CalendarState.use24Hour },
                                    { id: "tasksCal", title: Translation.tr("Show tasks on calendar"), sub: Translation.tr("Display Local, Google Tasks and Microsoft To Do items with due dates in calendar views"), val: CalendarState.showTasksInCalendar },
                                    { id: "reminders", title: Translation.tr("Desktop reminders"), sub: Translation.tr("Send desktop notifications for upcoming events and tasks"), val: CalendarState.desktopReminders },
                                    { id: "hideEmails", title: Translation.tr("Hide email addresses"), sub: Translation.tr("Mask account emails in the sidebar, tasks and account lists"), val: CalendarState.hideEmails },
                                    { id: "shell", title: Translation.tr("Include shell CalendarSync events"), sub: Translation.tr("Display read-only calendars already configured in iNiR Settings"), val: CalendarState.showShellSync }
                                ]
                                delegate: ColumnLayout {
                                    id: prefItem
                                    required property var modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Rectangle {
                                        visible: prefItem.index > 0
                                        Layout.fillWidth: true
                                        Layout.leftMargin: Math.round(14 * root.d)
                                        implicitHeight: 1
                                        color: CalendarStyle.hairline
                                        opacity: 0.55
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        implicitHeight: Math.round(58 * root.d)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Math.round(14 * root.d)
                                            anchors.rightMargin: Math.round(12 * root.d)
                                            spacing: Math.round(10 * root.d)

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: Math.round(1 * root.d)

                                                StyledText {
                                                    Layout.fillWidth: true
                                                    text: prefItem.modelData.title
                                                    color: CalendarStyle.text
                                                    font.family: CalendarStyle.fontMain
                                                    font.pixelSize: CalendarStyle.typeLabel
                                                    font.weight: CalendarStyle.weight(Font.Medium)
                                                    elide: Text.ElideRight
                                                }

                                                StyledText {
                                                    Layout.fillWidth: true
                                                    text: prefItem.modelData.sub
                                                    color: CalendarStyle.subtext
                                                    font.family: CalendarStyle.fontMain
                                                    font.pixelSize: CalendarStyle.typeCaption
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            CalButton {
                                                visible: prefItem.modelData.id === "reminders"
                                                compact: true
                                                icon: "notifications_active"
                                                text: Translation.tr("Test")
                                                onClicked: CalendarState.sendTestNotification()
                                            }

                                            CalSwitch {
                                                checked: prefItem.modelData.val
                                                onToggled: v => {
                                                    if (prefItem.modelData.id === "windowed") CalendarState.windowed = v
                                                    else if (prefItem.modelData.id === "monday") CalendarState.weekStartsMonday = v
                                                    else if (prefItem.modelData.id === "24h") CalendarState.use24Hour = v
                                                    else if (prefItem.modelData.id === "tasksCal") CalendarState.showTasksInCalendar = v
                                                    else if (prefItem.modelData.id === "reminders") CalendarState.desktopReminders = v
                                                    else if (prefItem.modelData.id === "hideEmails") CalendarState.hideEmails = v
                                                    else if (prefItem.modelData.id === "shell") CalendarState.showShellSync = v
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
