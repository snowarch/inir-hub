pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    property string msClientId: String(CalendarState.microsoftAccount.clientId || "")
    property string localHint: ""

    spacing: Math.round(10 * root.d)

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: msRow.implicitHeight + Math.round(20 * root.d)
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.fill

        RowLayout {
            id: msRow
            anchors.fill: parent
            anchors.margins: Math.round(10 * root.d)
            spacing: Math.round(10 * root.d)

            MaterialSymbol {
                text: CalendarState.microsoftAccount.connected ? "cloud_done" : "cloud_off"
                iconSize: Math.round(24 * root.d)
                color: CalendarState.microsoftAccount.connected ? CalendarStyle.success : CalendarStyle.muted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(2 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: CalendarState.microsoftAccount.connected
                        ? CalendarState.displayEmail(String(CalendarState.microsoftAccount.email || ""), Translation.tr("Connected to Microsoft Outlook"))
                        : Translation.tr("Microsoft Outlook / 365 not connected")
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontTitle
                    font.pixelSize: CalendarStyle.typeLabel
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                }

                StyledText {
                    Layout.fillWidth: true
                    text: CalendarState.microsoftAccount.connected
                        ? (CalendarState.microsoftAccount.lastSync
                            ? Translation.tr("Last sync: %1").arg(CalendarState.microsoftAccount.lastSync)
                            : Translation.tr("Two-way sync enabled"))
                        : Translation.tr("Works with Outlook.com, Hotmail, Live and Microsoft 365 via Microsoft Graph (OAuth2 + PKCE, no client secret needed)")
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeCaption
                    wrapMode: Text.Wrap
                }
            }

            CalButton {
                visible: CalendarState.microsoftAccount.connected
                compact: true
                icon: "sync"
                spinIcon: CalendarState.syncing
                text: Translation.tr("Sync")
                onClicked: CalendarState.refreshAll()
            }

            CalButton {
                visible: CalendarState.microsoftAccount.connected
                compact: true
                danger: true
                text: Translation.tr("Disconnect all")
                onClicked: CalendarState.disconnectMicrosoft()
            }
        }
    }

    AccountListStrip {
        Layout.fillWidth: true
        accounts: CalendarState.microsoftAccounts
        provider: "microsoft"
    }

    StyledText {
        visible: String(CalendarState.microsoftAccount.error || "").length > 0
        Layout.fillWidth: true
        text: String(CalendarState.microsoftAccount.error || "")
        color: CalendarStyle.danger
        font.family: CalendarStyle.fontMain
        font.pixelSize: CalendarStyle.typeCaption
        wrapMode: Text.Wrap
    }

    StyledText {
        text: Translation.tr("Application (Client) ID (Microsoft Entra / Azure)")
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
            id: msCidInput
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            text: root.msClientId
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: {
                root.msClientId = text
                if (text.trim().length > 0) root.localHint = ""
            }

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: msCidInput.text.length === 0
                text: "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMono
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
            enabled: root.msClientId.trim().length > 0 && !CalendarState.busyAction
            onClicked: CalendarState.saveMicrosoftCredentials(root.msClientId.trim())
        }

        CalButton {
            primary: true
            icon: "login"
            text: CalendarState.syncing ? Translation.tr("Waiting for browser...") : Translation.tr("Sign in with Microsoft")
            enabled: !CalendarState.syncing
            onClicked: {
                if (root.msClientId.trim().length > 0) {
                    root.localHint = ""
                    CalendarState.connectMicrosoft(root.msClientId.trim())
                    return
                }
                if (CalendarState.goaAvailable) {
                    root.localHint = ""
                    CalendarState.signInWithSystem("microsoft")
                    return
                }
                root.localHint = Translation.tr("Paste your Microsoft Application (Client) ID first (click Open Azure Portal below).")
                msCidInput.forceActiveFocus()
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
                text: Translation.tr("How to set up Microsoft Outlook / 365:")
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
                text: Translation.tr("1. Open Azure Portal -> App registrations -> New registration.\n2. Choose Personal Microsoft accounts (and org accounts if needed).\n3. Under Redirect URI, select Public client/native and set http://localhost.\n4. Copy the Application (Client) ID above and click Sign in with Microsoft.")
            }

            CalButton {
                compact: true
                icon: "open_in_new"
                text: Translation.tr("Open Azure Portal")
                onClicked: Qt.openUrlExternally("https://portal.azure.com/#view/Microsoft_AAD_RegisteredApps/ApplicationsListBlade")
            }
        }
    }
}
