pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.nihil.style

// What a control leads to: the Wi-Fi networks, the Bluetooth devices, the sound outputs and inputs, the cable or the
// battery. A locked network asks for its password in place. `direct` is a panel of its own, `plain` a list with no head,
// for a page that has one.
Item {
    id: root

    property string page: ""
    property bool direct: false
    property bool plain: false
    property bool active: true
    readonly property bool ethernet: root.page === "ethernet"
    readonly property bool battery: root.page === "battery"
    readonly property var audioDevice: root.page === "input" ? Audio.source : Audio.sink
    readonly property bool muted: root.audioDevice?.audio?.muted ?? false

    PowerProfilesToggle { id: powerProfile }

    readonly property bool wifi: root.page === "wifi"
    readonly property bool bluetooth: root.page === "bluetooth"
    readonly property bool sound: root.page === "output" || root.page === "input"
    readonly property bool live: root.active && root.visible && root.page.length > 0
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool searching: (root.wifi && Network.wifiEnabled && Network.wifiScanning)
        || (root.bluetooth && (root.adapter?.discovering ?? false))

    readonly property var rows: {
        if (root.wifi)
            return [...Network.wifiNetworks].filter(ap => ap.ssid.length > 0)
                .sort((a, b) => (b.active - a.active) || (b.strength - a.strength))
        if (root.bluetooth)
            return [...(Bluetooth.devices?.values ?? [])]
                .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)
                    || String(a.name).localeCompare(String(b.name)))
        if (root.page === "output")
            return Audio.outputDevices
        if (root.page === "input")
            return Audio.inputDevices
        return []
    }

    signal back()
    signal picked(string page)

    // Room round the rows for the ring that marks the one holding the keys.
    readonly property real room: NihilStyle.s(5)
    readonly property real lane: list.width - root.room * 2
    readonly property real rowGap: NihilStyle.s(5)
    readonly property real headRoom: root.plain ? 0 : head.height + NihilStyle.s(12)
    readonly property bool leveled: root.direct && root.sound

    // As tall as what it lists, up to seven rows; the rest scrolls.
    readonly property real idealHeight: Math.ceil(root.headRoom + (root.ethernet ? cable.implicitHeight : root.battery ? power.implicitHeight
        : (root.leveled ? volume.height + NihilStyle.s(10) : 0)
            + (root.rows.length === 0 ? NihilStyle.s(112)
                : Math.min(7, root.rows.length) * (NihilStyle.s(42) + root.rowGap) - root.rowGap
                    + (root.wifi && root.rows.some(ap => ap.askingPassword) ? NihilStyle.s(44) : 0))))

    // The keys go down the rows one by one; the list follows them. Above the first row is the head.
    function go(at: int): void {
        if (at < 0) { if (backKey.visible && head.visible) backKey.forceActiveFocus(); return }
        if (at >= list.count) return
        list.positionViewAtIndex(at, ListView.Contain)
        const slot = list.itemAtIndex(at)
        ;(slot?.item?.line ?? slot?.item)?.forceActiveFocus()
    }
    function walk(row: Item, by: int): void {
        root.go(list.indexAt(root.room, row.mapToItem(list.contentItem, 0, row.height / 2).y) + by)
    }

    Keys.onEscapePressed: root.back()
    Keys.onDownPressed: root.go(0)

    function _refresh(): void {
        if (root.live && root.wifi && Network.wifiEnabled)
            Network.rescanWifi()
        if (root.adapter)
            root.adapter.discovering = root.live && root.bluetooth && root.adapter.enabled
    }

    onLiveChanged: root._refresh()
    onPageChanged: root._refresh()

    Item {
        id: head
        visible: !root.plain
        width: parent.width
        height: NihilStyle.s(34)

        NButton {
            id: backKey
            visible: !root.direct
            anchors.verticalCenter: parent.verticalCenter
            width: NihilStyle.s(32)
            height: width
            tone: "transparent"
            icon: "chevron_left"
            Accessible.name: Translation.tr("Back")
            onClicked: root.back()
        }
        NHead {
            visible: !root.sound
            x: root.direct ? NihilStyle.s(2) : backKey.width + NihilStyle.s(4)
            width: parent.width - x
            height: parent.height
            title: root.ethernet ? Translation.tr("Ethernet") : root.battery ? Translation.tr("Battery")
                : root.wifi ? Translation.tr("Wi-Fi") : Translation.tr("Bluetooth")
            note: root.searching ? Translation.tr("Searching") : ""
            NSwitch {
                visible: root.wifi || root.bluetooth
                anchors.verticalCenter: parent.verticalCenter
                on: root.wifi ? Network.wifiEnabled : (root.adapter?.enabled ?? false)
                onToggled: {
                    if (root.wifi)
                        Network.enableWifi(!Network.wifiEnabled)
                    else if (root.adapter)
                        root.adapter.enabled = !root.adapter.enabled
                }
            }
        }
        NSegmented {
            visible: root.sound
            x: root.direct ? 0 : backKey.width + NihilStyle.s(6)
            width: parent.width - x
            height: parent.height
            options: [
                { value: "output", label: Translation.tr("Output") },
                { value: "input", label: Translation.tr("Input") }
            ]
            current: root.page
            onPicked: value => root.picked(value)
        }
    }

    NLevel {
        id: volume
        visible: root.leveled
        y: root.headRoom
        width: parent.width
        keyed: true
        glyph: root.page === "input" ? (root.muted ? "mic_off" : "mic") : (root.muted ? "volume_off" : "volume_up")
        name: root.page === "input" ? Translation.tr("Microphone") : Translation.tr("Volume")
        value: root.audioDevice?.audio?.volume ?? 0
        off: root.muted
        enabled: Boolean(root.audioDevice?.audio)
        onTapped: if (root.audioDevice?.audio) root.audioDevice.audio.muted = !root.muted
        onMoved: value => {
            if (root.page === "output") Audio.setSinkVolume(value)
            else if (root.audioDevice?.audio) root.audioDevice.audio.volume = value
        }
    }

    // The cable: whether it carries anything, and what.
    Column {
        id: cable
        y: root.headRoom
        width: parent.width
        spacing: NihilStyle.s(12)
        visible: root.ethernet
        Item {
            width: parent.width
            height: NihilStyle.s(60)
            Rectangle {
                anchors.fill: parent
                radius: NihilStyle.radiusCard
                color: NihilStyle.fill
            }
            NIcon {
                id: plug
                x: NihilStyle.s(16)
                anchors.verticalCenter: parent.verticalCenter
                text: "lan"
                size: NihilStyle.s(22)
                color: Network.online ? NihilStyle.accent : NihilStyle.textTertiary
            }
            Column {
                anchors.left: plug.right
                anchors.leftMargin: NihilStyle.s(12)
                anchors.right: parent.right
                anchors.rightMargin: NihilStyle.s(14)
                anchors.verticalCenter: parent.verticalCenter
                NText {
                    width: parent.width
                    text: Network.online ? Translation.tr("Connected") : Translation.tr("Offline")
                    font.weight: Font.Medium
                }
                NText {
                    width: parent.width
                    visible: text.length > 0
                    text: Network.networkName || Network.offlineReason
                    font.pixelSize: NihilStyle.textSmall
                    color: NihilStyle.textSecondary
                }
            }
        }
        NButton {
            width: parent.width
            icon: "gear"
            label: Translation.tr("Network Settings")
            onClicked: { root.back(); AppLauncher.launchNetworkSettings(true) }
        }
    }

    // The battery: its dial, how long it lasts and the power mode.
    Column {
        id: power
        y: root.headRoom
        width: parent.width
        spacing: NihilStyle.s(12)
        visible: root.battery
        Item {
            width: parent.width
            height: charge.height
            NDial {
                id: charge
                width: NihilStyle.s(104)
                height: width
                handled: false
                word: Translation.tr("Battery")
                glyph: Battery.isCharging ? "battery_charging_full" : "battery_full"
                fillColor: Battery.isLowAndNotCharging ? NihilStyle.danger : NihilStyle.accent
                value: Battery.percentage
            }
            Column {
                anchors.left: charge.right
                anchors.leftMargin: NihilStyle.s(16)
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: NihilStyle.s(2)
                NText {
                    width: parent.width
                    text: Battery.isFull ? Translation.tr("Fully charged") : Battery.isCharging ? Translation.tr("Charging") : Translation.tr("On battery")
                    font.pixelSize: NihilStyle.textLarge
                    font.weight: Font.Medium
                }
                NText {
                    width: parent.width
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    text: {
                        const seconds = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty
                        if (Battery.isFull || !(seconds > 0)) return ""
                        const minutes = Math.round(seconds / 60)
                        const left = minutes >= 60 ? Translation.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60)
                            : Translation.tr("%1 min").arg(minutes)
                        return Battery.isCharging ? Translation.tr("Full in %1").arg(left) : Translation.tr("%1 left").arg(left)
                    }
                    font.pixelSize: NihilStyle.textSmall
                    color: NihilStyle.textSecondary
                }
            }
        }
        NButton {
            width: parent.width
            visible: powerProfile.available
            icon: powerProfile.icon
            label: powerProfile.statusText === "Power Saver" ? Translation.tr("Saver") : powerProfile.statusText === "Performance" ? Translation.tr("Performance") : Translation.tr("Balanced")
            Accessible.description: Translation.tr("Power mode")
            onClicked: powerProfile.mainAction()
        }
    }

    ListView {
        id: list
        visible: !root.ethernet && !root.battery
        x: -root.room
        y: Math.round(root.headRoom + (root.leveled ? volume.height + NihilStyle.s(10) : 0)) - root.room
        width: parent.width + root.room * 2
        height: parent.height - y + root.room
        leftMargin: root.room
        rightMargin: root.room
        topMargin: root.room
        bottomMargin: root.room
        clip: true
        spacing: root.rowGap
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows

        delegate: Loader {
            id: slot
            required property var modelData
            width: root.lane
            sourceComponent: root.wifi ? wifiRow : root.bluetooth ? deviceRow : soundRow
            onLoaded: slot.item.entry = Qt.binding(() => slot.modelData)
        }
    }

    Column {
        anchors.horizontalCenter: list.horizontalCenter
        y: list.y + (list.height - height) / 2
        width: parent.width
        visible: list.visible && list.count === 0
        spacing: NihilStyle.s(8)

        NIcon {
            id: waiting
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.searching ? "restart" : root.wifi ? "wifi_off" : root.bluetooth ? "bluetooth_disabled" : "speaker"
            size: NihilStyle.s(26)
            color: NihilStyle.textTertiary

            RotationAnimator on rotation {
                running: root.searching && waiting.visible
                from: 0
                to: 360
                duration: 1400
                loops: Animation.Infinite
            }
        }
        NText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: NihilStyle.textSecondary
            text: root.wifi ? (Network.wifiEnabled ? Translation.tr("Looking for networks") : Translation.tr("Wi-Fi is off"))
                : root.bluetooth ? (!root.adapter ? Translation.tr("No Bluetooth here")
                    : root.adapter.enabled ? Translation.tr("Looking for devices") : Translation.tr("Bluetooth is off"))
                : Translation.tr("No devices")
        }
    }

    Component {
        id: wifiRow

        Column {
            id: net

            property var entry: null
            readonly property Item line: netLine

            width: root.lane
            spacing: NihilStyle.s(2)

            NLine {
                id: netLine
                width: net.width
                onWalked: by => root.walk(net, by)
                current: net.entry?.active ?? false
                glyph: "wifi"
                name: net.entry?.ssid ?? ""
                note: net.entry?.active ? Translation.tr("Connected")
                    : net.entry?.isSecure ? Translation.tr("Locked") : Translation.tr("Open")
                onTapped: {
                    if (!net.entry)
                        return
                    if (net.entry.active)
                        Network.disconnectWifiNetwork()
                    else
                        Network.connectToWifiNetwork(net.entry)
                }
            }
            NField {
                id: pass
                visible: net.entry?.askingPassword ?? false
                width: net.width
                height: NihilStyle.s(40)
                glyph: "password"
                placeholder: Translation.tr("Password for %1").arg(net.entry?.ssid ?? "")
                echoMode: TextInput.Password
                onVisibleChanged: if (pass.visible) pass.take()
                onStepped: by => root.walk(net, by)
                onEntered: if (pass.text.length > 0) Network.changePassword(net.entry, pass.text)
            }
        }
    }

    Component {
        id: deviceRow

        NLine {
            id: device

            property var entry: null

            width: root.lane
            onWalked: by => root.walk(device, by)
            current: device.entry?.connected ?? false
            glyph: "bluetooth"
            name: device.entry?.name || device.entry?.deviceName || device.entry?.address || ""
            note: device.entry?.connected
                ? (device.entry?.batteryAvailable
                    ? Translation.tr("Connected, %1%").arg(Math.round(device.entry.battery * 100))
                    : Translation.tr("Connected"))
                : device.entry?.paired ? Translation.tr("Paired") : Translation.tr("Tap to pair")
            onTapped: {
                if (!device.entry)
                    return
                if (device.entry.connected)
                    device.entry.disconnect()
                else if (device.entry.paired)
                    device.entry.connect()
                else
                    device.entry.pair()
            }
        }
    }

    Component {
        id: soundRow

        NLine {
            id: node

            property var entry: null
            readonly property var inUse: root.page === "output" ? (Audio.rawSink ?? Audio.sink) : Audio.source

            width: root.lane
            onWalked: by => root.walk(node, by)
            current: !!node.entry && !!node.inUse && node.entry.id === node.inUse.id
            glyph: root.page === "input" ? "mic"
                : String(node.entry?.name ?? "").includes("bluez") ? "headphones" : "speaker"
            name: Audio.friendlyDeviceName(node.entry)
            onTapped: {
                if (!node.entry)
                    return
                if (root.page === "output")
                    Audio.setDefaultSink(node.entry)
                else
                    Audio.setDefaultSource(node.entry)
            }
        }
    }
}
