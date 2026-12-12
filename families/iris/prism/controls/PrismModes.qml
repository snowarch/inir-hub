pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.glyph
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.fx
import "../../settings/IrisSketches.js" as Sketches

// A few choices as cards: each shows what it does (the screen with the thing in its place, the path it moves along, the
// design's panes) in its own dark well, its name under it. The chosen one takes the accent's wash and its check.

Column {
    id: root
    property var choices: []
    property var current
    property bool wide: false
    signal picked(var value)
    property int pointed: -1
    spacing: PrismTheme.dp(10)

    // The key these choices set: a place, an edge or a movement is drawn as what it does.
    property string path: ""
    readonly property url wallpaper: Wallpapers.stillUrlFor(String(Wallpapers.effectiveWallpaperPath ?? ""))
    function placeOf(choice: var): var { return (choice.sketch?.length ?? 0) > 0 ? null : Sketches.scene(root.path, choice.value) }
    function pathOf(choice: var): var {
        if (root.path === "iris.appearance.theme.curve")
            return Sketches.bezierPath(IrisStyle.curves[choice.value] ?? Array.from(Config.options?.iris?.appearance?.theme?.curvePoints ?? IrisStyle.curves.expressive))
        const style = root.path === "iris.appearance.morph" ? IrisStyle.morphStyles[choice.value] : null
        return !style ? [] : style.curve ? Sketches.bezierPath(IrisStyle.directCurve) : Sketches.springPath(style.emerge.response, style.emerge.bounce ?? 0, 2.4)
    }

    readonly property real gap: PrismTheme.dp(10)
    readonly property real inset: PrismTheme.dp(5)
    readonly property real aspect: root.wide ? 0.34 : 0.62
    readonly property real least: root.wide ? PrismTheme.dp(176) : PrismTheme.dp(112)
    readonly property real most: root.wide ? PrismTheme.dp(250) : PrismTheme.dp(168)
    property real named: PrismTheme.dp(16)
    readonly property int fit: Math.max(1, Math.floor((root.width + root.gap) / (root.least + root.gap)))
    readonly property int across: Math.max(1, Math.ceil(root.choices.length / Math.ceil(root.choices.length / root.fit)))
    readonly property real filled: Math.floor((root.width - root.gap * (root.across - 1)) / root.across)
    readonly property real cardWidth: root.choices.length > root.across ? root.filled : Math.min(root.most, root.filled)
    readonly property int chosen: root.choices.findIndex(choice => JSON.stringify(choice.value) === JSON.stringify(root.current))
    readonly property int shown: root.pointed >= 0 ? root.pointed : root.chosen

    function step(from: int, by: int): void {
        const to = from + by
        if (to < 0 || to >= root.choices.length) return
        cards.itemAt(to)?.forceActiveFocus()
    }

    // All hands sample the same still. Keep the lit marks when there is no wallpaper.
    Image {
        id: sample
        visible: false
        width: Math.max(1, root.cardWidth - 2 * root.inset)
        height: Math.round(width * root.aspect)
        source: root.path === "appearance.glyph.hand" && root.visible ? root.wallpaper : ""
        sourceSize.width: PrismTheme.dp(420)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Grid {
        columns: root.across
        spacing: root.gap
        Repeater {
            id: cards
            model: root.choices
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property bool chosen: card.index === root.chosen
                readonly property bool sketched: (card.modelData.sketch?.length ?? 0) > 0
                readonly property var place: root.placeOf(card.modelData)
                readonly property var course: root.pathOf(card.modelData)
                // A material is shown as a sheet of itself over the person's wallpaper.
                readonly property bool sheet: !card.sketched && card.modelData.swatch !== undefined && card.modelData.swatch !== null
                function pick(): void { if (!card.chosen) root.picked(card.modelData.value) }
                readonly property bool awake: area.containsMouse || card.activeFocus
                implicitWidth: root.cardWidth
                implicitHeight: well.height + root.inset + Math.ceil(root.named) + PrismTheme.dp(18)
                activeFocusOnTab: true
                Accessible.role: Accessible.RadioButton
                Accessible.name: words.text
                Accessible.checked: card.chosen
                Accessible.onPressAction: card.pick()
                Keys.onReturnPressed: card.pick()
                Keys.onSpacePressed: card.pick()
                Keys.onLeftPressed: root.step(card.index, -1)
                Keys.onRightPressed: root.step(card.index, 1)
                Keys.onUpPressed: root.step(card.index, -root.across)
                Keys.onDownPressed: root.step(card.index, root.across)
                onActiveFocusChanged: {
                    if (card.activeFocus) root.pointed = card.index
                    else if (root.pointed === card.index && !area.containsMouse) root.pointed = -1
                }

                Rectangle {
                    anchors.fill: parent
                    radius: PrismTheme.dp(15)
                    color: area.pressed ? PrismTheme.fillPress : card.awake ? PrismTheme.fillHover : PrismTheme.fill
                    Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                }
                // Chosen, the accent rises from the card's foot, where its name stands.
                Rectangle {
                    anchors.fill: parent
                    radius: PrismTheme.dp(15)
                    opacity: card.chosen ? 1 : 0
                    visible: opacity > 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: PrismTheme.wash(PrismTheme.accent) }
                        GradientStop { position: 1; color: Qt.alpha(PrismTheme.accent, 0.46) } // iris-literal: the chosen card's foot
                    }
                    Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(200); easing.type: Easing.OutCubic } }
                }
                // The picture's own well, the night in every scheme as the screen it stands for.
                ClippingRectangle {
                    id: well
                    x: root.inset
                    y: root.inset
                    width: card.width - 2 * root.inset
                    height: Math.round(width * root.aspect)
                    radius: PrismTheme.dp(10)
                    color: PrismTheme.night
                    Image {
                        visible: card.place !== null || card.sheet
                        anchors.fill: parent
                        source: visible ? root.wallpaper : ""
                        sourceSize.width: PrismTheme.dp(240)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: card.sheet ? 1 : 0.5
                    }
                    Loader {
                        active: card.sheet
                        x: Math.round(well.width * 0.2)
                        y: Math.round(well.height * 0.24)
                        width: well.width
                        height: well.height
                        sourceComponent: Rectangle {
                            id: body
                            readonly property color words: PrismTheme.lum(body.color) > 0.5 ? PrismTheme.night : PrismTheme.paper
                            radius: PrismTheme.dp(9)
                            color: card.modelData.swatch
                            border.width: 1
                            border.color: Qt.alpha(body.words, 0.09)
                            Column {
                                x: Math.round(well.width * 0.12)
                                y: Math.round(well.height * 0.17)
                                spacing: PrismTheme.dp(5)
                                Repeater {
                                    model: [0.34, 0.5, 0.42]
                                    Rectangle {
                                        required property real modelData
                                        required property int index
                                        width: Math.round(well.width * modelData)
                                        height: PrismTheme.dp(index === 0 ? 5 : 4)
                                        radius: height / 2
                                        color: index === 2 ? PrismTheme.glow : Qt.alpha(body.words, index === 0 ? 0.9 : 0.36)
                                    }
                                }
                            }
                        }
                    }
                    PrismSketch {
                        visible: card.sketched || card.place !== null
                        anchors.fill: parent
                        anchors.margins: card.sketched ? PrismTheme.dp(7) : 0
                        shapes: card.sketched ? card.modelData.sketch : card.place ?? []
                    }
                    Loader {
                        anchors.fill: parent
                        active: card.course.length > 0
                        sourceComponent: PrismPath { points: card.course; running: card.awake }
                    }
                    Loader {
                        anchors.fill: parent
                        active: sample.status === Image.Ready
                        sourceComponent: GlyphHand {
                            source: sample
                            value: card.modelData.value
                            tint: PrismTheme.accent
                        }
                    }
                    Loader {
                        anchors.fill: parent
                        active: sample.status !== Image.Ready && !card.sketched && !card.sheet && card.place === null && card.course.length === 0
                        sourceComponent: PrismLight {
                            night: true
                            glyph: String(card.modelData.glyph ?? "radio_button_unchecked")
                            seed: 0.2 + card.index * 0.37
                            centre: Qt.point(0.5, 0.54)
                            reach: 0.92
                            awake: card.chosen || card.awake
                        }
                    }
                }
                Rectangle {
                    visible: card.activeFocus
                    anchors.fill: parent
                    radius: PrismTheme.dp(15)
                    color: "transparent"
                    border.width: PrismTheme.dp(2)
                    border.color: PrismTheme.accent
                }
                PrismText {
                    id: words
                    x: PrismTheme.dp(11)
                    y: well.y + well.height + PrismTheme.dp(8)
                    width: card.width - x - (tick.visible ? PrismTheme.dp(30) : PrismTheme.dp(9))
                    text: Translation.tr(String(card.modelData.label ?? ""))
                    color: card.chosen || card.awake ? PrismTheme.ink : PrismTheme.ink2
                    font.pixelSize: PrismTheme.small
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    onImplicitHeightChanged: root.named = Math.max(root.named, words.implicitHeight)
                }
                Rectangle {
                    id: tick
                    visible: card.chosen
                    x: card.width - width - PrismTheme.dp(9)
                    y: words.y + Math.round((Math.min(words.height, PrismTheme.dp(16)) - height) / 2)
                    width: PrismTheme.dp(17)
                    height: width
                    radius: width / 2
                    color: PrismTheme.accent
                    PrismGlyph {
                        anchors.centerIn: parent
                        text: "check"
                        glyphWeight: Font.Bold
                        iconSize: PrismTheme.dp(13)
                        color: PrismTheme.inkAccent
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: {
                        if (area.containsMouse) root.pointed = card.index
                        else if (root.pointed === card.index && !card.activeFocus) root.pointed = -1
                    }
                    onClicked: card.pick()
                }
            }
        }
    }

    Item {
        width: root.width
        height: childrenRect.height
        visible: root.choices.some(choice => String(choice.detail ?? "").length > 0)
        Repeater {
            model: root.choices
            delegate: PrismText {
                required property var modelData
                required property int index
                width: root.width
                text: Translation.tr(String(modelData.detail ?? ""))
                color: PrismTheme.ink2
                font.pixelSize: PrismTheme.small
                wrapMode: Text.WordWrap
                opacity: root.shown === index ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
            }
        }
    }
}
