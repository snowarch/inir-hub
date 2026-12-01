pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.nihil.style

// What a control leads to, on the same pane: the Wi-Fi networks, the Bluetooth devices, or the sound outputs and inputs.
// A locked network asks for its password in place.
Item {
    id: root

    property string page: ""
    property bool direct: false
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

    // The keys go down the rows one by one; the list follows them. Above the first row is the head.
    function go(at: int): void {
        if (at < 0) return backKey.forceActiveFocus()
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
        width: parent.width
        height: NihilStyle.s(40)

        NButton {
            id: backKey
            anchors.verticalCenter: parent.verticalCenter
            icon: root.direct ? "close" : "chevron_left"
            radius: width / 2
            Accessible.name: Translation.tr(root.direct ? "Close" : "Back")
            onClicked: root.back()
        }
        NText {
            anchors.left: backKey.right
            anchors.leftMargin: NihilStyle.s(8)
            anchors.right: radio.visible ? radio.left : parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.sound
            text: root.ethernet ? Translation.tr("Ethernet") : root.battery ? Translation.tr("Battery") : root.wifi ? Translation.tr("Wi-Fi") : Translation.tr("Bluetooth")
            font.pixelSize: NihilStyle.textLarge
            font.weight: Font.Medium
        }
        NSegmented {
            anchors.left: backKey.right
            anchors.leftMargin: NihilStyle.s(8)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.sound
            options: [
                { value: "output", label: Translation.tr("Output") },
                { value: "input", label: Translation.tr("Input") }
            ]
            current: root.page
            onPicked: value => root.picked(value)
        }
        NSwitch {
            id: radio
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.wifi || root.bluetooth
            on: root.wifi ? Network.wifiEnabled : (root.adapter?.enabled ?? false)
            onToggled: {
                if (root.wifi)
                    Network.enableWifi(!Network.wifiEnabled)
                else if (root.adapter)
                    root.adapter.enabled = !root.adapter.enabled
            }
        }
    }

    Row {
        id: volume
        anchors.top: head.bottom
        anchors.topMargin: NihilStyle.s(12)
        width: parent.width
        height: visible ? NihilStyle.s(48) : 0
        spacing: NihilStyle.s(10)
        visible: root.direct && root.sound
        NButton {
            id: muteKey
            anchors.verticalCenter: parent.verticalCenter
            icon: root.page === "input" ? (root.muted ? "mic_off" : "mic") : (root.muted ? "volume_off" : "volume_up")
            highlighted: root.muted
            enabled: Boolean(root.audioDevice?.audio)
            Accessible.name: Translation.tr("Mute")
            onClicked: if (root.audioDevice?.audio) root.audioDevice.audio.muted = !root.muted
        }
        NSlider {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - muteKey.width - percent.width - parent.spacing * 2)
            name: Translation.tr("Volume")
            value: root.muted ? 0 : (root.audioDevice?.audio?.volume ?? 0)
            enabled: Boolean(root.audioDevice?.audio)
            onMoved: value => {
                if (root.page === "output") Audio.setSinkVolume(value)
                else if (root.audioDevice?.audio) root.audioDevice.audio.volume = value
            }
        }
        NText {
            id: percent
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round((root.muted ? 0 : root.audioDevice?.audio?.volume ?? 0) * 100) + "%"
            figures: true
            color: NihilStyle.textSecondary
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: head.bottom
        anchors.topMargin: NihilStyle.s(24)
        spacing: NihilStyle.s(16)
        visible: root.ethernet
        NIcon { text: "lan"; size: NihilStyle.s(42); color: NihilStyle.accent }
        NDisplay { width: parent.width; size: NihilStyle.s(32); text: Network.online ? Translation.tr("Connected") : Translation.tr("Offline") }
        NText { width: parent.width; wrapMode: Text.Wrap; text: Network.networkName || Network.offlineReason || Translation.tr("Ethernet"); color: NihilStyle.textSecondary }
        NButton {
            width: parent.width
            icon: "gear"
            label: Translation.tr("Network Settings")
            onClicked: { root.back(); AppLauncher.launchNetworkSettings(true) }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: head.bottom
        anchors.topMargin: NihilStyle.s(24)
        spacing: NihilStyle.s(16)
        visible: root.battery
        NIcon { text: Battery.isCharging ? "battery_charging_full" : "battery_full"; size: NihilStyle.s(40); color: Battery.isLowAndNotCharging ? NihilStyle.danger : NihilStyle.accent }
        NDisplay { width: parent.width; size: NihilStyle.s(62); text: Math.round(Battery.percentage * 100) + "%" }
        NText {
            width: parent.width
            text: {
                if (Battery.isFull) return Translation.tr("Fully charged")
                const seconds = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty
                if (!(seconds > 0)) return Battery.isCharging ? Translation.tr("Charging") : Translation.tr("On battery")
                const minutes = Math.round(seconds / 60)
                const duration = minutes >= 60 ? Translation.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60)
                    : Translation.tr("%1 min").arg(minutes)
                return Battery.isCharging ? Translation.tr("%1, full in %2").arg(Translation.tr("Charging")).arg(duration)
                    : Translation.tr("%1, %2 left").arg(Translation.tr("On battery")).arg(duration)
            }
            color: NihilStyle.textSecondary
        }
        Rectangle {
            width: parent.width
            height: NihilStyle.s(6)
            radius: height / 2
            color: NihilStyle.fillHover
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, Battery.percentage))
                height: parent.height
                radius: height / 2
                color: Battery.isLowAndNotCharging ? NihilStyle.danger : NihilStyle.accent
            }
        }
        NButton {
            width: parent.width
            visible: powerProfile.available
            icon: powerProfile.icon
            label: powerProfile.statusText === "Power Saver" ? Translation.tr("Saver") : powerProfile.statusText === "Performance" ? Translation.tr("Performance") : Translation.tr("Balanced")
            onClicked: powerProfile.mainAction()
        }
    }

    ListView {
        id: list
        visible: !root.ethernet && !root.battery
        x: -root.room
        y: (volume.visible ? volume.y + volume.height : head.height) + NihilStyle.spacing - root.room
        width: parent.width + root.room * 2
        height: parent.height - y
        leftMargin: root.room
        rightMargin: root.room
        topMargin: root.room
        bottomMargin: root.room
        clip: true
        spacing: NihilStyle.spacing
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
            size: NihilStyle.s(30)
            color: NihilStyle.textSecondary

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

    // The row every list shares: a glyph, a name over one line, marked while in use.
    component Line: Item {
        id: line

        property string glyph: ""
        property string name: ""
        property string note: ""
        property bool current: false

        signal tapped()
        // Up or Down by one, or nought when the line takes the keys and the list should bring it into sight.
        signal walked(int by)

        width: parent?.width ?? 0
        height: NihilStyle.s(60)
        activeFocusOnTab: true
        Keys.onSpacePressed: line.tapped()
        Keys.onReturnPressed: line.tapped()
        Keys.onUpPressed: line.walked(-1)
        Keys.onDownPressed: line.walked(1)
        onActiveFocusChanged: if (line.activeFocus) line.walked(0)
        Accessible.role: Accessible.Button
        Accessible.name: line.name
        Accessible.description: line.note
        Accessible.checkable: true
        Accessible.checked: line.current

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: line.current ? NihilStyle.accent : press.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
            Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
        }

        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: line.tapped()
        }
        NIcon {
            id: lineGlyph
            x: NihilStyle.s(20)
            anchors.verticalCenter: parent.verticalCenter
            text: line.glyph
            size: NihilStyle.s(20)
            color: line.current ? NihilStyle.accentText : NihilStyle.text
        }
        Column {
            anchors.left: lineGlyph.right
            anchors.leftMargin: NihilStyle.s(14)
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(22)
            anchors.verticalCenter: parent.verticalCenter

            NText {
                width: parent.width
                text: line.name
                elide: Text.ElideRight
                font.weight: Font.Medium
                color: line.current ? NihilStyle.accentText : NihilStyle.text
            }
            NText {
                width: parent.width
                visible: line.note.length > 0
                text: line.note
                elide: Text.ElideRight
                font.pixelSize: NihilStyle.textSmall
                color: line.current ? Qt.alpha(NihilStyle.accentText, 0.72) : NihilStyle.textSecondary
            }
        }
        NFocusRing { round: height / 2 }
    }

    Component {
        id: wifiRow

        Column {
            id: net

            property var entry: null
            readonly property Item line: netLine

            width: root.lane
            spacing: NihilStyle.s(2)

            Line {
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

        Line {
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

        Line {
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
