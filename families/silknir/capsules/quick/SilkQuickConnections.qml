pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.services
import qs.modules.silknir.core

// Connections & Energy section for SiLKNiR Quick Panel.
// Wi-Fi + Bluetooth expandable lists are mounted strictly via lazy Loaders (zero cost collapsed).
Rectangle {
    id: root

    property bool wifiExpanded: false
    property bool btExpanded: false

    readonly property string wifiLabel: {
        if (Network.ethernet) return Translation.tr("Ethernet")
        if (Network.wifiEnabled && (Network.networkName ?? "").length > 0)
            return Network.networkName + " · " + Math.round(Number(Network.networkStrength ?? 0)) + "%"
        return Network.wifiEnabled ? Translation.tr("Ready") : Translation.tr("Off")
    }

    readonly property string btLabel: {
        if (!BluetoothStatus.available) return Translation.tr("Unavailable")
        if (!BluetoothStatus.enabled) return Translation.tr("Off")
        const summary = BluetoothStatus.connected ? BluetoothStatus.activeDeviceSummary(true) : ""
        return summary.length > 0 ? summary : Translation.tr("On")
    }

    implicitHeight: secCol.implicitHeight + 16
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: SilkStyle.colorThread

    ColumnLayout {
        id: secCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        Text {
            text: Translation.tr("CONNECTIONS & ENERGY")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            font.letterSpacing: 1.0
            color: SilkStyle.colorAmber
        }

        // Wi-Fi row
        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: Network.ethernet ? "lan" : (Network.wifiEnabled ? "wifi" : "wifi_off")
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeLabel
                color: (Network.ethernet || Network.wifiEnabled) ? SilkStyle.colorMoss : SilkStyle.colorMute
            }

            Text {
                Layout.fillWidth: true
                text: Translation.tr("Wi-Fi") + ": " + root.wifiLabel
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            SilkQuickButton {
                visible: Network.wifiDevice
                label: Network.wifiEnabled ? Translation.tr("On") : Translation.tr("Off")
                active: Network.wifiEnabled
                activeAccent: SilkStyle.colorMoss
                onTriggered: Network.toggleWifi()
            }

            SilkQuickButton {
                visible: Network.wifiDevice && Network.wifiEnabled
                iconName: Network.wifiScanning ? "sync" : "refresh"
                onTriggered: {
                    root.wifiExpanded = true
                    Network.rescanWifi()
                }
            }

            SilkQuickButton {
                visible: Network.wifiDevice && Network.wifiEnabled
                iconName: root.wifiExpanded ? "expand_less" : "expand_more"
                active: root.wifiExpanded
                onTriggered: {
                    root.wifiExpanded = !root.wifiExpanded
                    if (root.wifiExpanded && (Network.wifiNetworks?.length ?? 0) === 0)
                        Network.rescanWifi()
                }
            }
        }

        // Lazy Wi-Fi network list
        Loader {
            Layout.fillWidth: true
            active: root.wifiExpanded && Network.wifiEnabled
            visible: active
            sourceComponent: ColumnLayout {
                spacing: 4

                Repeater {
                    model: (Network.wifiNetworks ?? []).slice(0, 6)

                    delegate: SilkQuickListRow {
                        id: apRow
                        required property var modelData
                        readonly property bool isActive: Boolean(apRow.modelData?.active)

                        Layout.fillWidth: true
                        iconName: apRow.isActive ? "check_circle" : "wifi"
                        label: String(apRow.modelData?.ssid ?? "")
                        trailingText: Math.round(Number(apRow.modelData?.strength ?? 0)) + "%"
                        active: apRow.isActive
                        activeAccent: SilkStyle.colorMoss
                        onTriggered: {
                            if (apRow.isActive) Network.disconnectWifiNetwork()
                            else if (apRow.modelData) Network.connectToWifiNetwork(apRow.modelData)
                        }
                    }
                }

                Text {
                    visible: (Network.wifiNetworks?.length ?? 0) === 0
                    text: Network.wifiScanning ? Translation.tr("Scanning...") : Translation.tr("No networks found")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }
        }

        // Bluetooth row
        RowLayout {
            visible: BluetoothStatus.available
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: BluetoothStatus.activeIcon
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeLabel
                color: BluetoothStatus.enabled ? SilkStyle.colorSilk : SilkStyle.colorMute
            }

            Text {
                Layout.fillWidth: true
                text: Translation.tr("Bluetooth") + ": " + root.btLabel
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            SilkQuickButton {
                label: BluetoothStatus.enabled ? Translation.tr("On") : Translation.tr("Off")
                active: BluetoothStatus.enabled
                activeAccent: SilkStyle.colorAmber
                interactive: Bluetooth.defaultAdapter !== null
                onTriggered: {
                    if (Bluetooth.defaultAdapter)
                        Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
                }
            }

            SilkQuickButton {
                visible: BluetoothStatus.enabled
                iconName: root.btExpanded ? "expand_less" : "expand_more"
                active: root.btExpanded
                onTriggered: root.btExpanded = !root.btExpanded
            }
        }

        // Lazy Bluetooth paired/connected devices list
        Loader {
            Layout.fillWidth: true
            active: root.btExpanded && BluetoothStatus.enabled
            visible: active
            sourceComponent: ColumnLayout {
                spacing: 4
                readonly property var pairedDevices: Array.from(Bluetooth.defaultAdapter?.devices?.values ?? [])
                    .filter(d => d && (d.paired || d.connected))
                    .slice(0, 6)

                Repeater {
                    model: parent.pairedDevices

                    delegate: SilkQuickListRow {
                        id: btRow
                        required property var modelData
                        readonly property bool isConn: Boolean(btRow.modelData?.connected)

                        Layout.fillWidth: true
                        iconName: btRow.isConn ? "bluetooth_connected" : "bluetooth"
                        label: String(btRow.modelData?.name || Translation.tr("Device"))
                        trailingText: btRow.modelData?.batteryAvailable
                            ? (Math.round(Number(btRow.modelData.battery) * 100) + "%")
                            : (btRow.isConn ? Translation.tr("Conn") : Translation.tr("Pair"))
                        active: btRow.isConn
                        activeAccent: SilkStyle.colorAmber
                        onTriggered: {
                            if (btRow.modelData)
                                btRow.modelData.connected = !btRow.modelData.connected
                        }
                    }
                }

                Text {
                    visible: parent.pairedDevices.length === 0
                    text: Translation.tr("No paired devices")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }
        }

        // Energy profiles (guarded by PowerProfilePersistence.available)
        RowLayout {
            visible: PowerProfilePersistence.available
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "bolt"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeMeta
                color: SilkStyle.colorAmber
            }

            SilkQuickButton {
                Layout.fillWidth: true
                label: Translation.tr("Saver")
                active: PowerProfilePersistence.available && PowerProfiles.profile === PowerProfile.PowerSaver
                activeAccent: SilkStyle.colorMoss
                onTriggered: PowerProfiles.profile = PowerProfile.PowerSaver
            }

            SilkQuickButton {
                Layout.fillWidth: true
                label: Translation.tr("Balanced")
                active: PowerProfilePersistence.available && PowerProfiles.profile === PowerProfile.Balanced
                activeAccent: SilkStyle.colorAmber
                onTriggered: PowerProfiles.profile = PowerProfile.Balanced
            }

            SilkQuickButton {
                Layout.fillWidth: true
                visible: PowerProfilePersistence.available && PowerProfiles.hasPerformanceProfile
                label: Translation.tr("Performance")
                active: PowerProfilePersistence.available && PowerProfiles.profile === PowerProfile.Performance
                activeAccent: SilkStyle.colorCrimson
                onTriggered: PowerProfiles.profile = PowerProfile.Performance
            }
        }
    }
}
