pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: ConnectStyle.density
    property string hoveredLabel: ""
    spacing: Math.round(6 * root.d)
    implicitHeight: headerRow.implicitHeight + flow.implicitHeight + spacing

    readonly property var actionMap: ({
        mirror: { id: "mirror", icon: AndroidState.mirrorRunning ? "cast_connected" : "cast", label: AndroidState.mirrorRunning ? Translation.tr("Stop mirror") : Translation.tr("Screen mirror"), active: AndroidState.mirrorRunning, act: () => AndroidState.openScrcpyWindow() },
        notifications: { id: "notifications", icon: "notifications", label: Translation.tr("Notifications"), active: AndroidState.notificationsOpen, act: () => AndroidState.toggleSheet("notifications") },
        sms: { id: "sms", icon: "sms", label: Translation.tr("Messages (SMS)"), active: false, act: () => AndroidState.openSmsApp() },
        ping: { id: "ping", icon: "send_to_mobile", label: Translation.tr("Send alert"), active: false, act: () => AndroidState.pingDevice() },
        share: { id: "share", icon: "upload_file", label: Translation.tr("Send file"), active: AndroidState.shareOpen, act: () => AndroidState.shareFile() },
        files: { id: "files", icon: "folder_open", label: Translation.tr("Browse files"), active: false, act: () => AndroidState.browseFiles() },
        ring: { id: "ring", icon: "notifications_active", label: Translation.tr("Ring phone"), active: false, act: () => AndroidState.findPhone() },
        clipboard: { id: "clipboard", icon: "content_paste_go", label: Translation.tr("Clipboard"), active: false, act: () => AndroidState.sendClipboard() },
        screenshot: { id: "screenshot", icon: "screenshot", label: Translation.tr("Screenshot"), active: false, act: () => AndroidState.takeScreenshot() },
        record: { id: "record", icon: "fiber_manual_record", label: AndroidState.recording ? Translation.tr("Stop") : Translation.tr("Record screen"), active: AndroidState.recording, act: () => AndroidState.toggleRecording() },
        keepAwake: { id: "keepAwake", icon: "visibility", label: Translation.tr("Keep awake"), active: AndroidState.keepAwake, act: () => AndroidState.toggleKeepAwake() },
        screenOff: { id: "screenOff", icon: "visibility_off", label: Translation.tr("Screen off"), active: false, act: () => AndroidState.turnScreenOff() },
        muteCall: { id: "muteCall", icon: "phone_disabled", label: Translation.tr("Mute call"), active: AndroidState.incomingCall, act: () => AndroidState.muteIncomingCall() },
        kdeApp: { id: "kdeApp", icon: "phonelink_setup", label: Translation.tr("KDE Connect"), active: false, act: () => AndroidState.openKdeConnectApp() }
    })

    readonly property var visibleActions: AndroidState.orderedActionIds
        .filter(id => !(AndroidState.hiddenActions ?? []).includes(id) && root.actionMap[id])
        .map(id => root.actionMap[id])

    RowLayout {
        id: headerRow
        Layout.fillWidth: true

        StyledText {
            id: titleText
            Layout.fillWidth: true
            text: Translation.tr("QUICK ACTIONS")
            color: ConnectStyle.subtext
            font.family: ConnectStyle.fontLabel
            font.pixelSize: Math.max(9, Math.round(10 * root.d))
            font.weight: ConnectStyle.weight(Font.Bold)
            font.letterSpacing: 0.8
        }

        StyledText {
            visible: root.hoveredLabel.length > 0 || AndroidState.customizeOpen
            text: root.hoveredLabel.length > 0 ? root.hoveredLabel : Translation.tr("Tap tile to resize")
            color: ConnectStyle.accent
            font.family: ConnectStyle.fontMain
            font.pixelSize: Math.max(9, Math.round(10 * root.d))
            font.weight: ConnectStyle.weight(Font.DemiBold)
        }
    }

    Flow {
        id: flow
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        readonly property int gap: Math.round(6 * root.d)
        readonly property int unit: flow.width > 0 ? Math.max(Math.round(36 * root.d), Math.floor((flow.width - 3 * flow.gap) / 4)) : Math.round(76 * root.d)

        Repeater {
            model: root.visibleActions

            delegate: Item {
                id: tile
                required property var modelData
                readonly property var sizeMap: AndroidState.actionSizes
                readonly property int pct: {
                    void tile.sizeMap
                    return AndroidState.actionSize(tile.modelData.id)
                }
                readonly property int span: tile.pct === 25 ? 1 : tile.pct === 75 ? 3 : tile.pct === 100 ? 4 : 2
                readonly property bool iconOnly: tile.span === 1
                readonly property int targetWidth: flow.unit * tile.span + flow.gap * (tile.span - 1)

                width: tile.targetWidth
                height: Math.round(38 * root.d)

                Behavior on width {
                    enabled: ConnectStyle.motionEnabled && flow.width > 0
                    NumberAnimation {
                        duration: ConnectStyle.morphDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: ConnectStyle.morphCurve
                    }
                }

                property real lit: tile.modelData.active ? 1 : 0
                Behavior on lit { NumberAnimation { duration: ConnectStyle.revealDuration; easing.type: Easing.OutCubic } }

                readonly property color fg: ColorUtils.mix(ConnectStyle.inkOnAccentFill, ConnectStyle.text, tile.lit)

                ConnectPlate {
                    anchors.fill: parent
                    radius: ConnectStyle.radiusTile
                    lit: tile.modelData.active
                    color: ColorUtils.mix(
                        ConnectStyle.accentFill,
                        tileMouse.containsMouse ? ConnectStyle.fillHover : ConnectStyle.formPlate,
                        tile.lit
                    )
                    scale: tileMouse.pressed ? ConnectStyle.pressScale(0.97) : 1.0
                    Behavior on scale { NumberAnimation { duration: ConnectStyle.feedbackDuration; easing.type: ConnectStyle.feedbackEasing } }
                    Behavior on color { ColorAnimation { duration: ConnectStyle.feedbackDuration } }

                    MaterialSymbol {
                        visible: tile.iconOnly
                        anchors.centerIn: parent
                        text: tile.modelData.icon
                        iconSize: Math.round(18 * root.d)
                        fill: tile.modelData.active ? 1 : 0
                        color: tile.fg
                    }

                    RowLayout {
                        visible: !tile.iconOnly
                        anchors.fill: parent
                        anchors.leftMargin: Math.round((tile.span >= 3 ? 12 : 10) * root.d)
                        anchors.rightMargin: Math.round((tile.span >= 3 ? 12 : 10) * root.d)
                        spacing: Math.round(7 * root.d)

                        MaterialSymbol {
                            text: tile.modelData.icon
                            iconSize: Math.round((tile.span === 4 ? 17 : 15) * root.d)
                            fill: tile.modelData.active ? 1 : 0
                            color: tile.fg
                        }

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: tile.modelData.label
                            color: tile.fg
                            font.family: ConnectStyle.fontMain
                            font.pixelSize: tile.span === 4 ? ConnectStyle.typeMeta : ConnectStyle.typeCaption
                            font.weight: ConnectStyle.weight(tile.span === 4 ? Font.DemiBold : Font.Medium)
                        }

                        MaterialSymbol {
                            visible: tile.span === 4 && !AndroidState.customizeOpen
                            text: "chevron_right"
                            iconSize: Math.round(15 * root.d)
                            color: tile.modelData.active ? ConnectStyle.inkOnAccentFill : ConnectStyle.muted
                        }
                    }

                    Rectangle {
                        visible: AndroidState.customizeOpen
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: Math.round(3 * root.d)
                        anchors.rightMargin: Math.round(4 * root.d)
                        width: sizeTag.implicitWidth + Math.round(6 * root.d)
                        height: Math.round(14 * root.d)
                        radius: ConnectStyle.pillRadius(height)
                        color: ConnectStyle.accentFill

                        StyledText {
                            id: sizeTag
                            anchors.centerIn: parent
                            text: `${tile.pct}%`
                            color: ConnectStyle.inkOnAccentFill
                            font.family: ConnectStyle.fontNumbers
                            font.pixelSize: Math.max(8, Math.round(8.5 * root.d))
                            font.weight: ConnectStyle.weight(Font.Bold)
                        }
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (tile.iconOnly) root.hoveredLabel = tile.modelData.label
                    onExited: if (root.hoveredLabel === tile.modelData.label) root.hoveredLabel = ""
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton || AndroidState.customizeOpen) {
                            AndroidState.cycleActionSize(tile.modelData.id)
                            return
                        }
                        tile.modelData.act()
                    }
                }
            }
        }
    }
}
