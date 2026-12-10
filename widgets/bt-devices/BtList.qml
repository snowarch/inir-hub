pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Paired devices in iRiS's grammar, connected first and then the one used last. A device at rest is just its name;
// a row says more only while something happens to it (connecting, not responding, connected). Hovering a row names
// what a click will do; BtState does the trying again and the moving of the sound.
ColumnLayout {
    id: root

    readonly property real d: IrisStyle.density
    property real rowRadius: IrisStyle.radiusTile
    // At most this many rows; the rest stay in the system's pairing tool.
    property int limit: 6
    // A device the face already leads with (the headset you wear) is left out, so it never shows twice.
    property var skip: null
    readonly property var devices: BtState.devices.filter(device => device !== root.skip).slice(0, root.limit)
    readonly property int ease: IrisStyle.duration(200)
    spacing: Math.round(2 * root.d)

    // Off is a state with a way out, not a dead line of text.
    RowLayout {
        visible: !BluetoothStatus.enabled
        Layout.fillWidth: true
        Layout.margins: Math.round(8 * root.d)
        spacing: Math.round(12 * root.d)
        MaterialSymbol {
            text: "bluetooth_disabled"
            iconSize: Math.round(24 * root.d)
            color: IrisStyle.textSecondary
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            IrisText {
                Layout.fillWidth: true
                text: Translation.tr("Bluetooth is off")
                font.weight: IrisStyle.weight(Font.DemiBold)
            }
            IrisText {
                Layout.fillWidth: true
                visible: BtState.paired.length > 0
                role: IrisText.Meta
                color: IrisStyle.textSecondary
                text: Translation.tr("Your %1 devices stay paired").arg(BtState.paired.length)
                elide: Text.ElideRight
            }
        }
        IrisButton {
            emphasized: true
            text: Translation.tr("Turn on")
            onClicked: BtState.turnOn()
        }
    }
    IrisText {
        visible: BluetoothStatus.enabled && root.devices.length === 0 && !root.skip
        Layout.fillWidth: true
        Layout.margins: Math.round(10 * root.d)
        text: Translation.tr("No paired devices")
        role: IrisText.Meta
    }

    Repeater {
        model: BluetoothStatus.enabled ? root.devices : []
        IrisButton {
            id: row
            required property BluetoothDevice modelData
            readonly property var job: BtState.job(row.modelData)
            readonly property bool connecting: row.job?.phase === "connecting"
            readonly property bool failed: row.job?.phase === "failed"
            readonly property bool on: row.modelData.connected
            readonly property int level: BtState.battery(row.modelData)
            readonly property string status: BtState.status(row.modelData)
            Layout.fillWidth: true
            quiet: !(row.connecting || row.failed)
            implicitHeight: Math.round((row.failed ? 58 : row.status.length > 0 ? 50 : 42) * root.d)
            Behavior on implicitHeight { NumberAnimation { duration: root.ease; easing.type: Easing.OutCubic } }
            buttonRadius: root.rowRadius
            clip: true
            Accessible.name: [String(row.modelData.name ?? ""), row.status].filter(part => part.length > 0).join(", ")
            onClicked: BtState.toggle(row.modelData)

            // A failure nudges the row once, so the eye finds it; it never keeps moving.
            onFailedChanged: if (row.failed && IrisStyle.motionEnabled) nudge.restart()
            SequentialAnimation {
                id: nudge
                NumberAnimation { target: shift; property: "x"; to: 3; duration: 50 }
                NumberAnimation { target: shift; property: "x"; to: -3; duration: 70 }
                NumberAnimation { target: shift; property: "x"; to: 2; duration: 60 }
                NumberAnimation { target: shift; property: "x"; to: 0; duration: 60 }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(12 * root.d)
                spacing: Math.round(12 * root.d)
                transform: Translate { id: shift }
                MaterialSymbol {
                    text: BluetoothStatus.iconForDevice(row.modelData)
                    iconSize: Math.round(19 * root.d)
                    color: row.failed ? IrisStyle.danger : row.on ? IrisStyle.accent : IrisStyle.text
                    Behavior on color { ColorAnimation { duration: root.ease } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IrisText {
                        Layout.fillWidth: true
                        text: row.modelData.name ?? row.modelData.address
                        elide: Text.ElideRight
                        color: row.on ? IrisStyle.accent : IrisStyle.text
                        Behavior on color { ColorAnimation { duration: root.ease } }
                    }
                    IrisText {
                        visible: row.status.length > 0
                        Layout.fillWidth: true
                        text: row.status
                        role: IrisText.Meta
                        color: row.failed ? IrisStyle.danger : IrisStyle.textSecondary
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
                IrisText {
                    visible: row.on && row.level >= 0 && !row.hovered
                    text: row.level + " %"
                    color: row.level <= 20 ? IrisStyle.danger : IrisStyle.text
                    font.weight: IrisStyle.weight(Font.DemiBold)
                }
                // What a click will do, named while the pointer is on the row.
                IrisText {
                    readonly property bool shown: row.hovered && !row.connecting && !row.failed
                    visible: opacity > 0
                    opacity: shown ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: root.ease } }
                    text: row.on ? Translation.tr("Disconnect") : Translation.tr("Connect")
                    role: IrisText.Meta
                    font.weight: IrisStyle.weight(Font.Bold)
                }
                IrisText {
                    visible: row.failed
                    text: Translation.tr("Retry")
                    font.weight: IrisStyle.weight(Font.Bold)
                }
            }

            // While it connects, a thin bar runs along the bottom of the row.
            Rectangle {
                visible: row.connecting
                y: row.height - height
                height: Math.max(2, Math.round(2 * root.d))
                width: Math.round(row.width * 0.36)
                radius: height / 2
                color: IrisStyle.text
                NumberAnimation on x {
                    running: row.connecting && IrisStyle.motionEnabled
                    loops: Animation.Infinite
                    from: -row.width * 0.36
                    to: row.width
                    duration: 1100
                    easing.type: Easing.InOutQuad
                }
            }
        }
    }
}
