pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    signal openSubpage(string tabId)

    readonly property real d: CalendarStyle.density
    readonly property bool brokerGoogleReady: String(CalendarState.broker.url || "").length > 0 && Boolean(CalendarState.broker.googleReady)
    readonly property bool brokerMsReady: String(CalendarState.broker.url || "").length > 0 && Boolean(CalendarState.broker.microsoftReady)
    property bool expandBroker: false
    property string brokerInput: String(CalendarState.broker.url || "")

    readonly property var connectedRows: {
        const rows = []
        const g = CalendarState.googleAccounts ?? []
        for (let i = 0; i < g.length; i++) {
            const gFb = g.length > 1 ? (Translation.tr("Google Account") + " " + (i + 1)) : Translation.tr("Google Account")
            rows.push({
                provider: "google",
                icon: "calendar_month",
                title: CalendarState.displayEmail(String(g[i].email || ""), gFb),
                subtitle: Translation.tr("Google · Calendar & Tasks"),
                accountId: String(g[i].accountId || ""),
                path: String(g[i].path || "")
            })
        }
        const m = CalendarState.microsoftAccounts ?? []
        for (let j = 0; j < m.length; j++) {
            const mFb = m.length > 1 ? (Translation.tr("Microsoft Account") + " " + (j + 1)) : Translation.tr("Microsoft Account")
            rows.push({
                provider: "microsoft",
                icon: "mail",
                title: CalendarState.displayEmail(String(m[j].email || ""), mFb),
                subtitle: Translation.tr("Microsoft · Outlook & To Do"),
                accountId: String(m[j].accountId || ""),
                path: String(m[j].path || "")
            })
        }
        const gd = CalendarState.goaCaldavAccounts ?? []
        for (let x = 0; x < gd.length; x++) {
            const pt = String(gd[x].providerType || "webdav")
            const baseName = pt === "owncloud" ? Translation.tr("Nextcloud / ownCloud") : Translation.tr("WebDAV / CalDAV")
            rows.push({
                provider: pt,
                icon: pt === "owncloud" ? "cloud_done" : "dns",
                title: CalendarState.displayEmail(String(gd[x].email || ""), baseName),
                subtitle: pt === "owncloud" ? Translation.tr("Nextcloud / ownCloud · Auto-discovered") : Translation.tr("WebDAV / CalDAV · Auto-discovered"),
                accountId: String(gd[x].accountId || ""),
                path: String(gd[x].path || "")
            })
        }
        const cals = CalendarState.calendars ?? []
        for (let k = 0; k < cals.length; k++) {
            if (cals[k].provider === "caldav") {
                rows.push({
                    provider: "caldav",
                    icon: "dns",
                    title: String(cals[k].name || "CalDAV"),
                    subtitle: "CalDAV · " + String(cals[k].username || cals[k].url || ""),
                    accountId: String(cals[k].id || ""),
                    path: ""
                })
            }
        }
        return rows
    }

    readonly property var providerRows: [
        {
            id: "google",
            icon: "calendar_month",
            title: Translation.tr("Google"),
            subtitle: Translation.tr("Calendar, Tasks and 12 event colors"),
            badge: CalendarState.goaAvailable || root.brokerGoogleReady ? Translation.tr("1-click") : ""
        },
        {
            id: "microsoft",
            icon: "mail",
            title: Translation.tr("Microsoft 365 / Outlook"),
            subtitle: Translation.tr("Outlook.com, Hotmail, Live and Microsoft To Do"),
            badge: CalendarState.goaAvailable || root.brokerMsReady ? Translation.tr("1-click") : ""
        },
        {
            id: "owncloud",
            icon: "cloud_done",
            title: Translation.tr("Nextcloud / ownCloud"),
            subtitle: Translation.tr("Auto-discover all calendars via GNOME"),
            badge: CalendarState.goaAvailable ? Translation.tr("GNOME") : ""
        },
        {
            id: "webdav",
            icon: "dns",
            title: Translation.tr("WebDAV / CalDAV (iCloud, Fastmail)"),
            subtitle: Translation.tr("Two-way sync with Apple iCloud, Fastmail, Radicale or Baikal"),
            badge: CalendarState.goaAvailable ? Translation.tr("GNOME") : ""
        },
        {
            id: "ics",
            icon: "rss_feed",
            title: Translation.tr("Web Calendar (ICS / iCal)"),
            subtitle: Translation.tr("Subscribe to any public or secret iCal URL"),
            badge: ""
        }
    ]

    spacing: Math.round(14 * root.d)

    // Section 1: Connected Accounts (GNOME boxed list)
    ColumnLayout {
        visible: root.connectedRows.length > 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(4 * root.d)
            Layout.rightMargin: Math.round(2 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Connected Accounts")
                color: CalendarStyle.text
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.Bold)
            }

            CalButton {
                compact: true
                icon: "sync"
                spinIcon: CalendarState.syncing
                text: Translation.tr("Sync")
                onClicked: CalendarState.refreshAll()
            }
        }

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: connCol.implicitHeight
            radius: CalendarStyle.radiusCard
            color: CalendarStyle.fill
            clip: true

            ColumnLayout {
                id: connCol
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 0

                Repeater {
                    model: root.connectedRows
                    delegate: ColumnLayout {
                        id: cItem
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0

                        Rectangle {
                            visible: cItem.index > 0
                            Layout.fillWidth: true
                            Layout.leftMargin: Math.round(54 * root.d)
                            implicitHeight: 1
                            color: CalendarStyle.hairline
                            opacity: 0.55
                        }

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: Math.round(54 * root.d)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(12 * root.d)
                                anchors.rightMargin: Math.round(10 * root.d)
                                spacing: Math.round(12 * root.d)

                                CalSquircle {
                                    implicitWidth: Math.round(36 * root.d)
                                    implicitHeight: implicitWidth
                                    radius: CalendarStyle.radiusTile
                                    color: CalendarStyle.formPlate

                                    ProviderLogo {
                                        anchors.centerIn: parent
                                        provider: cItem.modelData.provider
                                        fallbackIcon: cItem.modelData.icon
                                        size: 22
                                    }

                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: Math.round(2 * root.d)
                                        width: Math.round(9 * root.d)
                                        height: width
                                        radius: width / 2
                                        color: CalendarStyle.success
                                        border.width: 1.5
                                        border.color: CalendarStyle.fill
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(1 * root.d)

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: cItem.modelData.title
                                        color: CalendarStyle.text
                                        font.family: CalendarStyle.fontMain
                                        font.pixelSize: CalendarStyle.typeLabel
                                        font.weight: CalendarStyle.weight(Font.DemiBold)
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: cItem.modelData.subtitle
                                        color: CalendarStyle.subtext
                                        font.family: CalendarStyle.fontMain
                                        font.pixelSize: CalendarStyle.typeCaption
                                        elide: Text.ElideRight
                                    }
                                }

                                CalIconButton {
                                    icon: "delete"
                                    tooltip: Translation.tr("Remove account")
                                    danger: true
                                    size: 28
                                    enabled: !CalendarState.syncing && !CalendarState.busyAction
                                    onClicked: {
                                        const p = cItem.modelData.provider
                                        if (p === "google") CalendarState.disconnectGoogleAccount(cItem.modelData.accountId, cItem.modelData.path)
                                        else if (p === "microsoft") CalendarState.disconnectMicrosoftAccount(cItem.modelData.accountId, cItem.modelData.path)
                                        else if (p === "owncloud" || p === "webdav") CalendarState.removeCaldavAccount(cItem.modelData.path || cItem.modelData.accountId)
                                        else if (p === "caldav") CalendarState.removeCaldavAccount(cItem.modelData.accountId)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Section 2: Connect an Account (GNOME Online Accounts style boxed list)
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(4 * root.d)
            spacing: Math.round(1 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Connect an Account")
                color: CalendarStyle.text
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.Bold)
            }

            StyledText {
                Layout.fillWidth: true
                text: CalendarState.syncing
                    ? Translation.tr("Waiting for sign-in in your browser...")
                    : Translation.tr("Choose a provider to sync your calendars and tasks")
                color: CalendarState.syncing ? CalendarStyle.accent : CalendarStyle.subtext
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeCaption
            }
        }

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: provCol.implicitHeight
            radius: CalendarStyle.radiusCard
            color: CalendarStyle.fill
            clip: true

            ColumnLayout {
                id: provCol
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 0

                Repeater {
                    model: root.providerRows
                    delegate: ColumnLayout {
                        id: pItem
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0

                        Rectangle {
                            visible: pItem.index > 0
                            Layout.fillWidth: true
                            Layout.leftMargin: Math.round(58 * root.d)
                            implicitHeight: 1
                            color: CalendarStyle.hairline
                            opacity: 0.55
                        }

                        MouseArea {
                            id: rowMouse
                            Layout.fillWidth: true
                            implicitHeight: Math.round(58 * root.d)
                            hoverEnabled: true
                            enabled: !CalendarState.syncing
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const pid = pItem.modelData.id
                                if (pid === "google") {
                                    if (CalendarState.goaAvailable) CalendarState.signInWithSystem("google")
                                    else if (root.brokerGoogleReady) CalendarState.connectGoogle("", "")
                                    else if (String(CalendarState.googleAccount.clientId || "").length > 0) CalendarState.connectGoogle(String(CalendarState.googleAccount.clientId), "")
                                    else root.openSubpage("google")
                                } else if (pid === "microsoft") {
                                    if (CalendarState.goaAvailable) CalendarState.signInWithSystem("microsoft")
                                    else if (root.brokerMsReady) CalendarState.connectMicrosoft("")
                                    else if (String(CalendarState.microsoftAccount.clientId || "").length > 0) CalendarState.connectMicrosoft(String(CalendarState.microsoftAccount.clientId))
                                    else root.openSubpage("microsoft")
                                } else if (pid === "owncloud") {
                                    if (CalendarState.goaAvailable) CalendarState.signInWithSystem("owncloud")
                                    else root.openSubpage("caldav")
                                } else if (pid === "webdav") {
                                    if (CalendarState.goaAvailable) CalendarState.signInWithSystem("webdav")
                                    else root.openSubpage("caldav")
                                } else {
                                    root.openSubpage(pid)
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: rowMouse.pressed
                                    ? CalendarStyle.fillActive
                                    : (rowMouse.containsMouse ? CalendarStyle.fillHover : "transparent")
                                Behavior on color {
                                    enabled: CalendarStyle.motionEnabled
                                    ColorAnimation { duration: CalendarStyle.feedbackDuration }
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(12 * root.d)
                                anchors.rightMargin: Math.round(12 * root.d)
                                spacing: Math.round(12 * root.d)

                                CalSquircle {
                                    implicitWidth: Math.round(38 * root.d)
                                    implicitHeight: implicitWidth
                                    radius: CalendarStyle.radiusTile
                                    color: CalendarStyle.formPlate

                                    ProviderLogo {
                                        anchors.centerIn: parent
                                        provider: pItem.modelData.id
                                        fallbackIcon: pItem.modelData.icon
                                        size: 24
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(1 * root.d)

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: pItem.modelData.title
                                        color: CalendarStyle.text
                                        font.family: CalendarStyle.fontMain
                                        font.pixelSize: CalendarStyle.typeLabel
                                        font.weight: CalendarStyle.weight(Font.DemiBold)
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: pItem.modelData.subtitle
                                        color: CalendarStyle.subtext
                                        font.family: CalendarStyle.fontMain
                                        font.pixelSize: CalendarStyle.typeCaption
                                        elide: Text.ElideRight
                                    }
                                }

                                CalSquircle {
                                    visible: String(pItem.modelData.badge || "").length > 0
                                    implicitWidth: bTxt.implicitWidth + Math.round(12 * root.d)
                                    implicitHeight: Math.round(20 * root.d)
                                    radius: Math.round(10 * root.d)
                                    color: CalendarStyle.tintFill(CalendarStyle.accent)

                                    StyledText {
                                        id: bTxt
                                        anchors.centerIn: parent
                                        text: pItem.modelData.badge
                                        color: CalendarStyle.accent
                                        font.family: CalendarStyle.fontLabel
                                        font.pixelSize: CalendarStyle.typeCaption
                                        font.weight: CalendarStyle.weight(Font.DemiBold)
                                    }
                                }

                                MaterialSymbol {
                                    text: "chevron_right"
                                    iconSize: Math.round(18 * root.d)
                                    color: CalendarStyle.muted
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Subtle footer: Advanced OAuth / Client ID options (for users without GOA or custom credentials)
    Flow {
        Layout.fillWidth: true
        Layout.leftMargin: Math.round(2 * root.d)
        spacing: Math.round(6 * root.d)

        CalButton {
            compact: true
            icon: "dns"
            text: Translation.tr("Manual CalDAV")
            onClicked: root.openSubpage("caldav")
        }

        CalButton {
            compact: true
            icon: "key"
            text: Translation.tr("Google OAuth")
            onClicked: root.openSubpage("google")
        }

        CalButton {
            compact: true
            icon: "key"
            text: Translation.tr("Microsoft OAuth")
            onClicked: root.openSubpage("microsoft")
        }

        CalButton {
            visible: !CalendarState.goaAvailable
            compact: true
            icon: root.expandBroker ? "expand_less" : "bolt"
            text: Translation.tr("OAuth Broker")
            onClicked: root.expandBroker = !root.expandBroker
        }
    }

    // Optional OAuth Broker field (only when expanded without GOA)
    CalPlate {
        visible: !CalendarState.goaAvailable && root.expandBroker
        Layout.fillWidth: true
        implicitHeight: bRow.implicitHeight + Math.round(16 * root.d)
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.fill

        RowLayout {
            id: bRow
            anchors.fill: parent
            anchors.margins: Math.round(8 * root.d)
            spacing: Math.round(6 * root.d)

            CalPlate {
                Layout.fillWidth: true
                implicitHeight: Math.round(32 * root.d)
                radius: CalendarStyle.radiusRow
                color: CalendarStyle.formPlate
                TextInput {
                    id: bUrlIn
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(8 * root.d)
                    anchors.rightMargin: Math.round(8 * root.d)
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    text: root.brokerInput
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMono
                    font.pixelSize: CalendarStyle.typeCaption
                    clip: true
                    onTextChanged: root.brokerInput = text
                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: bUrlIn.text.length === 0
                        text: "https://inircalendar-oauth-broker.you.workers.dev"
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                    }
                }
            }

            CalButton {
                primary: true
                compact: true
                text: Translation.tr("Save")
                enabled: !CalendarState.busyAction
                onClicked: CalendarState.saveBrokerUrl(root.brokerInput)
            }
        }
    }
}
