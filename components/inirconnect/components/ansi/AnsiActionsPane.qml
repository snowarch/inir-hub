pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "../../state"

// ANSi quick actions pane: ControlsPane-style [x] / [ ] / > rows in the user's 4-column bento grid.
AnsiFrame {
    id: root

    readonly property real d: ConnectStyle.density
    property string hoveredLabel: ""

    title: Translation.tr("QUICK ACTIONS")
    status: root.hoveredLabel.length > 0
        ? ConnectStyle.say(root.hoveredLabel)
        : (AndroidState.customizeOpen ? ConnectStyle.say(Translation.tr("Tap tile to resize")) : "")
    padX: 10
    padY: 4

    readonly property var actionMap: ({
        mirror: { id: "mirror", toggle: true, label: AndroidState.mirrorRunning ? Translation.tr("Stop mirror") : Translation.tr("Screen mirror"), active: AndroidState.mirrorRunning, act: () => AndroidState.openScrcpyWindow() },
        notifications: { id: "notifications", toggle: true, label: Translation.tr("Notifications"), active: AndroidState.notificationsOpen, act: () => AndroidState.toggleSheet("notifications") },
        sms: { id: "sms", toggle: false, label: Translation.tr("Messages (SMS)"), active: false, act: () => AndroidState.openSmsApp() },
        ping: { id: "ping", toggle: false, label: Translation.tr("Send alert"), active: false, act: () => AndroidState.pingDevice() },
        share: { id: "share", toggle: true, label: Translation.tr("Send file"), active: AndroidState.shareOpen, act: () => AndroidState.shareFile() },
        files: { id: "files", toggle: false, label: Translation.tr("Browse files"), active: false, act: () => AndroidState.browseFiles() },
        ring: { id: "ring", toggle: false, label: Translation.tr("Ring phone"), active: false, act: () => AndroidState.findPhone() },
        clipboard: { id: "clipboard", toggle: false, label: Translation.tr("Clipboard"), active: false, act: () => AndroidState.sendClipboard() },
        screenshot: { id: "screenshot", toggle: false, label: Translation.tr("Screenshot"), active: false, act: () => AndroidState.takeScreenshot() },
        record: { id: "record", toggle: true, label: AndroidState.recording ? Translation.tr("Stop") : Translation.tr("Record screen"), active: AndroidState.recording, act: () => AndroidState.toggleRecording() },
        keepAwake: { id: "keepAwake", toggle: true, label: Translation.tr("Keep awake"), active: AndroidState.keepAwake, act: () => AndroidState.toggleKeepAwake() },
        screenOff: { id: "screenOff", toggle: false, label: Translation.tr("Screen off"), active: false, act: () => AndroidState.turnScreenOff() },
        muteCall: { id: "muteCall", toggle: true, label: Translation.tr("Mute call"), active: AndroidState.incomingCall, act: () => AndroidState.muteIncomingCall() },
        kdeApp: { id: "kdeApp", toggle: false, label: Translation.tr("KDE Connect"), active: false, act: () => AndroidState.openKdeConnectApp() }
    })

    readonly property var visibleActions: AndroidState.orderedActionIds
        .filter(id => !(AndroidState.hiddenActions ?? []).includes(id) && root.actionMap[id])
        .map(id => root.actionMap[id])

    Flow {
        id: flow
        width: parent.width
        spacing: 4

        readonly property int gap: 4
        readonly property int unit: flow.width > 0
            ? Math.max(40, Math.floor((flow.width - 3 * flow.gap) / 4))
            : 76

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
                readonly property bool isOn: Boolean(tile.modelData.active)
                readonly property bool isToggle: Boolean(tile.modelData.toggle)
                readonly property string lead: tile.isToggle ? (tile.isOn ? "[x]" : "[ ]") : " > "
                readonly property string shortLabel: ConnectStyle.say(tile.modelData.label)

                width: flow.unit * tile.span + flow.gap * (tile.span - 1)
                height: Math.max(24, Math.round(ConnectStyle.typeCaption * 2.0))

                Rectangle {
                    anchors.fill: parent
                    color: tile.isOn
                        ? ConnectStyle.accentFill
                        : (tileMouse.containsMouse ? ConnectStyle.fillHover : "transparent")
                    border.width: tileMouse.containsMouse || tile.isOn || AndroidState.customizeOpen ? 1 : 0
                    border.color: tile.isOn ? ConnectStyle.accent : ConnectStyle.border
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    spacing: 5

                    Text {
                        visible: tile.span > 1
                        text: tile.lead
                        textFormat: Text.PlainText
                        color: tile.isOn ? ConnectStyle.inkOnAccentFill : ConnectStyle.accent
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        font.weight: tile.isOn ? Font.Bold : Font.Normal
                        renderType: Text.NativeRendering
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: tile.span === 1 ? Text.AlignHCenter : Text.AlignLeft
                        elide: Text.ElideRight
                        text: tile.span === 1 ? `[${tile.shortLabel.slice(0, 4)}]` : tile.shortLabel
                        textFormat: Text.PlainText
                        color: tile.isOn
                            ? ConnectStyle.inkOnAccentFill
                            : (tileMouse.containsMouse ? ConnectStyle.text : ConnectStyle.subtext)
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: ConnectStyle.typeCaption
                        font.weight: tile.isOn ? Font.Bold : Font.Normal
                        renderType: Text.NativeRendering
                    }

                    Text {
                        visible: AndroidState.customizeOpen
                        text: `${tile.pct}%`
                        textFormat: Text.PlainText
                        color: tile.isOn ? ConnectStyle.inkOnAccentFill : ConnectStyle.accent
                        font.family: ConnectStyle.fontMono
                        font.pixelSize: Math.max(9, ConnectStyle.typeCaption - 1)
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (tile.span === 1) root.hoveredLabel = tile.modelData.label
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
