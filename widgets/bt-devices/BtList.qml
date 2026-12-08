pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Paired devices in iRiS's grammar, connected first and then the one used last. A row says what is happening to its
// device in words (connecting, which try, not responding, where the sound is, the battery); a click connects or
// disconnects, and BtState does the trying again and the moving of the sound.
ColumnLayout {
    id: root

    readonly property real d: IrisStyle.density
    property real rowRadius: IrisStyle.radiusTile
    // At most this many rows; the rest stay in the system's pairing tool.
    property int limit: 6
    // A device the face already leads with (the headset you wear) is left out, so it never shows twice.
    property var skip: null
    readonly property var devices: BtState.devices.filter(device => device !== root.skip).slice(0, root.limit)
    spacing: Math.round(2 * root.d)

    IrisText {
        visible: !BluetoothStatus.enabled
        Layout.fillWidth: true
        Layout.margins: Math.round(10 * root.d)
        text: Translation.tr("Bluetooth is off")
        role: IrisText.Meta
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
            implicitHeight: Math.round((row.failed ? 58 : 46) * root.d)
            buttonRadius: root.rowRadius
            Accessible.name: String(row.modelData.name ?? "") + ", " + row.status
            onClicked: BtState.toggle(row.modelData)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                spacing: Math.round(12 * root.d)
                MaterialSymbol {
                    text: BluetoothStatus.iconForDevice(row.modelData)
                    iconSize: Math.round(19 * root.d)
                    color: row.failed ? IrisStyle.danger : row.on ? IrisStyle.accent : IrisStyle.text
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IrisText {
                        Layout.fillWidth: true
                        text: row.modelData.name ?? row.modelData.address
                        elide: Text.ElideRight
                        color: row.on ? IrisStyle.accent : IrisStyle.text
                    }
                    IrisText {
                        Layout.fillWidth: true
                        text: row.status
                        role: IrisText.Meta
                        color: row.failed ? IrisStyle.danger : row.on || row.connecting ? IrisStyle.text : IrisStyle.textSecondary
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
                IrisText {
                    visible: row.on && row.level >= 0
                    text: row.level + " %"
                    color: row.level <= 20 ? IrisStyle.danger : IrisStyle.text
                    font.weight: IrisStyle.weight(Font.DemiBold)
                }
                MaterialSymbol {
                    visible: row.connecting
                    text: "progress_activity"
                    iconSize: Math.round(18 * root.d)
                    color: IrisStyle.text
                    RotationAnimation on rotation { running: row.connecting; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                }
                IrisText {
                    visible: row.failed
                    text: Translation.tr("Retry")
                    font.weight: IrisStyle.weight(Font.Bold)
                }
            }
        }
    }
}
