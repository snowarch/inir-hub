pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.iris.components
import qs.modules.iris.settings
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls
import qs.modules.iris.preview

// What a page shows live before its groups: Sound's mixer, the charge, a scene, a switch of the moment. PrismModel.leads
// says what each page leads with.
Column {
    id: root
    property bool ready: false
    readonly property bool reading: root.visible || !root.ready
    Component.onCompleted: root.ready = true
    property string page: ""
    readonly property var lead: PrismModel.leads[root.page] ?? ({})
    readonly property string live: String(root.lead.live ?? "")
    // The switches of the moment (Game mode): no setting of theirs, so no group holds them.
    readonly property var switches: Array.from(root.lead.tiles ?? []).filter(([path]) => path.startsWith("live:"))
        .map(([path]) => IrisOptions.dailySwitches.find(entry => entry.id === path.slice(5))).filter(entry => entry !== undefined)
    spacing: PrismTheme.dp(14)

    Loader {
        width: root.width
        // A machine with no battery shows no charge.
        active: root.live.length > 0 && (root.live !== "battery" || Battery.available)
        visible: active
        sourceComponent: ({ sound: soundLive, battery: batteryLive })[root.live] ?? null
    }

    IrisGroupPreview {
        readonly property bool staged: String(root.lead.scene ?? "").length > 0
        visible: staged
        width: Math.min(root.width, PrismTheme.dp(560))
        height: Math.round(width / 2.4)
        radius: PrismTheme.rowRadius
        section: String(root.lead.scene ?? "")
        holdsStill: true
        framed: false
        captionOutside: true
        playing: staged && root.visible
    }
    Repeater {
        model: root.switches
        delegate: FolioSlab {
            id: line
            required property var modelData
            readonly property bool on: {
                const _ = PrismModel.revision
                return Boolean(line.modelData.state())
            }
            width: root.width
            height: PrismTheme.dp(46)
            radius: PrismTheme.rowRadius
            PrismText {
                x: PrismTheme.cardPad
                anchors.verticalCenter: parent.verticalCenter
                text: Translation.tr(line.modelData.label)
                font.pixelSize: PrismTheme.row
                font.weight: Font.Medium
                HoverHandler { id: asked }
                PrismHint { say: Translation.tr(String(line.modelData.description ?? "")); extraVisibleCondition: asked.hovered }
            }
            PrismSwitch {
                anchors.right: parent.right
                anchors.rightMargin: PrismTheme.cardPad
                anchors.verticalCenter: parent.verticalCenter
                Accessible.name: Translation.tr(line.modelData.label)
                checked: line.on
                onToggled: value => line.modelData.set(value)
            }
        }
    }

    // ── Sound: the mixer. Where it plays and how loud, the microphone, and every app playing now.
    component DeviceCard: FolioSlab {
        id: card
        property bool isSink: true
        readonly property var node: card.isSink ? Audio.sink : Audio.source
        readonly property var devices: card.isSink ? Audio.outputDevices : Audio.inputDevices
        readonly property bool muted: card.isSink ? Boolean(Audio.sink?.audio?.muted) : Audio.micMuted
        readonly property real level: card.isSink ? Audio.value : Audio.micVolume
        // The device's name, its level and where else it plays.
        radius: PrismTheme.cardRadius
        implicitHeight: body.implicitHeight + 2 * PrismTheme.cardPad
        Column {
            id: body
            x: PrismTheme.cardPad
            y: PrismTheme.cardPad
            width: card.width - 2 * PrismTheme.cardPad
            spacing: PrismTheme.dp(12)
            Column {
                width: parent.width
                spacing: PrismTheme.dp(2)
                PrismText {
                    width: parent.width
                    text: Translation.tr(card.isSink ? "Output" : "Input")
                    color: IrisTone.spark
                    font.pixelSize: PrismTheme.small
                    font.weight: Font.DemiBold
                }
                PrismText {
                    width: parent.width
                    text: card.node ? Audio.friendlyDeviceName(card.node)
                        : Translation.tr(card.isSink ? "No speakers or headphones found." : "No microphone found.")
                    color: card.node ? PrismTheme.ink : PrismTheme.ink2
                    font.pixelSize: card.node ? PrismTheme.head : PrismTheme.body
                    font.weight: card.node ? Font.DemiBold : Font.Normal
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                }
            }
            Row {
                visible: card.node !== null && card.node !== undefined
                width: parent.width
                spacing: PrismTheme.dp(10)
                PrismRound {
                    id: mute
                    anchors.verticalCenter: parent.verticalCenter
                    lit: card.muted
                    glyph: card.isSink ? (card.muted ? "volume_off" : "volume_up") : (card.muted ? "mic_off" : "mic")
                    Accessible.name: Translation.tr("Mute")
                    onClicked: card.isSink ? Audio.toggleMute() : Audio.toggleMicMute()
                }
                PrismSlider {
                    id: level
                    width: parent.width - mute.width - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter
                    from: 0
                    to: 100
                    value: Math.round(card.level * 100)
                    label: Math.round(level.live) + "%"
                    Accessible.name: Translation.tr("Volume")
                    function apply(value: real): void {
                        if (card.isSink) { Audio.lastUserChange = Date.now(); if (Audio.sink?.audio) Audio.sink.audio.volume = value / 100 }
                        else Audio.setSourceVolume(value / 100)
                    }
                    onMoved: value => level.apply(value)
                    onCommitted: value => level.apply(value)
                }
            }
            // Where else it can play: one press moves the sound there.
            Flow {
                visible: card.devices.length > 1
                width: parent.width
                spacing: PrismTheme.dp(6)
                Repeater {
                    model: card.devices
                    delegate: PrismPill {
                        required property var modelData
                        readonly property bool chosen: modelData === (card.isSink ? Audio.defaultSink : Audio.source)
                        tone: chosen ? "solid" : "quiet"
                        text: Audio.friendlyDeviceName(modelData)
                        onClicked: card.isSink ? Audio.setDefaultSink(modelData) : Audio.setDefaultSource(modelData)
                    }
                }
            }
        }
    }
    Component {
        id: soundLive
        Column {
            id: mixer
            readonly property bool two: mixer.width >= PrismTheme.dp(640)
            readonly property real cell: mixer.two ? Math.floor((mixer.width - PrismTheme.cardGap) / 2) : mixer.width
            spacing: PrismTheme.dp(22)
            Grid {
                columns: mixer.two ? 2 : 1
                columnSpacing: PrismTheme.cardGap
                rowSpacing: PrismTheme.cardGap
                DeviceCard {
                    id: out
                    isSink: true
                    width: mixer.cell
                    height: mixer.two ? Math.max(out.implicitHeight, mic.implicitHeight) : out.implicitHeight
                }
                DeviceCard {
                    id: mic
                    isSink: false
                    width: mixer.cell
                    height: mixer.two ? Math.max(out.implicitHeight, mic.implicitHeight) : mic.implicitHeight
                }
            }
            Rectangle {
                visible: Audio.outputAppNodes.length > 0
                width: mixer.width
                height: apps.implicitHeight
                color: "transparent"
                Column {
                    id: apps
                    width: parent.width
                    spacing: PrismTheme.dp(8)
                    PrismText {
                        text: Translation.tr("Apps playing")
                        color: PrismTheme.ink2
                        font.pixelSize: PrismTheme.small
                        font.weight: Font.DemiBold
                    }
                    Repeater {
                        model: Audio.outputAppNodes
                        delegate: FolioSlab {
                            id: app
                            required property var modelData
                            width: apps.width
                            height: PrismTheme.dp(58)
                            radius: PrismTheme.rowRadius
                            PrismText {
                                x: PrismTheme.cardPad
                                width: Math.round(parent.width * 0.3) - x
                                anchors.verticalCenter: parent.verticalCenter
                                text: Audio.appNodeDisplayName(app.modelData)
                                font.pixelSize: PrismTheme.row
                                font.weight: Font.Medium
                            }
                            PrismSlider {
                                id: appLevel
                                x: Math.round(parent.width * 0.32)
                                width: parent.width - x - PrismTheme.cardPad
                                anchors.verticalCenter: parent.verticalCenter
                                from: 0
                                to: 100
                                value: Math.round(Number(app.modelData?.audio?.volume ?? 0) * 100)
                                label: Math.round(appLevel.live) + "%"
                                Accessible.name: Audio.appNodeDisplayName(app.modelData)
                                onMoved: value => { if (app.modelData?.audio) app.modelData.audio.volume = value / 100 }
                                onCommitted: value => { if (app.modelData?.audio) app.modelData.audio.volume = value / 100 }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Battery: the charge itself, large, its state, and the bar it fills (the charge limit marked on it).
    Component {
        id: batteryLive
        FolioSlab {
            id: charge
            readonly property real share: Math.max(0, Math.min(1, Battery.percentage))
            implicitHeight: PrismTheme.dp(122)
            radius: PrismTheme.cardRadius
            PrismText {
                id: big
                x: PrismTheme.cardPad
                y: PrismTheme.dp(12)
                text: Math.round(charge.share * 100) + "%"
                figures: true
                font.pixelSize: PrismTheme.dp(48)
                font.weight: Font.Bold
                font.letterSpacing: -PrismTheme.dp(48) * 0.03
            }
            PrismText {
                anchors.left: big.right
                anchors.leftMargin: PrismTheme.dp(14)
                anchors.baseline: big.baseline
                width: charge.width - x - PrismTheme.cardPad
                text: Battery.isCharging ? Translation.tr("Charging") : Battery.onBattery ? Translation.tr("On battery") : Translation.tr("Plugged in")
                color: IrisTone.spark
                font.pixelSize: PrismTheme.row
                font.weight: Font.Medium
            }
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: PrismTheme.dp(20)
                x: PrismTheme.cardPad
                width: charge.width - 2 * x
                height: PrismTheme.dp(14)
                radius: height / 2
                color: PrismTheme.track
                Rectangle {
                    width: Math.max(parent.height, parent.width * charge.share)
                    height: parent.height
                    radius: height / 2
                    color: Battery.isLowAndNotCharging ? PrismTheme.tint("red") : PrismTheme.accent
                }
                // Where charging stops when the limit is on.
                Rectangle {
                    visible: Battery.chargeLimitEnabled
                    x: Math.round(parent.width * Battery.chargeLimitThreshold / 100) - 1
                    y: -PrismTheme.dp(5)
                    width: PrismTheme.dp(2)
                    height: parent.height + PrismTheme.dp(10)
                    radius: 1
                    color: PrismTheme.ink
                }
            }
        }
    }
}
