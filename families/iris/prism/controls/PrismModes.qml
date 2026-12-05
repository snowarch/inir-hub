pragma ComponentBehavior: Bound
import QtQuick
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
                implicitWidth: root.cardWidth
                implicitHeight: root.drawn ? picture.height + PrismTheme.dp(50) : Math.max(PrismTheme.dp(52), words.implicitHeight + PrismTheme.dp(18))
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
                    radius: PrismTheme.dp(14)
                    color: card.chosen ? PrismTheme.solid : area.pressed ? PrismTheme.fillPress : area.containsMouse ? PrismTheme.fillHover : PrismTheme.fill
                    border.width: card.activeFocus ? PrismTheme.dp(2) : 0
                    border.color: PrismTheme.accent
                    Behavior on color { ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                }
                Item {
                    id: picture
                    visible: root.drawn
                    x: PrismTheme.dp(10)
                    y: PrismTheme.dp(10)
                    width: card.width - PrismTheme.dp(20)
                    height: root.drawn ? Math.round(width * root.aspect) : 0
                    PrismSketch {
                        anchors.fill: parent
                        shapes: card.sketched ? card.modelData.sketch : []
                        lit: card.chosen
                        scale: area.pressed ? 0.96 : 1
                        Behavior on scale { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                    }
                    PrismGlyph {
                        visible: !card.sketched
                        anchors.centerIn: parent
                        text: String(card.modelData.glyph ?? "tune")
                        iconSize: PrismTheme.dp(26)
                        color: card.chosen ? PrismTheme.inkSolid : PrismTheme.ink2
                    }
                }
                Rectangle {
                    id: disc
                    visible: !root.drawn
                    x: PrismTheme.dp(8)
                    anchors.verticalCenter: parent.verticalCenter
                    width: PrismTheme.dp(36)
                    height: width
                    radius: width / 2
                    color: card.chosen ? PrismTheme.accent : PrismTheme.fillPress
                    Behavior on color { ColorAnimation { duration: PrismTheme.ms(180); easing.type: Easing.OutCubic } }
                    PrismGlyph {
                        anchors.centerIn: parent
                        text: String(card.modelData.glyph ?? "radio_button_unchecked")
                        filled: card.chosen
                        iconSize: PrismTheme.dp(18)
                        color: card.chosen ? PrismTheme.inkAccent : PrismTheme.ink2
                    }
                }
                PrismText {
                    id: words
                    x: root.drawn ? PrismTheme.dp(12) : disc.x + disc.width + PrismTheme.dp(10)
                    width: card.width - x - PrismTheme.dp(12)
                    y: root.drawn ? picture.y + picture.height + PrismTheme.dp(9) : Math.round((card.height - height) / 2)
                    text: Translation.tr(String(card.modelData.label ?? ""))
                    color: card.chosen ? PrismTheme.inkSolid : PrismTheme.ink
                    font.pixelSize: root.drawn ? PrismTheme.small : PrismTheme.body
                    font.weight: root.drawn ? Font.DemiBold : Font.Medium
                    wrapMode: root.drawn ? Text.NoWrap : Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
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
