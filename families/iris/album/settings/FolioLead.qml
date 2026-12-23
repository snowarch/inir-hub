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

// A page's lead (his 11-19: "cada página tratada por lo que es"): what the page is, before its groups. The thing itself
// where it has one (Sound's mixer, the charge), then the page's own switches people flip most as tiles, each said once
// here (FolioPanel takes their rows out of the groups). PrismModel.leads says what each page leads with.
Column {
    id: root
    property bool ready: false
    readonly property bool reading: root.visible || !root.ready
    Component.onCompleted: root.ready = true
    property string page: ""
    readonly property var lead: PrismModel.leads[root.page] ?? ({})
    readonly property string live: String(root.lead.live ?? "")
    readonly property var retained: ({ tiles: [] })
    readonly property var tiles: {
        if (!root.reading) return root.retained.tiles
        const _ = PrismModel.revision
        root.retained.tiles = Array.from(root.lead.tiles ?? []).map(([path, glyph]) => {
            if (path.startsWith("live:")) {
                const live = IrisOptions.dailySwitches.find(entry => entry.id === path.slice(5))
                return live ? { key: path, glyph: glyph, live: live, label: live.label } : null
            }
            const row = PrismModel.find(path)
            return row && PrismModel.shown(row) ? { key: path, glyph: glyph, row: row, label: row.label } : null
        }).filter(tile => tile !== null)
        return root.retained.tiles
    }
    spacing: PrismTheme.dp(14)

    Loader {
        width: root.width
        // A machine with no battery shows no charge.
        active: root.live.length > 0 && (root.live !== "battery" || Battery.available)
        visible: active
        sourceComponent: ({ sound: soundLive, battery: batteryLive })[root.live] ?? null
    }

    Rectangle {
        id: plate
        // A lead that names its scene shows it beside the tiles: what they switch, seen as it switches.
        readonly property bool staged: String(root.lead.scene ?? "").length > 0
        // Tiles stand on the page, each its own wash, and a scene beside them stands there too: nothing boxed.
        readonly property real pad: 0
        // The air between the scene and its tiles, now that no plate holds them together.
        readonly property real gap: PrismTheme.dp(20)
        readonly property bool side: plate.staged && root.width >= PrismTheme.dp(620)
        visible: root.tiles.length > 0
        width: root.width
        height: plate.side ? Math.max(scene.height, grid.implicitHeight) + 2 * plate.pad
            : (plate.staged ? scene.height + plate.gap : 0) + grid.implicitHeight + 2 * plate.pad
        radius: PrismTheme.cardRadius
        color: "transparent"
        IrisGroupPreview {
            id: scene
            visible: plate.staged
            x: plate.pad
            y: plate.pad
            width: !plate.staged ? 0 : plate.side ? Math.round((root.width - plate.gap) * 0.6) : root.width - 2 * plate.pad
            height: Math.round(scene.width / 2)
            radius: PrismTheme.dp(12)
            section: String(root.lead.scene ?? "")
            holdsStill: true
            framed: false
            captionOutside: true
            playing: plate.staged && root.visible
        }
        Flow {
            id: grid
            x: plate.side ? scene.x + scene.width + plate.gap : plate.pad
            // Beside the scene the tiles start at its top edge, read first, like a caption.
            y: plate.side ? plate.pad
                : plate.staged ? scene.y + scene.height + plate.gap : plate.pad
            width: plate.side ? root.width - grid.x - plate.pad : root.width - 2 * plate.pad
            spacing: PrismTheme.dp(8)
            // Keep short rows at tile width. Balance wrapped rows so four tiles sit in two pairs.
            readonly property int capacity: plate.side ? 1 : Math.max(1, Math.floor((width + spacing) / (PrismTheme.dp(196) + spacing)))
            readonly property int columns: root.tiles.length > capacity
                ? Math.ceil(root.tiles.length / Math.ceil(root.tiles.length / capacity))
                : Math.min(capacity, Math.max(2, root.tiles.length))
            readonly property real tileWidth: Math.floor((width - (columns - 1) * spacing) / columns)
            // Every tile as tall as the tallest, so a two-line name never leaves a ragged row.
            property real rowHeight: PrismTheme.dp(56)
            function measure(): void {
                let tallest = PrismTheme.dp(56)
                for (const child of grid.children) if (child.need !== undefined) tallest = Math.max(tallest, child.need)
                grid.rowHeight = tallest
            }
            Repeater {
                model: ScriptModel { objectProp: "key"; values: root.tiles }
                // A tile gone (its row hidden) may have been the tallest.
                onItemRemoved: Qt.callLater(grid.measure)
                delegate: FolioTile {
                    id: tile
                    required property var modelData
                    readonly property var retained: ({ value: undefined, says: "" })
                    readonly property var value: {
                        if (tile.visible || !root.ready) {
                            const _ = PrismModel.revision
                            tile.retained.value = tile.modelData.live ? tile.modelData.live.state() : PrismModel.read(tile.modelData.row)
                        }
                        return tile.retained.value
                    }
                    readonly property bool flips: Boolean(tile.modelData.live) || String(tile.modelData.row?.kind) === "switch"
                    width: grid.tileWidth
                    height: grid.rowHeight
                    onNeedChanged: grid.measure()
                    Component.onCompleted: grid.measure()
                    on: tile.flips && Boolean(tile.value)
                    isSwitch: tile.flips
                    glyph: tile.modelData.glyph
                    label: Translation.tr(tile.modelData.label)
                    says: {
                        if (tile.visible || !root.ready) tile.retained.says = tile.modelData.live ? (tile.value ? Translation.tr("On") : Translation.tr("Off")) : PrismModel.sayNow(tile.modelData.row)
                        return tile.retained.says
                    }
                    onClicked: {
                        if (tile.modelData.live) tile.modelData.live.set(!tile.value)
                        else if (tile.flips) PrismModel.write(tile.modelData.row, !Boolean(tile.value))
                    }
                }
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
            implicitHeight: PrismTheme.dp(158)
            radius: PrismTheme.cardRadius
            PrismText {
                id: big
                x: PrismTheme.cardPad
                y: PrismTheme.dp(12)
                text: Math.round(charge.share * 100) + "%"
                figures: true
                font.pixelSize: PrismTheme.dp(68)
                font.weight: Font.Bold
                font.letterSpacing: -PrismTheme.dp(68) * 0.03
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
