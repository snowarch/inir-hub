pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    readonly property real d: CalendarStyle.density
    implicitWidth: Math.round(244 * root.d)

    function focusSearch(): void {
        searchField.forceActiveFocus()
        searchField.selectAll()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(10 * root.d)

        CalButton {
            Layout.fillWidth: true
            primary: true
            icon: "add"
            text: Translation.tr("New event")
            onClicked: CalendarState.openNewEvent(CalendarState.selectedDateKey, 9)
        }

        // Search input
        CalPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusButton
            color: CalendarStyle.formPlate

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(9 * root.d)
                anchors.rightMargin: Math.round(6 * root.d)
                spacing: Math.round(6 * root.d)

                Text {
                    visible: CalendarStyle.isAnsi
                    text: ">"
                    textFormat: Text.PlainText
                    color: CalendarStyle.accent
                    font.family: CalendarStyle.fontMono
                    font.pixelSize: CalendarStyle.typeMeta
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                MaterialSymbol {
                    visible: !CalendarStyle.isAnsi
                    text: "search"
                    iconSize: Math.round(16 * root.d)
                    color: CalendarStyle.muted
                }

                TextInput {
                    id: searchField
                    Layout.fillWidth: true
                    text: CalendarState.searchQuery
                    color: CalendarStyle.text
                    selectionColor: CalendarStyle.accentFill
                    selectedTextColor: CalendarStyle.inkOnAccentFill
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                    clip: true
                    onTextChanged: if (CalendarState.searchQuery !== text) CalendarState.searchQuery = text
                    onAccepted: {
                        CalendarState.flushSearch()
                        if (text.trim().length > 0) CalendarState.setView("agenda")
                    }

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: searchField.text.length === 0
                        text: Translation.tr("Search events...")
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeMeta
                    }
                }

                CalIconButton {
                    visible: CalendarState.searchQuery.length > 0
                    icon: "close"
                    size: 22
                    onClicked: CalendarState.searchQuery = ""
                }
            }
        }

        MiniMonthCalendar {
            Layout.fillWidth: true
        }

        NextEventBanner {
            Layout.fillWidth: true
        }

        // Calendars header
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Calendars")
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
                font.weight: CalendarStyle.weight(Font.DemiBold)
            }

            CalIconButton {
                icon: CalendarState.hideEmails ? "visibility_off" : "visibility"
                tooltip: CalendarState.hideEmails ? Translation.tr("Show emails") : Translation.tr("Hide emails")
                active: CalendarState.hideEmails
                size: 24
                onClicked: CalendarState.hideEmails = !CalendarState.hideEmails
            }

            CalIconButton {
                icon: "tune"
                tooltip: Translation.tr("Accounts")
                size: 24
                onClicked: CalendarState.accountsOpen = true
            }
        }

        // Scrollable collapsible calendars grouped by account / email
        AccountCalendarGroups {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Google / Accounts status footer
        MouseArea {
            id: acctFooter
            Layout.fillWidth: true
            implicitHeight: Math.round(44 * root.d)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: CalendarState.accountsOpen = true

            CalPlate {
                anchors.fill: parent
                radius: CalendarStyle.radiusTile
                color: acctFooter.containsMouse ? CalendarStyle.fillHover : CalendarStyle.fill

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * root.d)
                    anchors.rightMargin: Math.round(10 * root.d)
                    spacing: Math.round(8 * root.d)

                    Text {
                        visible: CalendarStyle.isAnsi
                        text: CalendarState.totalCloudAccounts > 0 ? "●" : "○"
                        textFormat: Text.PlainText
                        color: CalendarState.totalCloudAccounts > 0 ? CalendarStyle.success : CalendarStyle.accent
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeMeta
                        renderType: Text.NativeRendering
                    }

                    MaterialSymbol {
                        visible: !CalendarStyle.isAnsi
                        text: CalendarState.totalCloudAccounts > 0 ? "cloud_done" : "cloud_sync"
                        iconSize: Math.round(18 * root.d)
                        color: CalendarState.totalCloudAccounts > 0 ? CalendarStyle.success : CalendarStyle.accent
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: CalendarState.totalCloudAccounts > 1
                                ? Translation.tr("Online Accounts")
                                : (CalendarState.googleAccount.connected
                                    ? Translation.tr("Google Calendar")
                                    : (CalendarState.microsoftAccount.connected
                                        ? Translation.tr("Microsoft Outlook")
                                        : (CalendarState.goaCaldavAccounts.length > 0
                                            ? Translation.tr("Online Accounts")
                                            : Translation.tr("Sync & accounts"))))
                            color: CalendarStyle.text
                            font.family: CalendarStyle.fontLabel
                            font.pixelSize: CalendarStyle.typeMeta
                            font.weight: CalendarStyle.weight(Font.DemiBold)
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                const total = CalendarState.totalCloudAccounts
                                if (total > 1) return Translation.tr("%1 accounts connected").arg(total)
                                if (CalendarState.googleAccount.connected) return CalendarState.displayEmail(String(CalendarState.googleAccount.email || ""), Translation.tr("Connected"))
                                if (CalendarState.microsoftAccount.connected) return CalendarState.displayEmail(String(CalendarState.microsoftAccount.email || ""), Translation.tr("Connected"))
                                if (CalendarState.goaCaldavAccounts.length > 0) return CalendarState.displayEmail(String(CalendarState.goaCaldavAccounts[0].email || ""), Translation.tr("Connected"))
                                return Translation.tr("Google, Microsoft, CalDAV, ICS")
                            }
                            color: CalendarStyle.subtext
                            font.family: CalendarStyle.fontMain
                            font.pixelSize: CalendarStyle.typeCaption
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        visible: CalendarStyle.isAnsi
                        text: ">"
                        textFormat: Text.PlainText
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeMeta
                        renderType: Text.NativeRendering
                    }

                    MaterialSymbol {
                        visible: !CalendarStyle.isAnsi
                        text: "chevron_right"
                        iconSize: Math.round(16 * root.d)
                        color: CalendarStyle.muted
                    }
                }
            }
        }
    }
}
