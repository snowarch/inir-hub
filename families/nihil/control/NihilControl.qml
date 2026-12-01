pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models.quickToggles
import qs.modules.nihil.style
import qs.modules.nihil.state

// Quick settings: the sound, microphone and screen dials across the top; under them Wi-Fi and Bluetooth beside six
// round keys; then what plays. What is on is solid in the accent. A radio's arrow, or a right click on a dial, opens its
// list in the same page.
Item {
    id: root

    property var screen: null
    property bool open: false
    property string section: ""
    onSectionChanged: if (root.open) { root.from = null; root.page = root.section }

    // The list on show: "wifi", "bluetooth", "output" or "input". Empty is the controls themselves.
    property string page: ""
    // What held the keys when a list opened: they go back to it when the list closes.
    property Item from: null
    onOpenChanged: { root.from = null; if (root.open) root.page = root.section }
    function show(page: string): void {
        root.from = root.Window.activeFocusItem
        root.page = page
        lists.forceActiveFocus()
    }
    onPageChanged: {
        if (root.page.length > 0 || !root.from) return
        const back = root.from
        root.from = null
        Qt.callLater(() => back.forceActiveFocus())
    }

    readonly property real side: NihilStyle.s(28)
    readonly property real inner: root.width - root.side * 2
    readonly property var monitor: Brightness.getMonitorForScreen(root.screen)
    readonly property bool hasBrightness: Number.isFinite(root.monitor?.brightness)
    readonly property bool muted: Audio.sink?.audio?.muted ?? false
    // Airplane is every radio there is turned off; a PC with no radio has no airplane mode.
    readonly property bool radios: Network.wifiDevice || BluetoothStatus.available
    readonly property bool airplane: root.radios && !(Network.wifiDevice && Network.wifiEnabled)
        && !(BluetoothStatus.available && BluetoothStatus.enabled)
    readonly property var player: MprisController.activePlayer


    BluetoothToggle { id: bt }
    NetworkToggle { id: net }
    NightLightToggle { id: night }
    IdleInhibitorToggle { id: awake }
    PowerProfilesToggle { id: profile }
    DarkModeToggle { id: darkMode }
    ScreenSnipToggle { id: snip }

    function span(seconds: real): string {
        const minutes = Math.round(seconds / 60)
        const hours = Math.floor(minutes / 60)
        return hours > 0 ? Translation.tr("%1 h %2 min").arg(hours).arg(minutes % 60) : Translation.tr("%1 min").arg(minutes)
    }
    readonly property string machine: {
        // Without a battery there is nothing to tell here: the dashboard's side already says how long the machine is up.
        if (!Battery.available)
            return ""
        const share = Math.round(Battery.percentage * 100) + " %"
        const left = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty
        if (!(left > 0))
            return Battery.isCharging ? Translation.tr("%1, charging").arg(share) : share
        return (Battery.isCharging ? Translation.tr("%1, full in %2") : Translation.tr("%1, %2 left")).arg(share).arg(root.span(left))
    }

    // A radio: a wide pill, solid in the light while on. The end of the pill opens its list.
    component Radio: MouseArea {
        id: radio

        property string glyph: ""
        property string name: ""
        property string note: ""
        property bool on: false
        property bool usable: true
        property bool listed: true
        readonly property color foreground: radio.on ? NihilStyle.accentText : NihilStyle.text

        signal tapped()
        signal opened()

        width: parent.width
        height: NihilStyle.s(80)
        enabled: radio.usable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: radio.usable ? 1 : 0.45
        activeFocusOnTab: radio.usable
        Keys.onSpacePressed: radio.tapped()
        Keys.onReturnPressed: radio.tapped()
        // Right is the arrow at the end of the pill.
        Keys.onRightPressed: if (radio.listed && radio.usable) radio.opened()
        Keys.onUpPressed: radio.nextItemInFocusChain(false)?.forceActiveFocus()
        Keys.onDownPressed: radio.nextItemInFocusChain(true)?.forceActiveFocus()
        Accessible.role: Accessible.Button
        Accessible.name: radio.name
        Accessible.description: radio.note
        Accessible.checkable: true
        Accessible.checked: radio.on
        onClicked: radio.tapped()

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: radio.on ? NihilStyle.accent : radio.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
            Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
        }
        NIcon {
            id: radioGlyph
            x: NihilStyle.s(22)
            anchors.verticalCenter: parent.verticalCenter
            text: radio.glyph
            size: NihilStyle.s(22)
            color: radio.foreground
        }
        Column {
            anchors.left: radioGlyph.right
            anchors.leftMargin: NihilStyle.s(14)
            anchors.right: arrow.left
            anchors.rightMargin: NihilStyle.s(4)
            anchors.verticalCenter: parent.verticalCenter
            NText {
                width: parent.width
                text: radio.name
                font.pixelSize: NihilStyle.textBody
                font.weight: Font.DemiBold
                color: radio.foreground
            }
            NText {
                width: parent.width
                text: radio.note
                font.pixelSize: NihilStyle.textSmall
                color: Qt.alpha(radio.foreground, 0.66)
            }
        }
        NButton {
            id: arrow
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(14)
            anchors.verticalCenter: parent.verticalCenter
            width: NihilStyle.s(36)
            height: width
            visible: radio.usable && radio.listed
            tone: radio.on ? Qt.alpha(NihilStyle.accentText, 0.1) : NihilStyle.fill
            icon: "chevron_right"
            iconSize: NihilStyle.s(16)
            activeFocusOnTab: false
            Accessible.name: Translation.tr("More")
            onClicked: radio.opened()
        }
        NFocusRing { round: height / 2 }
    }

    // A round key, solid in the light while on, its word under it.
    component Key: MouseArea {
        id: key

        property string glyph: ""
        property string word: ""
        property bool on: false
        property bool usable: true

        signal tapped()

        // Arrows walk the grid, past the keys that do nothing here.
        function walk(by: int): void {
            const keys = key.parent.children
            let at = 0
            while (at < keys.length && keys[at] !== key) ++at
            for (at += by; at >= 0 && at < keys.length; at += by)
                if (keys[at].enabled && keys[at].visible) return keys[at].forceActiveFocus()
        }

        width: parent.width / 3
        height: NihilStyle.s(86)
        enabled: key.usable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: key.usable ? 1 : 0.4
        activeFocusOnTab: key.usable
        Keys.onSpacePressed: key.tapped()
        Keys.onReturnPressed: key.tapped()
        Keys.onLeftPressed: key.walk(-1)
        Keys.onRightPressed: key.walk(1)
        Keys.onUpPressed: key.walk(-key.parent.columns)
        Keys.onDownPressed: key.walk(key.parent.columns)
        Accessible.role: Accessible.Button
        Accessible.name: key.word
        Accessible.checkable: true
        Accessible.checked: key.on
        onClicked: key.tapped()

        Rectangle {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter
            width: NihilStyle.s(56)
            height: width
            radius: width / 2
            color: key.on ? NihilStyle.accent : key.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
            scale: key.pressed ? 0.94 : 1
            Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
            Behavior on scale { NumberAnimation { duration: NihilStyle.durationShort } }
            NIcon {
                anchors.centerIn: parent
                text: key.glyph
                size: NihilStyle.s(22)
                color: key.on ? NihilStyle.accentText : NihilStyle.text
            }
            NFocusRing { shown: key.activeFocus }
        }
        NText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: Math.min(implicitWidth, parent.width - NihilStyle.s(4))
            text: key.word
            font.pixelSize: NihilStyle.textCaption
            color: key.on ? NihilStyle.text : NihilStyle.textSecondary
        }
    }

    // Where a dial's sound goes, under it: the device's name, which opens the list of the others.
    component Route: MouseArea {
        id: route

        property string name: ""

        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.ceil(Math.min(routeName.implicitWidth + NihilStyle.s(46), Math.min(NihilStyle.s(208), (root.inner - NihilStyle.s(32)) / (root.hasBrightness ? 3 : 2))))
        height: NihilStyle.s(32)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: true
        Keys.onSpacePressed: route.clicked(null)
        Keys.onReturnPressed: route.clicked(null)
        Accessible.role: Accessible.Button
        Accessible.name: route.name

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: route.containsMouse || route.activeFocus ? NihilStyle.fillHover : NihilStyle.fill
            Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
        }
        NText {
            id: routeName
            x: NihilStyle.s(14)
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - NihilStyle.s(46)
            text: route.name
            elide: Text.ElideRight
            font.pixelSize: NihilStyle.textSmall
            color: NihilStyle.textSecondary
        }
        NIcon {
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(12)
            anchors.verticalCenter: parent.verticalCenter
            text: "chevron_right"
            size: NihilStyle.s(14)
            color: NihilStyle.textSecondary
        }
        NFocusRing { round: height / 2 }
    }

    // A key over the cover, in the picture's own ink whatever the scheme.
    component Deck: MouseArea {
        id: deck

        property string glyph: ""
        property bool solid: false

        anchors.verticalCenter: parent.verticalCenter
        width: deck.solid ? NihilStyle.s(56) : NihilStyle.s(36)
        height: width
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: true
        Keys.onSpacePressed: deck.clicked(null)
        Keys.onReturnPressed: deck.clicked(null)
        Accessible.role: Accessible.Button

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: deck.solid
            color: NihilStyle.pictureInk
            scale: deck.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: NihilStyle.durationShort } }
        }
        NIcon {
            anchors.centerIn: parent
            text: deck.glyph
            size: deck.solid ? NihilStyle.s(24) : NihilStyle.s(20)
            color: deck.solid ? NihilStyle.pictureShade : NihilStyle.pictureInk
        }
        NFocusRing { round: width / 2 }
    }

    ControlList {
        id: lists
        anchors.fill: parent
        anchors.margins: root.side
        visible: root.page.length > 0
        page: root.page
        direct: root.section.length > 0
        active: root.open
        onPicked: page => root.page = page
        onBack: { if (root.section.length > 0) NihilState.dismiss(); else root.page = "" }
    }

    NScroller {
        anchors.fill: parent
        visible: root.page.length === 0
        sidePad: root.side
        topPad: Math.max(root.side, Math.round((height - controls.implicitHeight) / 2))
        bottomPad: topPad
        Column {
            id: controls
            width: parent.width
            spacing: NihilStyle.s(20)

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: NihilStyle.s(16)
                Column {
                    spacing: NihilStyle.s(6)
                    NDial {
                        width: Math.min(implicitWidth, (root.inner - NihilStyle.s(32)) / (root.hasBrightness ? 3 : 2))
                        height: width
                        word: Translation.tr("Sound")
                        glyph: root.muted ? "volume_off" : "volume_up"
                        value: root.muted ? 0 : Audio.value
                        keyed: true
                        onTapped: if (Audio.sink?.audio) Audio.sink.audio.muted = !root.muted
                        onMoved: value => Audio.setSinkVolume(value)
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: root.show("output")
                        }
                    }
                    Route {
                        readonly property var device: Audio.rawSink ?? Audio.sink
                        name: device ? Audio.friendlyDeviceName(device) : Translation.tr("No output")
                        onClicked: root.show("output")
                    }
                }
                Column {
                    spacing: NihilStyle.s(6)
                    NDial {
                        width: Math.min(implicitWidth, (root.inner - NihilStyle.s(32)) / (root.hasBrightness ? 3 : 2))
                        height: width
                        word: Translation.tr("Microphone")
                        glyph: Audio.source?.audio?.muted ? "mic_off" : "mic"
                        value: Audio.source?.audio?.muted ? 0 : (Audio.source?.audio?.volume ?? 0)
                        keyed: true
                        onTapped: if (Audio.source?.audio) Audio.source.audio.muted = !Audio.source.audio.muted
                        onMoved: value => { if (Audio.source?.audio) Audio.source.audio.volume = value }
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: root.show("input")
                        }
                    }
                    Route {
                        name: Audio.source ? Audio.friendlyDeviceName(Audio.source) : Translation.tr("No input")
                        onClicked: root.show("input")
                    }
                }
                NDial {
                    visible: root.hasBrightness
                    width: Math.min(implicitWidth, (root.inner - NihilStyle.s(32)) / 3)
                    height: width
                    word: Translation.tr("Brightness")
                    glyph: "light_mode"
                    value: root.monitor?.brightness ?? 0
                    onMoved: value => root.monitor?.setBrightness(Math.max(0.01, value))
                }
            }

            Row {
                width: parent.width
                spacing: NihilStyle.spacing
                Column {
                    width: (parent.width - NihilStyle.spacing) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: NihilStyle.spacing
                    Radio {
                        // A PC on a cable with no Wi-Fi adapter shows its cable; a tap opens the network settings.
                        readonly property bool cable: Network.ethernet && !Network.wifiDevice
                        glyph: cable ? "lan" : Network.wifiEnabled ? "wifi" : "wifi_off"
                        name: cable ? Translation.tr("Ethernet") : Translation.tr("Wi-Fi")
                        note: cable ? (Network.online ? Translation.tr("Connected") : Network.offlineReason)
                            : net.toggled ? (Network.networkName || Translation.tr("On")) : Translation.tr("Off")
                        on: cable || net.toggled
                        usable: cable || Network.wifiDevice
                        listed: !cable
                        onTapped: {
                            if (!cable) return net.mainAction()
                            NihilState.controlOpen = false
                            net.altAction()
                        }
                        onOpened: root.show("wifi")
                    }
                    Radio {
                        glyph: bt.toggled ? "bluetooth" : "bluetooth_disabled"
                        name: Translation.tr("Bluetooth")
                        note: !bt.available ? Translation.tr("None")
                            : BluetoothStatus.connected ? BluetoothStatus.activeDeviceSummary(true)
                            : bt.toggled ? Translation.tr("On") : Translation.tr("Off")
                        on: bt.toggled
                        usable: bt.available
                        onTapped: bt.mainAction()
                        onOpened: root.show("bluetooth")
                    }
                }
                Grid {
                    width: (parent.width - NihilStyle.spacing) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    columns: 3
                    rowSpacing: NihilStyle.spacing
                    Key {
                        glyph: "bedtime"
                        word: Translation.tr("Night")
                        on: night.toggled
                        onTapped: night.mainAction()
                    }
                    Key {
                        glyph: "bolt"
                        word: Translation.tr("Awake")
                        on: awake.toggled
                        onTapped: awake.mainAction()
                    }
                    Key {
                        glyph: "contrast"
                        word: Translation.tr("Dark")
                        on: NihilStyle.dark
                        onTapped: {
                            const dark = !NihilStyle.dark
                            Config.setNestedValue("nihil.look.scheme", dark ? "dark" : "light")
                            if (darkMode.toggled !== dark) darkMode.mainAction()
                        }
                    }
                    Key {
                        glyph: "flight"
                        word: Translation.tr("Airplane")
                        on: root.airplane
                        usable: root.radios
                        onTapped: {
                            if (root.airplane) {
                                Network.enableWifi(true)
                                return
                            }
                            Network.enableWifi(false)
                            if (Bluetooth.defaultAdapter)
                                Bluetooth.defaultAdapter.enabled = false
                        }
                    }
                    Key {
                        glyph: "leaf"
                        word: Translation.tr("Saver")
                        on: profile.toggled
                        usable: profile.available
                        onTapped: profile.mainAction()
                    }
                    Key {
                        glyph: "screenshot"
                        word: Translation.tr("Snip")
                        onTapped: {
                            NihilState.controlOpen = false
                            snip.mainAction()
                        }
                    }
                }
            }

            // What plays: its cover is the tile, darkened until the words read, with the round white key.
            ClippingRectangle {
                visible: !!root.player
                width: parent.width
                height: NihilStyle.s(112)
                radius: NihilStyle.r(26)
                color: NihilStyle.surface

                Image {
                    id: cover
                    anchors.fill: parent
                    asynchronous: true
                    sourceSize.width: parent.width
                    fillMode: Image.PreserveAspectCrop
                    source: root.open && root.page.length === 0 ? (root.player?.trackArtUrl ?? "") : ""
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.alpha(NihilStyle.pictureShade, 0.86) }
                        GradientStop { position: 1; color: Qt.alpha(NihilStyle.pictureShade, cover.status === Image.Ready ? 0.42 : 0.86) }
                    }
                }
                Column {
                    x: NihilStyle.s(22)
                    anchors.right: transport.left
                    anchors.rightMargin: NihilStyle.s(12)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: NihilStyle.s(3)
                    NText {
                        width: parent.width
                        text: root.player?.trackTitle ?? ""
                        font.pixelSize: NihilStyle.textLarge
                        font.weight: Font.Medium
                        color: NihilStyle.pictureInk
                    }
                    NText {
                        width: parent.width
                        text: root.player?.trackArtist ?? ""
                        font.pixelSize: NihilStyle.textSmall
                        color: Qt.alpha(NihilStyle.pictureInk, 0.7)
                    }
                }
                Row {
                    id: transport
                    anchors.right: parent.right
                    anchors.rightMargin: NihilStyle.s(16)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: NihilStyle.s(6)
                    Deck {
                        glyph: "previous"
                        Accessible.name: Translation.tr("Previous")
                        onClicked: root.player?.previous()
                    }
                    Deck {
                        solid: true
                        glyph: root.player?.isPlaying ? "pause" : "play"
                        Accessible.name: root.player?.isPlaying ? Translation.tr("Pause") : Translation.tr("Play")
                        onClicked: root.player?.togglePlaying()
                    }
                    Deck {
                        glyph: "next"
                        Accessible.name: Translation.tr("Next")
                        onClicked: root.player?.next()
                    }
                }
            }

            Item {
                width: parent.width
                height: NihilStyle.s(36)
                visible: root.machine.length > 0
                NText {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: NihilStyle.s(4)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.machine
                    font.pixelSize: NihilStyle.textSmall
                    color: NihilStyle.textSecondary
                }
            }
        }
    }
}
