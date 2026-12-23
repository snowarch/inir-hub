pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// Home's way into every section: a card each, its cover drawn as the section stands now, its name and one line of how
// it is set. The order and the ones hidden are the sidebar's own. One Tab stop: arrows walk the cards, Enter opens.
GridLayout {
    id: root
    signal opened(string chapter, Item cover)
    // Off while Settings is put away: every card keeps what it said.
    property bool reading: true

    readonly property var chapters: PrismModel.homeChapters
    readonly property real gap: PrismTheme.dp(12)
    // The card the keys are on, or the one last opened.
    property int current: Math.max(0, root.chapters.indexOf(PrismState.openedChapter))
    // The card whose cover is on its way to a page or back from it: it leaves its frame empty.
    property string away: ""

    readonly property int across: root.width >= PrismTheme.dp(600) ? 3 : root.width >= PrismTheme.dp(380) ? 2 : 1
    // A last line short of cards shares the whole width, so no card is left beside a hole.
    readonly property int tail: root.chapters.length % root.across
    columns: root.across * Math.max(1, root.tail)
    columnSpacing: root.gap
    rowSpacing: root.gap

    function cardOf(chapter: string): Item { return cards.itemAt(root.chapters.indexOf(chapter)) }
    function walk(to: int): void {
        if (to < 0 || to >= root.chapters.length) return
        root.current = to
        cards.itemAt(to)?.forceActiveFocus(Qt.TabFocusReason)
    }

    Repeater {
        id: cards
        model: root.chapters
        delegate: Item {
            id: card
            required property string modelData
            required property int index
            readonly property alias cover: art
            readonly property real pad: PrismTheme.dp(6)
            readonly property bool last: root.tail > 0 && card.index >= root.chapters.length - root.tail
            readonly property int share: card.last ? root.across : Math.max(1, root.tail)
            Layout.columnSpan: card.share
            Layout.preferredWidth: Math.floor((root.width + root.gap) * card.share / root.columns - root.gap)
            Layout.fillHeight: true
            implicitHeight: art.height + words.implicitHeight + card.pad + PrismTheme.dp(21)

            activeFocusOnTab: activeFocus || card.index === root.current
            Accessible.role: Accessible.Link
            Accessible.name: name.text
            Accessible.description: state.text
            Accessible.onPressAction: card.open()
            Keys.onReturnPressed: card.open()
            Keys.onEnterPressed: card.open()
            Keys.onSpacePressed: card.open()
            Keys.onLeftPressed: root.walk(card.index - 1)
            Keys.onRightPressed: root.walk(card.index + 1)
            Keys.onUpPressed: root.walk(card.index - root.across)
            Keys.onDownPressed: root.walk(card.index + root.across)
            onActiveFocusChanged: if (card.activeFocus) root.current = card.index
            function open(): void {
                root.current = card.index
                root.opened(card.modelData, art)
            }

            FolioSlab {
                anchors.fill: parent
                radius: PrismTheme.rowRadius
                pointed: area.containsMouse
                pressed: area.pressed
                keyed: card.activeFocus
            }
            FolioSectionArt {
                id: art
                x: card.pad
                y: card.pad
                width: card.width - 2 * card.pad
                height: Math.round(PrismTheme.dp(root.across === 1 ? 124 : 104))
                chapter: card.modelData
                reading: root.reading
                opacity: root.away === card.modelData ? 0 : 1
            }
            Column {
                id: words
                x: PrismTheme.dp(14)
                y: art.y + art.height + PrismTheme.dp(9)
                width: card.width - 2 * x
                spacing: PrismTheme.dp(1)
                PrismText {
                    id: name
                    width: parent.width
                    text: Translation.tr(PrismModel.captionOf(PrismModel.chapterById(card.modelData)))
                    font.pixelSize: PrismTheme.row
                    font.weight: Font.DemiBold
                    // A long language takes another line and its whole row grows with it.
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                PrismText {
                    id: state
                    readonly property var retained: ({ says: "" })
                    width: parent.width
                    text: {
                        if (root.reading) state.retained.says = PrismModel.chapterSays(card.modelData)
                        return state.retained.says
                    }
                    color: IrisTone.spark
                    font.pixelSize: PrismTheme.small
                    font.weight: Font.Medium
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: card.open()
            }
        }
    }
}
