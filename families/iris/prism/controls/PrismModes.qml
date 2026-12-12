pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.iris.prism.core

Column {
    id: root
    property var choices: []
    property var current
    property bool wide: false
    signal picked(var value)
    property int pointed: -1
    spacing: PrismTheme.dp(10)

    readonly property bool drawn: root.choices.some(choice => (choice.sketch?.length ?? 0) > 0)
    readonly property real gap: PrismTheme.dp(8)
    readonly property real head: PrismTheme.dp(38)
    property real named: 0
    readonly property real aspect: root.wide ? 0.34 : 0.6
    readonly property real least: root.wide ? PrismTheme.dp(176) : root.drawn ? PrismTheme.dp(104) : PrismTheme.dp(140)
    readonly property real most: root.wide ? PrismTheme.dp(250) : root.drawn ? PrismTheme.dp(150) : PrismTheme.dp(210)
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
                function pick(): void { if (!card.chosen) root.picked(card.modelData.value) }
                readonly property bool awake: card.chosen || area.containsMouse || card.activeFocus
                readonly property color ink: card.chosen ? PrismTheme.inkSolid : PrismTheme.ink
                implicitWidth: root.cardWidth
                implicitHeight: root.drawn ? root.head + Math.round(card.width * root.aspect) : Math.max(PrismTheme.dp(82), root.named + PrismTheme.dp(54))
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

                ClippingRectangle {
                    anchors.fill: parent
                    radius: PrismTheme.dp(14)
                    color: card.chosen ? PrismTheme.solid : area.pressed ? PrismTheme.fillPress : area.containsMouse ? PrismTheme.fillHover : PrismTheme.fill
                    Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                    PrismSketch {
                        visible: card.sketched
                        y: root.head
                        width: parent.width
                        height: parent.height - y
                        shapes: card.sketched ? card.modelData.sketch : []
                        lit: card.chosen
                        awake: card.awake
                    }
                    PrismGlyph {
                        visible: !card.sketched
                        x: Math.round(parent.width - iconSize * 0.84)
                        y: Math.round(parent.height - iconSize * (root.drawn ? 0.9 : 0.8))
                        text: String(card.modelData.glyph ?? "radio_button_unchecked")
                        filled: true
                        iconSize: PrismTheme.dp(64)
                        color: card.chosen ? PrismTheme.accentSolid : card.awake ? PrismTheme.accent : Qt.alpha(card.ink, 0.16)
                        Behavior on color { ColorAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic } }
                    }
                }
                Rectangle {
                    visible: card.activeFocus
                    anchors.fill: parent
                    radius: PrismTheme.dp(14)
                    color: "transparent"
                    border.width: PrismTheme.dp(2)
                    border.color: PrismTheme.accent
                }
                PrismText {
                    id: words
                    x: PrismTheme.dp(12)
                    y: PrismTheme.dp(10)
                    width: card.width - x - (tick.visible ? PrismTheme.dp(32) : PrismTheme.dp(12))
                    text: Translation.tr(String(card.modelData.label ?? ""))
                    color: card.ink
                    font.pixelSize: root.drawn ? PrismTheme.small : PrismTheme.body
                    font.weight: Font.DemiBold
                    wrapMode: root.drawn ? Text.NoWrap : Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    onImplicitHeightChanged: root.named = Math.max(root.named, words.implicitHeight)
                }
                PrismGlyph {
                    id: tick
                    visible: card.chosen
                    x: card.width - width - PrismTheme.dp(9)
                    y: PrismTheme.dp(10)
                    text: "check"
                    iconSize: PrismTheme.dp(16)
                    color: card.ink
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
