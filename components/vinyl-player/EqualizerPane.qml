pragma ComponentBehavior: Bound

// The EasyEffects equalizer, inside the card: ten bands and the presets. It drives the shell's own
// EasyEffects service (the same one Material's equalizer uses), so both always show the same curve.

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import qs.services.deferred

ColumnLayout {
    id: root

    property bool shown: false
    property real bass: 0
    // The card's reveal (bands rise one after another) and a sweep across the bands when a preset is picked.
    property real intro: 1
    property int sweep: 0
    readonly property bool sweeping: sweepTimer.running
    Timer { id: sweepTimer; interval: 1000 }
    readonly property bool ready: EasyEffects.equalizerReady
    readonly property var labels: ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presetNames: ["Flat", "Bass", "Treble", "Vocal", "Pop", "Rock", "Jazz", "Classic"]
    readonly property real range: 12 // literal: ±12 dB, the band range of the 10-band preset

    // Read the curve when the card opens; make one (only into an empty output chain) when there is none.
    onShownChanged: if (root.shown) EasyEffects.ensureEqualizer()
    Component.onCompleted: if (root.shown) EasyEffects.ensureEqualizer()

    component IconButton: RippleButton {
        id: iconButton
        property string iconName: ""
        property string ansiLabel: ""
        property bool on: false
        implicitWidth: Skin.ansi ? Math.max(32, iconButton.ansiLabel.length * 8 + 12) : 32
        implicitHeight: 30
        buttonRadius: Skin.pill
        colBackground: iconButton.on ? Skin.accent : "transparent"
        colBackgroundHover: iconButton.on ? Qt.lighter(Skin.accent, 1.08) : Skin.plateHover
        colRipple: Skin.ripple
        contentItem: Item {
            Rectangle {
                visible: Skin.ansi && !iconButton.on
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: Skin.outline
            }
            Text {
                id: ansiLbl
                visible: Skin.ansi
                anchors.centerIn: parent
                text: iconButton.ansiLabel
                textFormat: Text.PlainText
                font.family: Skin.fontMain
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.Bold
                color: iconButton.on ? Skin.accentInk : Skin.text
                renderType: Text.NativeRendering
            }
            MaterialSymbol {
                visible: !Skin.ansi
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: iconButton.iconName
                iconSize: Appearance.font.pixelSize.larger
                color: iconButton.on ? Skin.accentInk : Skin.text
            }
        }
    }

    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        MaterialSymbol {
            text: "graphic_eq"
            iconSize: Appearance.font.pixelSize.larger
            color: Skin.accent
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                text: Skin.say(Translation.tr("Equalizer"))
                font.family: Skin.fontMain
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Skin.text
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: Skin.say(root.ready ? Translation.tr("EasyEffects output · %1").arg(EasyEffects.equalizerPreset)
                    : Translation.tr("EasyEffects output"))
                font.family: Skin.fontMain
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Skin.subtext
            }
        }
        IconButton {
            iconName: "refresh"
            ansiLabel: "[↻]"
            onClicked: EasyEffects.refreshEqualizer()
        }
        IconButton {
            iconName: "power_settings_new"
            ansiLabel: EasyEffects.active ? "[on]" : "[off]"
            on: EasyEffects.active
            onClicked: EasyEffects.toggle()
        }
    }

    // Not ready: say why, in words, with the one thing that fixes it.
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.ready
        spacing: 10
        Item { Layout.fillHeight: true }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: Skin.subtext
            font.family: Skin.fontMain
            font.pixelSize: Appearance.font.pixelSize.small
            text: Skin.say(EasyEffects.equalizerLoading ? Translation.tr("Reading the equalizer…")
                : !EasyEffects.equalizerServerAvailable ? Translation.tr("EasyEffects is not running")
                : EasyEffects.equalizerError === "lsp_plugins_missing" ? Translation.tr("Linux Studio Plugins are missing")
                : EasyEffects.equalizerError === "plugin_not_found" ? Translation.tr("Add an Equalizer to EasyEffects output")
                : Translation.tr("The equalizer needs 10 bands"))
        }
        RippleButton {
            Layout.alignment: Qt.AlignHCenter
            visible: !EasyEffects.equalizerLoading && EasyEffects.equalizerPluginAvailable
            implicitHeight: 34
            implicitWidth: fixText.implicitWidth + 28
            buttonRadius: Skin.pill
            colBackground: Skin.accent
            colBackgroundHover: Qt.lighter(Skin.accent, 1.08)
            colRipple: Qt.lighter(Skin.accent, 1.16)
            onClicked: EasyEffects.configureTenBandEqualizer()
            contentItem: StyledText {
                id: fixText
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("Make it 10 bands")
                font.pixelSize: Appearance.font.pixelSize.small
                color: Skin.accentInk
            }
        }
        Item { Layout.fillHeight: true }
    }

    // The bands.
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.ready
        spacing: 4

        Repeater {
            model: root.ready ? 10 : 0
            ColumnLayout {
                id: band
                required property int index
                readonly property real gain: Number(EasyEffects.equalizerBands[band.index]?.gain ?? 0)
                readonly property real rise: Math.max(0, Math.min(1, (root.intro - 0.45 - band.index * 0.03) / 0.22)) // last band ends at 0.94
                Layout.fillWidth: true
                Layout.preferredWidth: 1 // equal columns, whatever the labels' widths
                Layout.fillHeight: true
                spacing: 4

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: (track.shownGain > 0 ? "+" : "") + track.shownGain.toFixed(1)
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    font.family: Skin.fontNumbers
                    color: Skin.subtext
                }

                Item {
                    id: track
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    // While dragging, the bar follows the hand; the gain is sent once on release.
                    property real dragGain: NaN
                    // On a preset the knobs travel to their new gains in a wave, left to right.
                    property real animGain: band.gain
                    Behavior on animGain {
                        enabled: root.sweeping
                        SequentialAnimation {
                            PauseAnimation { duration: band.index * 35 }
                            NumberAnimation { duration: 450; easing.type: Easing.OutBack }
                        }
                    }
                    readonly property real shownGain: isNaN(track.dragGain) ? track.animGain : track.dragGain
                    readonly property real knob: 24 // literal: a big knob, easy to grab
                    readonly property real travel: track.height - track.knob
                    readonly property real knobY: (1 - (track.shownGain + root.range) / (root.range * 2)) * track.travel
                    readonly property real shownY: track.travel - (track.travel - track.knobY) * band.rise

                    // A light that runs across the bands when a preset is picked.
                    Rectangle {
                        id: flash
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: track.knob + 6
                        height: parent.height
                        radius: width / 2
                        color: Skin.accent
                        opacity: 0
                        SequentialAnimation {
                            id: flashAnim
                            PauseAnimation { duration: band.index * 35 }
                            NumberAnimation { target: flash; property: "opacity"; to: 0.3; duration: 140; easing.type: Easing.OutQuad }
                            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 420; easing.type: Easing.InQuad }
                        }
                        Connections {
                            target: root
                            function onSweepChanged(): void { flashAnim.restart() }
                        }
                    }

                    // ANSi mode: character-cell stacked block column (█ lit / ░ dim)
                    Column {
                        id: ansiCol
                        visible: Skin.ansi
                        anchors.centerIn: parent
                        spacing: 2
                        readonly property int rows: 8
                        readonly property int litRows: Math.round(((track.shownGain + root.range) / (root.range * 2)) * ansiCol.rows * band.rise)
                        Repeater {
                            model: 8
                            Text {
                                required property int index
                                readonly property int rowFromBottom: 7 - index
                                readonly property bool lit: rowFromBottom < ansiCol.litRows
                                readonly property bool isHead: rowFromBottom === Math.max(0, ansiCol.litRows - 1) && ansiCol.litRows > 0
                                text: lit ? "██" : "░░"
                                textFormat: Text.PlainText
                                font.family: Skin.fontMain
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: isHead ? Font.Bold : Font.Normal
                                color: isHead ? Skin.text : (lit ? Skin.accent : Skin.outline)
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    // Non-ANSi: wide pill bar filled from the bottom up to the glowing knob
                    Rectangle {
                        id: bar
                        visible: !Skin.ansi
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: track.knob / 2
                        width: 12 // literal: the bar width, as in Serpantinum's bands
                        height: track.travel
                        radius: width / 2
                        color: Qt.alpha(Skin.text, 0.12) // the bar's groove, readable on glass and on solid plates
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: parent.height - track.shownY
                            radius: parent.radius
                            color: Skin.accent
                        }
                    }
                    Rectangle {
                        visible: !Skin.ansi
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: track.shownY
                        width: track.knob
                        height: track.knob
                        radius: width / 2
                        color: Skin.accent
                        border.width: 4
                        border.color: Skin.accentInk
                        // Glows and swells a little with the bass.
                        scale: 1 + 0.18 * root.bass
                        layer.enabled: root.shown && !Skin.ansi
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Skin.accent
                            shadowBlur: 1
                            shadowScale: 1.2 + 0.6 * root.bass
                            shadowOpacity: 0.2 + 0.8 * root.bass
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        preventStealing: true
                        function gainAt(y: real): real {
                            const t = 1 - (y - track.knob / 2) / Math.max(1, track.travel)
                            const g = t * root.range * 2 - root.range
                            return Math.round(Math.max(-root.range, Math.min(root.range, g)) * 2) / 2
                        }
                        onPressed: mouse => track.dragGain = gainAt(mouse.y)
                        onPositionChanged: mouse => { if (pressed) track.dragGain = gainAt(mouse.y) }
                        onReleased: mouse => {
                            EasyEffects.setEqualizerBand(band.index, gainAt(mouse.y))
                            track.dragGain = NaN
                        }
                        onCanceled: track.dragGain = NaN
                        onDoubleClicked: EasyEffects.setEqualizerBand(band.index, 0)
                        onWheel: wheel => EasyEffects.setEqualizerBand(band.index,
                            Math.max(-root.range, Math.min(root.range, band.gain + (wheel.angleDelta.y > 0 ? 0.5 : -0.5))))
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.labels[band.index]
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.family: Skin.fontNumbers
                    color: Skin.text
                }
            }
        }
    }

    // Presets.
    GridLayout {
        Layout.fillWidth: true
        opacity: Math.max(0, Math.min(1, (root.intro - 0.75) / 0.25))
        visible: root.ready
        columns: 4
        rowSpacing: 6
        columnSpacing: 6
        Repeater {
            model: root.presetNames
            RippleButton {
                id: preset
                required property string modelData
                readonly property bool selected: EasyEffects.equalizerPreset === preset.modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1 // equal columns, whatever the names' widths
                implicitHeight: 30
                buttonRadius: Skin.pill
                toggled: preset.selected
                colBackground: Skin.plate
                colBackgroundHover: Skin.plateHover
                colBackgroundToggled: Skin.accent
                colBackgroundToggledHover: Qt.lighter(Skin.accent, 1.08)
                colRipple: Skin.ripple
                onClicked: {
                    sweepTimer.restart()
                    root.sweep++
                    EasyEffects.applyEqualizerPreset(preset.modelData)
                }
                contentItem: StyledText {
                    horizontalAlignment: Text.AlignHCenter
                    text: Skin.ansi ? `[${Skin.say(Translation.tr(preset.modelData))}]` : Skin.say(Translation.tr(preset.modelData))
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: preset.selected ? Skin.accentInk : Skin.text
                }
            }
        }
    }
}
