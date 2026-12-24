pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// Home's way into every section: the library, a square cover each with its name and one line of how it is set under it,
// on the page itself. The order and the ones hidden are the sidebar's own. One Tab stop: arrows walk them, Enter opens.
Grid {
    id: root
    signal opened(string chapter, Item cover)
    // Off while Settings is put away: every card keeps what it said.
    property bool reading: true

    readonly property var chapters: PrismModel.homeChapters
    readonly property real gap: PrismTheme.dp(16)
    // The card the keys are on, or the one last opened.
    property int current: Math.max(0, root.chapters.indexOf(PrismState.openedChapter))
    // The card whose cover is on its way to a page or back from it: it leaves its frame empty.
    property string away: ""

    // As many as keep a cover between a hand's and a page's size.
    readonly property int across: Math.max(2, Math.min(8, Math.round((root.width + root.gap) / (PrismTheme.dp(136) + root.gap))))
    readonly property int cell: Math.floor((root.width + root.gap) / root.across - root.gap)
    columns: root.across
    columnSpacing: root.gap
    rowSpacing: PrismTheme.dp(18)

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
            readonly property bool pointed: area.containsMouse || card.activeFocus
            width: root.cell
            height: words.y + words.implicitHeight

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

            // The sleeve lifts a little under the hand; its place in the grid never moves.
            Rectangle {
                anchors.fill: art
                anchors.margins: -PrismTheme.dp(4)
                visible: card.activeFocus
                radius: art.radius + PrismTheme.dp(4)
                color: "transparent"
                border.width: PrismTheme.dp(2)
                border.color: IrisTone.spark
            }
            FolioSectionArt {
                id: art
                width: root.cell
                height: root.cell
                chapter: card.modelData
                reading: root.reading
                opacity: root.away === card.modelData ? 0 : 1
                // Pointed, the sleeve steps into shade and offers the way in.
                Rectangle {
                    anchors.fill: parent
                    color: PrismTheme.night
                    opacity: area.pressed ? 0.3 : area.containsMouse ? 0.16 : 0 // iris-literal: a hand's shade on a picture
                    Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                }
                PrismRound {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: PrismTheme.dp(8)
                    implicitWidth: PrismTheme.dp(30)
                    overArt: true
                    smoked: true
                    enabled: false
                    activeFocusOnTab: false
                    Accessible.ignored: true
                    glyph: "arrow_forward"
                    glyphSize: PrismTheme.dp(16)
                    opacity: area.containsMouse ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                }
            }
            Column {
                id: words
                y: art.height + PrismTheme.dp(9)
                width: card.width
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
                    color: PrismTheme.ink2
                    font.pixelSize: PrismTheme.small
                    elide: Text.ElideRight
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
