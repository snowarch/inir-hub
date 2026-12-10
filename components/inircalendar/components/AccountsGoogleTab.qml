pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    signal openIcsTab()

    readonly property real d: CalendarStyle.density
    property string gClientId: String(CalendarState.googleAccount.clientId || "")
    property string gClientSecret: ""
    property string localHint: ""

    spacing: Math.round(10 * root.d)

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: gStatusRow.implicitHeight + Math.round(20 * root.d)
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.fill

        RowLayout {
            id: gStatusRow
            anchors.fill: parent
            anchors.margins: Math.round(10 * root.d)
            spacing: Math.round(10 * root.d)

            MaterialSymbol {
                text: CalendarState.googleAccount.connected ? "cloud_done" : "cloud_off"
                iconSize: Math.round(24 * root.d)
                color: CalendarState.googleAccount.connected ? CalendarStyle.success : CalendarStyle.muted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(2 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: CalendarState.googleAccount.connected
                        ? CalendarState.displayEmail(String(CalendarState.googleAccount.email || ""), Translation.tr("Connected to Google Calendar"))
                        : Translation.tr("Google Calendar not connected")
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeLabel
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                }

                StyledText {
                    Layout.fillWidth: true
                    text: CalendarState.googleAccount.connected
                        ? (CalendarState.googleAccount.lastSync
                            ? Translation.tr("Last sync: %1").arg(CalendarState.googleAccount.lastSync)
                            : Translation.tr("Two-way sync enabled"))
                        : Translation.tr("Sign in with your own OAuth2 Desktop Client ID for two-way sync")
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeCaption
                    wrapMode: Text.Wrap
                }
            }

            CalButton {
                visible: CalendarState.googleAccount.connected
                compact: true
                icon: "sync"
                spinIcon: CalendarState.syncing
                text: Translation.tr("Sync")
                onClicked: CalendarState.refreshAll()
            }

            CalButton {
                visible: CalendarState.googleAccount.connected
                compact: true
                danger: true
                text: Translation.tr("Disconnect all")
                onClicked: CalendarState.disconnectGoogle()
            }
        }
    }

    AccountListStrip {
        Layout.fillWidth: true
        accounts: CalendarState.googleAccounts
        provider: "google"
    }

    StyledText {
        visible: String(CalendarState.googleAccount.error || "").length > 0
        Layout.fillWidth: true
        text: String(CalendarState.googleAccount.error || "")
        color: CalendarStyle.danger
        font.family: CalendarStyle.fontMain
        font.pixelSize: CalendarStyle.typeCaption
        wrapMode: Text.Wrap
    }

    StyledText {
        text: Translation.tr("OAuth2 Client ID (Desktop app)")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontLabel
        font.pixelSize: CalendarStyle.typeCaption
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(36 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: cidInput
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            text: root.gClientId
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: {
                root.gClientId = text
                if (text.trim().length > 0) root.localHint = ""
            }

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: cidInput.text.length === 0
                text: "1234567890-xxxx.apps.googleusercontent.com"
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMono
                font.pixelSize: CalendarStyle.typeCaption
            }
        }
    }

    StyledText {
        text: Translation.tr("OAuth2 Client Secret (if required by Google Desktop client)")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontLabel
        font.pixelSize: CalendarStyle.typeCaption
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(36 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: csecInput
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            echoMode: TextInput.Password
            text: root.gClientSecret
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: root.gClientSecret = text

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: csecInput.text.length === 0
                text: CalendarState.googleAccount.hasClientSecret
                    ? Translation.tr("Saved privately on disk (leave blank to keep)")
                    : Translation.tr("GOCSPX-... (optional)")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeCaption
            }
        }
    }

    StyledText {
        visible: root.localHint.length > 0
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: root.localHint
        color: CalendarStyle.warning
        font.family: CalendarStyle.fontMain
        font.pixelSize: CalendarStyle.typeCaption
    }

    Flow {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        CalButton {
            text: Translation.tr("Save credentials")
            icon: "save"
            enabled: root.gClientId.trim().length > 0 && !CalendarState.busyAction
            onClicked: CalendarState.saveGoogleCredentials(root.gClientId.trim(), root.gClientSecret.trim())
        }

        CalButton {
            primary: true
            icon: "login"
            text: CalendarState.syncing ? Translation.tr("Waiting for browser...") : Translation.tr("Sign in with Google")
            enabled: !CalendarState.syncing
            onClicked: {
                if (root.gClientId.trim().length > 0) {
                    root.localHint = ""
                    CalendarState.connectGoogle(root.gClientId.trim(), root.gClientSecret.trim())
                    return
                }
                if (CalendarState.goaAvailable) {
                    root.localHint = ""
                    CalendarState.signInWithSystem("google")
                    return
                }
                root.localHint = Translation.tr("Paste your personal Google OAuth2 Client ID first (click Open Google Cloud Console below), or use a quick secret iCal link in ICS Feeds.")
                cidInput.forceActiveFocus()
            }
        }
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: guideCol.implicitHeight + Math.round(18 * root.d)
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.fill

        ColumnLayout {
            id: guideCol
            anchors.fill: parent
            anchors.margins: Math.round(9 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                text: Translation.tr("How to get a free personal Client ID:")
                color: CalendarStyle.text
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.DemiBold)
            }

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeCaption
                text: Translation.tr("1. Open Google Cloud Console and enable the Google Calendar API.\n2. Under OAuth consent screen, add your Google email as a Test User.\n3. Under Credentials, create an OAuth Client ID of type Desktop App.\n4. Paste the Client ID and Client Secret above, then click Sign in with Google. Tokens stay private in ~/.local/state/inir/ with 0600 permissions.")
            }

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                CalButton {
                    compact: true
                    icon: "open_in_new"
                    text: Translation.tr("Open Google Cloud Console")
                    onClicked: Qt.openUrlExternally("https://console.cloud.google.com/apis/credentials")
                }

                CalButton {
                    compact: true
                    icon: "rss_feed"
                    text: Translation.tr("Quick read-only via Google iCal link")
                    onClicked: {
                        Qt.openUrlExternally("https://calendar.google.com/calendar/u/0/r/settings")
                        root.openIcsTab()
                    }
                }
            }
        }
    }
}
