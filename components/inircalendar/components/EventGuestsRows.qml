pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

// Guests (invite by email) and event time zone rows for the event editor.
ColumnLayout {
    id: root

    property bool writable: true
    property bool showGuests: true
    property bool showTimeZone: true
    property var guests: []
    property string timeZone: ""
    property string guestError: ""

    signal guestsEdited(var list)
    signal timeZoneEdited(string name)

    readonly property real d: CalendarStyle.density
    readonly property var zonePresets: [
        { name: "", label: Translation.tr("Local") },
        { name: "UTC", label: "UTC" },
        { name: "America/Mexico_City", label: "Mexico City" },
        { name: "America/New_York", label: "New York" },
        { name: "America/Los_Angeles", label: "Los Angeles" },
        { name: "Europe/Madrid", label: "Madrid" },
        { name: "Europe/London", label: "London" },
        { name: "Asia/Tokyo", label: "Tokyo" }
    ]
    readonly property var emailRx: /^[^@\s]+@[^@\s]+\.[^@\s]+$/

    spacing: Math.round(10 * root.d)

    function addGuest(raw: string): void {
        const parts = String(raw || "").split(/[\s,;]+/).filter(s => s.length > 0)
        if (parts.length === 0) return
        const next = (root.guests ?? []).slice()
        let bad = ""
        for (let i = 0; i < parts.length; i++) {
            const em = parts[i]
            if (!root.emailRx.test(em)) { bad = em; continue }
            if (!next.some(g => String(g.email).toLowerCase() === em.toLowerCase())) {
                next.push({ email: em, name: "", status: "needsAction" })
            }
        }
        root.guestError = bad.length > 0 ? Translation.tr("Not a valid email: %1").arg(bad) : ""
        root.guestsEdited(next)
        if (bad.length === 0) guestInput.text = ""
    }

    function removeGuest(email: string): void {
        root.guestsEdited((root.guests ?? []).filter(g => String(g.email) !== email))
    }

    function commitPending(): bool {
        if (guestInput.text.trim().length > 0) root.addGuest(guestInput.text)
        return root.guestError.length === 0
    }

    // Guests
    ColumnLayout {
        visible: root.showGuests && root.writable
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * root.d)

            MaterialSymbol { text: "group_add"; iconSize: Math.round(18 * root.d); color: CalendarStyle.subtext }

            CalPlate {
                Layout.fillWidth: true
                implicitHeight: Math.round(34 * root.d)
                radius: CalendarStyle.radiusRow
                color: CalendarStyle.formPlate

                TextInput {
                    id: guestInput
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(9 * root.d)
                    anchors.rightMargin: Math.round(9 * root.d)
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                    clip: true
                    onAccepted: root.addGuest(text)

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: guestInput.text.length === 0
                        text: Translation.tr("Add guests (email, press Enter)")
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeMeta
                    }
                }
            }

            CalIconButton {
                icon: "add"
                tooltip: Translation.tr("Add guest")
                size: 30
                enabled: guestInput.text.trim().length > 0
                onClicked: root.addGuest(guestInput.text)
            }
        }

        StyledText {
            visible: root.guestError.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(28 * root.d)
            text: root.guestError
            color: CalendarStyle.danger
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeCaption
        }

        Flow {
            visible: (root.guests ?? []).length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(28 * root.d)
            spacing: Math.round(5 * root.d)

            Repeater {
                model: root.guests ?? []
                delegate: CalSquircle {
                    id: chip
                    required property var modelData
                    readonly property string st: String(modelData.status || "needsAction")
                    implicitWidth: chipRow.implicitWidth + Math.round(12 * root.d)
                    implicitHeight: Math.round(26 * root.d)
                    radius: Math.round(13 * root.d)
                    color: CalendarStyle.fill

                    RowLayout {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: Math.round(4 * root.d)

                        MaterialSymbol {
                            text: chip.st === "accepted" ? "check_circle" : (chip.st === "declined" ? "cancel" : (chip.st === "tentative" ? "help" : "schedule"))
                            iconSize: Math.round(13 * root.d)
                            color: chip.st === "accepted" ? CalendarStyle.success : (chip.st === "declined" ? CalendarStyle.danger : CalendarStyle.muted)
                        }
                        StyledText {
                            text: String(chip.modelData.name || chip.modelData.email)
                            color: CalendarStyle.text
                            font.family: CalendarStyle.fontMain
                            font.pixelSize: CalendarStyle.typeCaption
                        }
                        MouseArea {
                            implicitWidth: Math.round(14 * root.d)
                            implicitHeight: Math.round(14 * root.d)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.removeGuest(String(chip.modelData.email))
                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: "close"
                                iconSize: Math.round(12 * root.d)
                                color: CalendarStyle.subtext
                            }
                        }
                    }
                }
            }
        }
    }

    // Time zone
    ColumnLayout {
        visible: root.showTimeZone && root.writable
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * root.d)

            MaterialSymbol { Layout.alignment: Qt.AlignTop; Layout.topMargin: Math.round(5 * root.d); text: "public"; iconSize: Math.round(18 * root.d); color: CalendarStyle.subtext }

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: root.zonePresets
                    delegate: CalButton {
                        required property var modelData
                        compact: true
                        active: root.timeZone === modelData.name
                        text: modelData.label
                        onClicked: root.timeZoneEdited(modelData.name)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(28 * root.d)
            spacing: Math.round(8 * root.d)

            CalPlate {
                Layout.fillWidth: true
                implicitHeight: Math.round(30 * root.d)
                radius: CalendarStyle.radiusRow
                color: CalendarStyle.formPlate

                TextInput {
                    id: zoneInput
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(9 * root.d)
                    anchors.rightMargin: Math.round(9 * root.d)
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    text: root.timeZone
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMono
                    font.pixelSize: CalendarStyle.typeCaption
                    clip: true
                    onTextEdited: root.timeZoneEdited(text.trim())

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: zoneInput.text.length === 0
                        text: Translation.tr("Local time, or an IANA zone like America/Bogota")
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeCaption
                    }
                }
            }
        }

        StyledText {
            visible: root.timeZone.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(28 * root.d)
            wrapMode: Text.Wrap
            text: Translation.tr("The times above are entered in %1.").arg(root.timeZone)
            color: CalendarStyle.subtext
            font.family: CalendarStyle.fontMain
            font.pixelSize: CalendarStyle.typeCaption
        }
    }
}
