pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.services
import qs.modules.arawato.style

Rectangle {
    id: root
    property bool showConnections: true
    property bool showEnergy: true
    property bool wifiExpanded: false
    property bool btExpanded: false

    visible: root.showConnections || (root.showEnergy && PowerProfilePersistence.available)
    implicitHeight: visible ? (connCol.implicitHeight + 14) : 0
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.dim

    ColumnLayout {
        id: connCol
        anchors.fill: parent
        anchors.margins: 7
        spacing: 6

        Text {
            text: "┤ " + Translation.tr("CONNECTIONS & ENERGY") + " ├"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
            font.bold: true
        }

        RowLayout {
            visible: root.showConnections
            Layout.fillWidth: true
            spacing: 5
            Text {
                Layout.fillWidth: true
                text: Network.ethernet ? "Wi-Fi: ETHERNET" : (Network.wifiEnabled ? ("Wi-Fi: " + (Network.networkName || "READY")) : "Wi-Fi: OFF")
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                elide: Text.ElideRight
            }
            MainMenuBtn { visible: Network.wifiDevice; label: Network.wifiEnabled ? "[ON]" : "[OFF]"; active: Network.wifiEnabled; onClicked: Network.toggleWifi() }
            MainMenuBtn { visible: Network.wifiDevice && Network.wifiEnabled; label: Network.wifiScanning ? "[...]" : "[SCAN]"; onClicked: { root.wifiExpanded = true; Network.rescanWifi() } }
            MainMenuBtn {
                visible: Network.wifiDevice && Network.wifiEnabled
                label: root.wifiExpanded ? "[▲]" : "[▼]"
                active: root.wifiExpanded
                onClicked: {
                    root.wifiExpanded = !root.wifiExpanded
                    if (root.wifiExpanded && Network.wifiNetworks.length === 0) Network.rescanWifi()
                }
            }
        }

        ColumnLayout {
            visible: root.showConnections && root.wifiExpanded && Network.wifiEnabled
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: Network.wifiNetworks.slice(0, 5)
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: apMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                    border.width: 1
                    border.color: modelData?.active ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6
                        Text { Layout.fillWidth: true; text: (modelData?.active ? "▸ " : "  ") + (modelData?.ssid ?? ""); color: modelData?.active ? ArawatoStyle.crimson : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
                        Text { text: (modelData?.strength ?? 0) + "%"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    }
                    MouseArea {
                        id: apMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData?.active) Network.disconnectWifiNetwork()
                            else if (modelData) Network.connectToWifiNetwork(modelData)
                        }
                    }
                }
            }
        }

        RowLayout {
            visible: root.showConnections && BluetoothStatus.available
            Layout.fillWidth: true
            spacing: 5
            Text {
                Layout.fillWidth: true
                text: !BluetoothStatus.enabled ? "Bluetooth: OFF" : (BluetoothStatus.connected ? ("Bluetooth: " + BluetoothStatus.activeDeviceSummary(true)) : "Bluetooth: ON")
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                elide: Text.ElideRight
            }
            MainMenuBtn { label: BluetoothStatus.enabled ? "[ON]" : "[OFF]"; active: BluetoothStatus.enabled; onClicked: { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled } }
            MainMenuBtn { visible: BluetoothStatus.enabled; label: root.btExpanded ? "[▲]" : "[▼]"; active: root.btExpanded; onClicked: root.btExpanded = !root.btExpanded }
        }

        ColumnLayout {
            visible: root.showConnections && root.btExpanded && BluetoothStatus.enabled
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: Array.from(Bluetooth.defaultAdapter?.devices?.values ?? []).filter(d => d.paired || d.connected).slice(0, 5)
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 20
                    color: btMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
                    border.width: 1
                    border.color: modelData?.connected ? ArawatoStyle.crimson : ArawatoStyle.dim
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6
                        Text { Layout.fillWidth: true; text: (modelData?.connected ? "▸ " : "  ") + (modelData?.name || "DEVICE"); color: modelData?.connected ? ArawatoStyle.crimson : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; elide: Text.ElideRight }
                        Text { text: modelData?.connected ? "[CONN]" : "[PAIR]"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                    }
                    MouseArea { id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (modelData) modelData.connected = !modelData.connected } }
                }
            }
        }

        RowLayout {
            visible: root.showEnergy && PowerProfilePersistence.available
            Layout.fillWidth: true
            spacing: 4
            Text { Layout.fillWidth: true; text: Translation.tr("Energy Profile:"); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
            MainMenuBtn { label: Translation.tr("[SAVER]"); active: PowerProfiles.profile === PowerProfile.PowerSaver; onClicked: PowerProfiles.profile = PowerProfile.PowerSaver }
            MainMenuBtn { label: Translation.tr("[BAL]"); active: PowerProfiles.profile === PowerProfile.Balanced; onClicked: PowerProfiles.profile = PowerProfile.Balanced }
            MainMenuBtn { visible: PowerProfiles.hasPerformanceProfile; label: Translation.tr("[PERF]"); active: PowerProfiles.profile === PowerProfile.Performance; onClicked: PowerProfiles.profile = PowerProfile.Performance }
        }
    }
}
