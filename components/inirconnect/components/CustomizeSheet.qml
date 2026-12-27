pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    readonly property real d: ConnectStyle.density
    readonly property bool shown: AndroidState.customizeOpen

    Layout.fillWidth: true
    implicitHeight: root.shown ? sheetPlate.implicitHeight : 0
    opacity: root.shown ? 1.0 : 0.0
    visible: implicitHeight > 0
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: ConnectStyle.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ConnectStyle.morphCurve
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: ConnectStyle.revealDuration
            easing.type: Easing.OutCubic
        }
    }

    component ToggleChip: ConnectPlate {
        id: chip
        required property string icon
        required property string label
        required property bool active
        property bool chipEnabled: true
        signal toggled()

        implicitWidth: chipRow.implicitWidth + Math.round(16 * root.d)
        implicitHeight: Math.round(28 * root.d)
        radius: ConnectStyle.isNihil ? Math.round(implicitHeight / 2) : ConnectStyle.radiusRow
        lit: chip.active
        opacity: chip.chipEnabled ? 1.0 : 0.45
        color: chip.active
            ? ((ConnectStyle.isNihil || ConnectStyle.isAnsi) ? ConnectStyle.accentFill : ConnectStyle.tintFill(ConnectStyle.accent))
            : (chipMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.formPlate)
        Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

        readonly property color fg: chip.active
            ? ((ConnectStyle.isNihil || ConnectStyle.isAnsi) ? ConnectStyle.inkOnAccentFill : ConnectStyle.accent)
            : ConnectStyle.subtext

        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: Math.round(5 * root.d)

            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.icon
                iconSize: Math.round(14 * root.d)
                fill: chip.active ? 1 : 0
                color: chip.fg
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.label
                color: chip.active ? chip.fg : ConnectStyle.text
                font.family: ConnectStyle.fontMain
                font.pixelSize: ConnectStyle.typeCaption
                font.weight: ConnectStyle.weight(chip.active ? Font.DemiBold : Font.Medium)
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            enabled: chip.chipEnabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.toggled()
        }
    }

    ConnectPlate {
        id: sheetPlate
        width: parent.width
        height: root.implicitHeight
        implicitHeight: col.implicitHeight + Math.round(24 * root.d)
        radius: ConnectStyle.radiusCard
        color: ConnectStyle.fill
        clip: true

        ColumnLayout {
            id: col
            width: parent.width - Math.round(24 * root.d)
            x: Math.round(12 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(10 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Translation.tr("Customize layout")
                    color: ConnectStyle.text
                    font.family: ConnectStyle.fontTitle
                    font.pixelSize: ConnectStyle.typeLabel
                    font.weight: ConnectStyle.weight(Font.Bold)
                }

                ConnectButton {
                    text: Translation.tr("Reset")
                    onClicked: AndroidState.resetCustomization()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                StyledText {
                    text: Translation.tr("MODULES")
                    color: ConnectStyle.subtext
                    font.family: ConnectStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    font.weight: ConnectStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    ToggleChip {
                        icon: "phone_android"
                        label: Translation.tr("Phone & mirror")
                        active: AndroidState.showMirror
                        onToggled: AndroidState.showMirror = !AndroidState.showMirror
                    }

                    ToggleChip {
                        icon: "smart_button"
                        label: Translation.tr("Navigation bar")
                        active: AndroidState.showNavButtons
                        chipEnabled: AndroidState.showMirror
                        onToggled: AndroidState.showNavButtons = !AndroidState.showNavButtons
                    }

                    ToggleChip {
                        icon: "monitoring"
                        label: Translation.tr("Device status")
                        active: AndroidState.showStatus
                        onToggled: AndroidState.showStatus = !AndroidState.showStatus
                    }

                    ToggleChip {
                        icon: "music_note"
                        label: Translation.tr("Media controls")
                        active: AndroidState.mediaVisible
                        onToggled: AndroidState.mediaVisible = !AndroidState.mediaVisible
                    }

                    ToggleChip {
                        icon: "bolt"
                        label: Translation.tr("Quick actions")
                        active: AndroidState.showQuickActions
                        onToggled: AndroidState.showQuickActions = !AndroidState.showQuickActions
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                StyledText {
                    text: Translation.tr("MIRROR & WINDOW")
                    color: ConnectStyle.subtext
                    font.family: ConnectStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    font.weight: ConnectStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    ToggleChip {
                        icon: "screenshot_monitor"
                        label: Translation.tr("Mirror inside panel")
                        active: AndroidState.mirrorInPanel
                        onToggled: AndroidState.mirrorInPanel = !AndroidState.mirrorInPanel
                    }

                    ToggleChip {
                        icon: "picture_in_picture_alt"
                        label: Translation.tr("Floating mirror")
                        active: AndroidState.mirrorFloating
                        onToggled: AndroidState.mirrorFloating = !AndroidState.mirrorFloating
                    }

                    ToggleChip {
                        icon: "open_in_new"
                        label: Translation.tr("Floating panel by default")
                        active: AndroidState.windowed
                        onToggled: AndroidState.windowed = !AndroidState.windowed
                    }
                }
            }

            ColumnLayout {
                visible: AndroidState.showQuickActions
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("ACTION BUTTONS & SIZE")
                        color: ConnectStyle.subtext
                        font.family: ConnectStyle.fontLabel
                        font.pixelSize: Math.max(9, Math.round(10 * root.d))
                        font.weight: ConnectStyle.weight(Font.Bold)
                        font.letterSpacing: 0.7
                    }

                    StyledText {
                        text: Translation.tr("All:")
                        color: ConnectStyle.muted
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    }

                    Row {
                        spacing: Math.round(3 * root.d)

                        Repeater {
                            model: [25, 50, 75, 100]

                            delegate: ConnectPlate {
                                id: allPill
                                required property int modelData
                                implicitWidth: allTxt.implicitWidth + Math.round(10 * root.d)
                                implicitHeight: Math.round(20 * root.d)
                                radius: ConnectStyle.isNihil ? Math.round(implicitHeight / 2) : ConnectStyle.radiusRow
                                color: allMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.formPlate
                                Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

                                StyledText {
                                    id: allTxt
                                    anchors.centerIn: parent
                                    text: `${allPill.modelData}%`
                                    color: ConnectStyle.subtext
                                    font.family: ConnectStyle.fontNumbers
                                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                                    font.weight: ConnectStyle.weight(Font.DemiBold)
                                }

                                MouseArea {
                                    id: allMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AndroidState.setAllActionSizes(allPill.modelData)
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    id: actionsList
                    Layout.fillWidth: true
                    spacing: Math.round(4 * root.d)

                    readonly property var actionMeta: ({
                        mirror: { icon: "cast", label: Translation.tr("Screen mirror") },
                        notifications: { icon: "notifications", label: Translation.tr("Notifications") },
                        sms: { icon: "sms", label: Translation.tr("Messages (SMS)") },
                        ping: { icon: "send_to_mobile", label: Translation.tr("Send alert") },
                        share: { icon: "upload_file", label: Translation.tr("Send file") },
                        files: { icon: "folder_open", label: Translation.tr("Browse files") },
                        ring: { icon: "notifications_active", label: Translation.tr("Ring phone") },
                        clipboard: { icon: "content_paste_go", label: Translation.tr("Clipboard") },
                        screenshot: { icon: "screenshot", label: Translation.tr("Screenshot") },
                        record: { icon: "fiber_manual_record", label: Translation.tr("Record screen") },
                        keepAwake: { icon: "visibility", label: Translation.tr("Keep awake") },
                        screenOff: { icon: "visibility_off", label: Translation.tr("Screen off") },
                        muteCall: { icon: "phone_disabled", label: Translation.tr("Mute call") },
                        kdeApp: { icon: "phonelink_setup", label: Translation.tr("KDE Connect") }
                    })

                    Repeater {
                        model: AndroidState.orderedActionIds

                        delegate: ConnectPlate {
                            id: actRow
                            required property string modelData
                            required property int index
                            readonly property var meta: actionsList.actionMeta[actRow.modelData] ?? ({ icon: "circle", label: actRow.modelData })
                            readonly property bool isVisible: !(AndroidState.hiddenActions ?? []).includes(actRow.modelData)
                            readonly property var sizesRef: AndroidState.actionSizes
                            readonly property int curSize: {
                                void actRow.sizesRef
                                return AndroidState.actionSize(actRow.modelData)
                            }
                            readonly property bool canUp: actRow.index > 0
                            readonly property bool canDown: actRow.index < AndroidState.orderedActionIds.length - 1

                            Layout.fillWidth: true
                            implicitHeight: Math.round(32 * root.d)
                            radius: ConnectStyle.radiusRow
                            color: ConnectStyle.formPlate

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(6 * root.d)
                                anchors.rightMargin: Math.round(6 * root.d)
                                spacing: Math.round(4 * root.d)

                                Row {
                                    spacing: Math.round(2 * root.d)

                                    ConnectPlate {
                                        implicitWidth: Math.round(20 * root.d)
                                        implicitHeight: Math.round(22 * root.d)
                                        radius: ConnectStyle.isAnsi ? 0 : (ConnectStyle.isNihil ? Math.round(implicitHeight / 2) : Math.round(5 * root.d))
                                        opacity: actRow.canUp ? 1.0 : 0.25
                                        color: upMouse.containsMouse && actRow.canUp ? ConnectStyle.fillHover : "transparent"

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: "keyboard_arrow_up"
                                            iconSize: Math.round(15 * root.d)
                                            color: ConnectStyle.subtext
                                        }

                                        MouseArea {
                                            id: upMouse
                                            anchors.fill: parent
                                            enabled: actRow.canUp
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: AndroidState.moveAction(actRow.modelData, -1)
                                        }
                                    }

                                    ConnectPlate {
                                        implicitWidth: Math.round(20 * root.d)
                                        implicitHeight: Math.round(22 * root.d)
                                        radius: ConnectStyle.isAnsi ? 0 : (ConnectStyle.isNihil ? Math.round(implicitHeight / 2) : Math.round(5 * root.d))
                                        opacity: actRow.canDown ? 1.0 : 0.25
                                        color: downMouse.containsMouse && actRow.canDown ? ConnectStyle.fillHover : "transparent"

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: "keyboard_arrow_down"
                                            iconSize: Math.round(15 * root.d)
                                            color: ConnectStyle.subtext
                                        }

                                        MouseArea {
                                            id: downMouse
                                            anchors.fill: parent
                                            enabled: actRow.canDown
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: AndroidState.moveAction(actRow.modelData, 1)
                                        }
                                    }
                                }

                                MouseArea {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: AndroidState.toggleAction(actRow.modelData)

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: Math.round(6 * root.d)
                                        opacity: actRow.isVisible ? 1.0 : 0.45

                                        MaterialSymbol {
                                            text: actRow.isVisible ? "visibility" : "visibility_off"
                                            iconSize: Math.round(14 * root.d)
                                            color: actRow.isVisible ? ConnectStyle.accent : ConnectStyle.muted
                                        }

                                        MaterialSymbol {
                                            text: actRow.meta.icon
                                            iconSize: Math.round(14 * root.d)
                                            color: ConnectStyle.text
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: actRow.meta.label
                                            color: ConnectStyle.text
                                            font.family: ConnectStyle.fontMain
                                            font.pixelSize: ConnectStyle.typeCaption
                                            font.weight: ConnectStyle.weight(actRow.isVisible ? Font.Medium : Font.Normal)
                                        }
                                    }
                                }

                                Row {
                                    spacing: Math.round(3 * root.d)
                                    opacity: actRow.isVisible ? 1.0 : 0.35

                                    Repeater {
                                        model: [25, 50, 75, 100]

                                        delegate: ConnectPlate {
                                            id: szBtn
                                            required property int modelData
                                            readonly property bool picked: actRow.curSize === szBtn.modelData
                                            implicitWidth: Math.round(28 * root.d)
                                            implicitHeight: Math.round(22 * root.d)
                                            radius: ConnectStyle.isAnsi ? 0 : (ConnectStyle.isNihil ? Math.round(implicitHeight / 2) : Math.round(6 * root.d))
                                            lit: szBtn.picked
                                            color: szBtn.picked
                                                ? ConnectStyle.accentFill
                                                : (szMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.fillQuiet)
                                            Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

                                            StyledText {
                                                anchors.centerIn: parent
                                                text: `${szBtn.modelData}`
                                                color: szBtn.picked ? ConnectStyle.inkOnAccentFill : ConnectStyle.subtext
                                                font.family: ConnectStyle.fontNumbers
                                                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                                                font.weight: ConnectStyle.weight(szBtn.picked ? Font.Bold : Font.Medium)
                                            }

                                            MouseArea {
                                                id: szMouse
                                                anchors.fill: parent
                                                enabled: actRow.isVisible
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AndroidState.setActionSize(actRow.modelData, szBtn.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                StyledText {
                    text: Translation.tr("HEADER BUTTONS")
                    color: ConnectStyle.subtext
                    font.family: ConnectStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    font.weight: ConnectStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Math.round(5 * root.d)

                    Repeater {
                        model: [
                            { id: "mirror", icon: "cast", label: Translation.tr("Screen mirror") },
                            { id: "notifications", icon: "notifications", label: Translation.tr("Notifications") },
                            { id: "media", icon: "music_note", label: Translation.tr("Media controls") },
                            { id: "wireless", icon: "wifi", label: Translation.tr("Wireless pairing") },
                            { id: "unlock", icon: "lock_open", label: Translation.tr("Wake and unlock") },
                            { id: "layout", icon: "view_column", label: Translation.tr("Layout") },
                            { id: "windowed", icon: "open_in_new", label: Translation.tr("Window mode") },
                            { id: "pin", icon: "keep", label: Translation.tr("Keep open") },
                            { id: "refresh", icon: "refresh", label: Translation.tr("Refresh devices") }
                        ]

                        delegate: ToggleChip {
                            required property var modelData
                            icon: modelData.icon
                            label: modelData.label
                            active: AndroidState.isHeaderButtonVisible(modelData.id)
                            onToggled: AndroidState.toggleHeaderButton(modelData.id)
                        }
                    }
                }
            }
        }
    }
}
