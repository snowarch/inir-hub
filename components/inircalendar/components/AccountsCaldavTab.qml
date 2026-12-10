pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property var caldavCalendars: (CalendarState.calendars ?? []).filter(c => c.provider === "caldav")

    property string davName: ""
    property string davUrl: ""
    property string davUser: ""
    property string davPass: ""
    property string davColor: CalendarState.presetColors.length > 4 ? String(CalendarState.presetColors[4].hex) : ""

    spacing: Math.round(10 * root.d)

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: Translation.tr("Two-way CalDAV sync for Apple iCloud, Nextcloud, Fastmail, Radicale, Baikal, Zoho, or any standard CalDAV calendar collection.")
        color: CalendarStyle.subtext
        font.family: CalendarStyle.fontMain
        font.pixelSize: CalendarStyle.typeCaption
    }

    // Quick provider presets
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: [
                { label: "Apple iCloud", url: "https://caldav.icloud.com/", name: "iCloud" },
                { label: "Nextcloud", url: "https://cloud.example.com/remote.php/dav/calendars/USER/personal/", name: "Nextcloud" },
                { label: "Fastmail", url: "https://caldav.fastmail.com/dav/calendars/user/EMAIL/", name: "Fastmail" }
            ]
            delegate: CalButton {
                required property var modelData
                compact: true
                text: modelData.label
                onClicked: {
                    if (root.davName.trim().length === 0) root.davName = modelData.name
                    root.davUrl = modelData.url
                }
            }
        }
    }

    Repeater {
        model: root.caldavCalendars
        delegate: CalPlate {
            id: davRow
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: davCol.implicitHeight + Math.round(16 * root.d)
            radius: CalendarStyle.radiusTile
            color: CalendarStyle.fill

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(8 * root.d)
                spacing: Math.round(10 * root.d)

                Rectangle {
                    width: Math.round(12 * root.d)
                    height: width
                    radius: width / 2
                    color: CalendarStyle.resolveEventColor(davRow.modelData.color)
                }

                ColumnLayout {
                    id: davCol
                    Layout.fillWidth: true
                    spacing: Math.round(2 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: String(davRow.modelData.name || "")
                        color: CalendarStyle.text
                        font.family: CalendarStyle.fontMain
                        font.pixelSize: CalendarStyle.typeLabel
                        font.weight: CalendarStyle.weight(Font.DemiBold)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: String(davRow.modelData.error || "").length > 0
                            ? String(davRow.modelData.error)
                            : (String(davRow.modelData.username || "") + " · " + String(davRow.modelData.url || ""))
                        color: String(davRow.modelData.error || "").length > 0 ? CalendarStyle.danger : CalendarStyle.subtext
                        font.family: CalendarStyle.fontMono
                        font.pixelSize: CalendarStyle.typeCaption
                        elide: Text.ElideMiddle
                    }
                }

                CalIconButton {
                    icon: "delete"
                    danger: true
                    size: 28
                    onClicked: CalendarState.removeCaldavAccount(davRow.modelData.id)
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Math.round(8 * root.d)
        rowSpacing: Math.round(8 * root.d)

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusRow
            color: CalendarStyle.formPlate

            TextInput {
                id: nameIn
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.davName
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
                onTextChanged: root.davName = text

                StyledText {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: nameIn.text.length === 0
                    text: Translation.tr("Calendar name")
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                }
            }
        }

        CalPlate {
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusRow
            color: CalendarStyle.formPlate

            TextInput {
                id: userIn
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                verticalAlignment: TextInput.AlignVCenter
                text: root.davUser
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
                onTextChanged: root.davUser = text

                StyledText {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: userIn.text.length === 0
                    text: Translation.tr("Username or email")
                    color: CalendarStyle.muted
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeMeta
                }
            }
        }
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(34 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: urlIn
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            text: root.davUrl
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: root.davUrl = text

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: urlIn.text.length === 0
                text: Translation.tr("CalDAV calendar URL (https://...)")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMono
                font.pixelSize: CalendarStyle.typeCaption
            }
        }
    }

    CalPlate {
        Layout.fillWidth: true
        implicitHeight: Math.round(34 * root.d)
        radius: CalendarStyle.radiusRow
        color: CalendarStyle.formPlate

        TextInput {
            id: passIn
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.rightMargin: Math.round(10 * root.d)
            verticalAlignment: TextInput.AlignVCenter
            echoMode: TextInput.Password
            text: root.davPass
            color: CalendarStyle.text
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            clip: true
            onTextChanged: root.davPass = text

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: passIn.text.length === 0
                text: Translation.tr("App password (stored privately with 0600 permissions)")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeCaption
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.d)

        RowLayout {
            spacing: Math.round(6 * root.d)
            Repeater {
                model: CalendarState.presetColors
                delegate: MouseArea {
                    id: davSw
                    required property var modelData
                    implicitWidth: Math.round(20 * root.d)
                    implicitHeight: implicitWidth
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.davColor = String(modelData.hex)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: CalendarStyle.resolveEventColor(davSw.modelData.hex)
                        border.width: root.davColor === davSw.modelData.hex ? 2 : 0
                        border.color: CalendarStyle.text
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        CalButton {
            primary: true
            compact: true
            icon: "add"
            text: Translation.tr("Connect CalDAV")
            enabled: root.davName.trim().length > 0 && root.davUrl.trim().length > 0 && root.davUser.trim().length > 0 && root.davPass.length > 0 && !CalendarState.busyAction
            onClicked: {
                CalendarState.addCaldavAccount(root.davName.trim(), root.davUrl.trim(), root.davUser.trim(), root.davPass, root.davColor)
                root.davName = ""
                root.davUrl = ""
                root.davUser = ""
                root.davPass = ""
            }
        }
    }
}
