import QtQuick
import QtQuick.Effects
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// The sidebar is a map before it is a list: a line per chapter, the one you are in open on its pages by name, and under
// the page you are on its parts. One grid for every name, one colour and one mark at a time: nothing else is drawn.
Item {
    id: root
    // A pinned row opens its page with the row lit.
    signal reach(var row)
    // Enter in the search: the page takes its first hit.
    signal searchEntered()
    property alias search: searchField
    // The body's corner radius: the list's fade meets the body's lower left corner.
    property real corner: 0
    // The open page's parts (its groups' names) under its line, and those the page shows now; a press goes to one.
    property var subsections: []
    property var reading: []
    signal pickGroup(string title)
    // Narrow room: the sidebar stands as a column of chapter marks, and a mark (or the search) opens the whole map over
    // the page until a page is chosen.
    property bool compact: false
    property bool peeking: false
    readonly property bool full: !root.compact || root.peeking
    FontMetrics { id: titles; font.family: PrismTheme.fontMain; font.pixelSize: PrismTheme.row; font.weight: Font.DemiBold }
    // Leave room for the disclosure even at rest. Longer translations can borrow a little of the page.
    readonly property real fullWidth: {
        const font = titles.font
        const widest = Math.max(0, ...PrismModel.groups.map(name => titles.advanceWidth(Translation.tr(name))))
        return Math.min(PrismTheme.dp(306), Math.max(PrismTheme.dp(260), Math.ceil(widest) + 2 * root.side + root.step + PrismTheme.dp(34)))
    }
    function visit(page: string): void {
        root.peeking = false
        PrismState.go(page)
    }
    readonly property real thinWidth: PrismTheme.dp(64)
    onCompactChanged: if (!root.compact) root.peeking = false
    function peekAt(caption: string): void {
        root.peeking = true
        if (caption.length === 0) return
        PrismState.fold(caption, true)
        // The narrow rail and the open map scroll independently. Bring the requested chapter into view.
        const chapter = chapters.itemAt(chapters.model.indexOf(caption))
        if (chapter) {
            revealLater.stop()
            slide.stop()
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, chapter.y - PrismTheme.dp(12)))
        }
    }
    // A chapter stands open when the person opened it, or while it holds the page on screen and they have not shut it.
    function chapterOpen(caption: string, here: bool): bool {
        const said = PrismState.unfolded[caption]
        return said === undefined ? PrismState.everyPage || here : said === true
    }
    // The open page's place in the map (its `line` is what the list scrolls to).
    property var opened: null
    function reveal(item: Item, below: real): void {
        if (!item || !root.full) return
        const top = item.mapToItem(flick.contentItem, 0, 0).y
        const end = top + item.height + below
        const room = flick.height - PrismTheme.dp(28)
        let to = flick.contentY
        if (top < flick.contentY + PrismTheme.dp(12)) to = top - PrismTheme.dp(12)
        else if (end > flick.contentY + room) to = Math.min(top - PrismTheme.dp(12), end - room)
        to = Math.max(0, Math.min(flick.contentHeight - flick.height, to))
        if (Math.abs(to - flick.contentY) < 1) return
        slide.to = to
        slide.restart()
    }
    NumberAnimation { id: slide; target: flick; property: "contentY"; duration: PrismTheme.ms(300); easing.type: Easing.OutCubic }
    Timer {
        id: revealLater
        interval: PrismTheme.ms(260)
        // The page and as much of its outline as fits in most of the list (Island's sixteen parts opened under the
        // fold, out of sight): the outline is how a long page is found.
        onTriggered: root.reveal(root.opened?.line ?? null, root.subsections.length > 1
            ? Math.min(root.subsections.length * PrismTheme.dp(25) + PrismTheme.dp(8), flick.height * 0.6) : 0)
    }
    Connections {
        target: PrismState
        function onPageChanged() {
            root.peeking = false
            // A page opened from elsewhere opens its chapter, even one shut by hand.
            PrismState.unshut(String(PrismModel.page(PrismState.page)?.group ?? ""))
            // Home has no line in the list: the list goes back to its top.
            if (PrismState.page !== "general") return
            root.opened = null
            slide.to = 0
            slide.restart()
        }
    }
    readonly property real side: PrismTheme.dp(12)
    // Where a chapter's name and a page's mark start: the chapter's mark stands left of it, its pages' marks under it.
    readonly property real step: PrismTheme.dp(39)

    // Opened over the page from the narrow column: a sheet of its own, so the page does not read through it.
    Rectangle {
        anchors.fill: parent
        visible: root.compact && root.peeking
        color: PrismTheme.canvas
        topLeftRadius: root.corner
        bottomLeftRadius: root.corner
        Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            color: PrismTheme.line
        }
    }

    Item {
        id: wholeMap
        anchors.fill: parent
        opacity: root.full ? 1 : 0
        visible: opacity > 0
        enabled: root.full
        Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }

    // The search and the person stay put; only the map scrolls under them.
    Column {
        id: head
        z: 1
        x: root.side
        width: root.width - 2 * root.side
        spacing: 0
        Item { width: 1; height: PrismTheme.dp(18) }
        PrismField {
            id: searchField
            width: head.width
            height: PrismTheme.dp(36)
            glyph: "search"
            searchMode: true
            placeholder: Translation.tr("Search settings")
            text: PrismState.query
            onEdited: text => PrismState.query = text
            onCommitted: text => PrismState.query = text
            onEntered: text => { PrismState.query = text; root.searchEntered() }
            // The search's index is made as the field takes focus, so the first key finds it ready.
            Connections {
                target: searchField.input
                function onActiveFocusChanged() { if (searchField.input.activeFocus) PrismModel.searchIndex() }
            }
            // A search ended from elsewhere (a page picked, an answer opened) empties the field though it holds the focus.
            Connections {
                target: PrismState
                function onQueryChanged() { if (searchField.input.text !== PrismState.query) searchField.input.text = PrismState.query }
            }
        }
        Item { width: 1; height: PrismTheme.dp(10) }
        // Home is the person's: their picture and name open it, on the same grid as the chapters under it.
        Item {
            id: you
            readonly property bool current: !PrismState.searching && PrismState.page === "general"
            width: head.width
            height: PrismTheme.dp(44)
            PrismFade {
                anchors.fill: parent
                radius: PrismTheme.dp(8)
                far: 1
                tone: youArea.pressed ? PrismTheme.fillPress : you.current ? PrismTheme.wash(PrismTheme.navHue)
                    : youArea.containsMouse ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
                border.width: youArea.activeFocus ? 1 : 0
                border.color: PrismTheme.navVoice
            }
            PrismAvatar {
                id: face
                x: PrismTheme.dp(5)
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: PrismTheme.dp(28)
            }
            Column {
                x: root.step
                width: parent.width - x - PrismTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0
                PrismText {
                    width: parent.width
                    text: face.name.length > 0 ? face.name : Translation.tr("Home")
                    color: PrismTheme.ink
                    font.pixelSize: PrismTheme.row
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                PrismText {
                    width: parent.width
                    visible: face.name.length > 0
                    text: Translation.tr("Home")
                    color: PrismTheme.ink2
                    font.pixelSize: PrismTheme.small
                }
            }
            MouseArea {
                id: youArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.PageTab
                Accessible.name: Translation.tr("Home")
                Accessible.selected: you.current
                Accessible.onPressAction: root.visit("general")
                activeFocusOnTab: true
                Keys.onReturnPressed: root.visit("general")
                Keys.onSpacePressed: root.visit("general")
                onClicked: root.visit("general")
            }
        }
        Item { width: 1; height: PrismTheme.dp(4) }
    }

    Flickable {
        id: flick
        // On a whole pixel: over glass the list is drawn through a layer, and a layer at a half pixel blurs its text.
        y: Math.ceil(head.height)
        height: parent.height - y
        width: parent.width
        contentHeight: column.implicitHeight + PrismTheme.dp(28)
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        // Over glass the rows fade out through a mask: a band of the fill would stand darker than the glass.
        layer.enabled: listEdge.active
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: listEdge.mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Column {
            id: column
            x: root.side
            width: root.width - 2 * root.side
            spacing: 0

            // Pinned rows are the person's own chapter, under Home: what they come back to stands first.
            Column {
                id: pinned
                width: column.width
                readonly property var rows: PrismModel.pinnedRows()
                visible: pinned.rows.length > 0
                Item {
                    width: pinned.width
                    height: PrismTheme.dp(30)
                    PrismGlyph {
                        x: PrismTheme.dp(9)
                        width: PrismTheme.dp(20)
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                        text: "keep"
                        iconSize: PrismTheme.dp(17)
                        color: PrismTheme.ink2
                    }
                    PrismText {
                        x: root.step
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Pinned")
                        color: PrismTheme.ink
                        font.pixelSize: PrismTheme.row
                        font.weight: Font.DemiBold
                    }
                }
                Repeater {
                    model: ScriptModel { objectProp: "key"; values: pinned.rows }
                    delegate: PrismNavItem {
                        id: pinLine
                        required property var modelData
                        width: pinned.width
                        step: root.step
                        text: Translation.tr(modelData.label)
                        trailing: "close"
                        onFocused: { revealLater.stop(); root.reveal(pinLine, 0) }
                        onClicked: { root.peeking = false; root.reach(modelData) }
                        onTrailingClicked: PrismModel.togglePin(modelData)
                    }
                }
                Item { width: 1; height: PrismTheme.dp(6) }
            }

            Repeater {
                id: chapters
                // Home has its own place above; every other chapter with its pages.
                model: PrismModel.groups.filter(group => group.length > 0)
                delegate: Column {
                    id: group
                    required property string modelData
                    required property int index
                    readonly property var pages: PrismModel.inGroup(group.modelData)
                    readonly property string chapter: String(group.pages[0]?.chapter ?? "")
                    readonly property color tone: PrismModel.chapterTone(group.chapter)
                    readonly property color voice: PrismTheme.inkOf(group.tone)
                    readonly property bool here: !PrismState.searching && group.pages.some(page => page.pageId === PrismState.page)
                    // A chapter that is one page of its own name (Community Hub) is that page's line, nothing to open.
                    readonly property bool leaf: group.pages.length === 1 && group.pages[0].name === group.modelData
                    readonly property bool open: !group.leaf && root.chapterOpen(group.modelData, group.here)
                    function flip(): void { PrismState.fold(group.modelData, !group.open) }
                    width: column.width
                    visible: group.pages.length > 0

                    PrismNavItem {
                        id: leafLine
                        visible: group.leaf
                        width: group.width
                        step: root.step
                        implicitHeight: PrismTheme.dp(32)
                        glyph: group.pages[0]?.glyph ?? "circle"
                        tone: group.tone
                        text: Translation.tr(group.modelData)
                        current: group.here
                        onCurrentChanged: if (leafLine.current) { root.opened = leafPlace; revealLater.restart() }
                        onFocused: { revealLater.stop(); root.reveal(leafLine, 0) }
                        onClicked: root.visit(String(group.pages[0]?.pageId ?? ""))
                        QtObject { id: leafPlace; readonly property Item line: leafLine }
                    }

                    // The chapter's own line. Folded over the page you are on, it is the place you are.
                    Item {
                        id: chapterLine
                        visible: !group.leaf
                        readonly property bool engaged: chapterArea.containsMouse || chapterArea.activeFocus
                        readonly property bool holds: group.here && !group.open
                        width: group.width
                        height: PrismTheme.dp(32)
                        PrismFade {
                            anchors.fill: parent
                            radius: PrismTheme.dp(8)
                            far: 1
                            tone: chapterArea.pressed ? PrismTheme.fillPress : chapterLine.holds ? PrismTheme.wash(group.tone)
                                : chapterLine.engaged ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
                            border.width: chapterArea.activeFocus ? 1 : 0
                            border.color: group.voice
                        }
                        PrismGlyph {
                            x: PrismTheme.dp(9)
                            anchors.verticalCenter: parent.verticalCenter
                            width: PrismTheme.dp(20)
                            horizontalAlignment: Text.AlignHCenter
                            text: PrismModel.chapterGlyph(group.chapter)
                            iconSize: PrismTheme.dp(18)
                            filled: group.here
                            color: group.here ? group.voice : chapterLine.engaged ? PrismTheme.ink : PrismTheme.ink2
                            Behavior on color { enabled: !Recolour.moving; ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                        }
                        PrismText {
                            x: root.step
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - x - PrismTheme.dp(chapterLine.engaged ? 32 : 10)
                            text: Translation.tr(group.modelData)
                            color: PrismTheme.ink
                            font.pixelSize: PrismTheme.row
                            font.weight: group.here ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }
                        PrismGlyph {
                            anchors.right: parent.right
                            anchors.rightMargin: PrismTheme.dp(8)
                            anchors.verticalCenter: parent.verticalCenter
                            text: "keyboard_arrow_down"
                            iconSize: PrismTheme.dp(18)
                            rotation: group.open ? 180 : 0
                            Behavior on rotation {
                                enabled: PrismTheme.motion
                                NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic }
                            }
                            color: PrismTheme.ink2
                            opacity: chapterLine.engaged ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                            id: chapterArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            Accessible.role: Accessible.Button
                            Accessible.name: Translation.tr(group.modelData)
                            Accessible.description: group.open ? Translation.tr("Open") : Translation.tr("Folded")
                            Accessible.onPressAction: group.flip()
                            activeFocusOnTab: true
                            onActiveFocusChanged: if (activeFocus) { revealLater.stop(); root.reveal(chapterLine, 0) }
                            Keys.onReturnPressed: group.flip()
                            Keys.onSpacePressed: group.flip()
                            Keys.onRightPressed: if (!group.open) group.flip()
                            Keys.onLeftPressed: if (group.open) group.flip()
                            onClicked: group.flip()
                        }
                    }

                    // The chapter's pages, on the same line as its name.
                    Item {
                        id: body
                        visible: !group.leaf && body.height > 0
                        width: group.width
                        height: group.open ? pageList.implicitHeight : 0
                        clip: true
                        Behavior on height {
                            enabled: PrismTheme.motion
                            NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic }
                        }
                        Column {
                            id: pageList
                            width: body.width
                            topPadding: PrismTheme.dp(1)
                            bottomPadding: PrismTheme.dp(8)
                            Repeater {
                                model: group.leaf ? [] : group.pages
                                delegate: Column {
                                    id: place
                                    required property var modelData
                                    readonly property bool current: !PrismState.searching && PrismState.page === place.modelData.pageId
                                    onCurrentChanged: if (place.current) { root.opened = place; revealLater.restart() }
                                    Component.onCompleted: if (place.current) { root.opened = place; revealLater.restart() }
                                    width: pageList.width
                                    readonly property Item line: navLine
                                    PrismNavItem {
                                        id: navLine
                                        width: place.width
                                        step: root.step
                                        tone: group.tone
                                        text: Translation.tr(place.modelData.name)
                                        current: place.current
                                        off: PrismModel.isOff(place.modelData.pageId)
                                        onFocused: { revealLater.stop(); root.reveal(navLine, 0) }
                                        onClicked: root.visit(place.modelData.pageId)
                                    }
                                    // The open page's parts, a step in and a size down; the one being read is in ink.
                                    Item {
                                        id: parts
                                        readonly property bool open: place.current && group.open && root.subsections.length > 1
                                        readonly property real at: root.step + PrismTheme.dp(4)
                                        width: place.width
                                        height: parts.open ? partList.implicitHeight : 0
                                        clip: true
                                        Behavior on height { NumberAnimation { duration: PrismTheme.ms(220); easing.type: Easing.OutCubic } }
                                        Column {
                                            id: partList
                                            width: parts.width
                                            topPadding: PrismTheme.dp(2)
                                            bottomPadding: PrismTheme.dp(6)
                                            Repeater {
                                                model: parts.open ? root.subsections : []
                                                delegate: Item {
                                                    id: part
                                                    required property string modelData
                                                    readonly property bool here: root.reading[0] === part.modelData
                                                    width: partList.width
                                                    height: Math.max(PrismTheme.dp(25), partName.implicitHeight + PrismTheme.dp(8))
                                                    PrismFade {
                                                        x: parts.at
                                                        width: parent.width - x
                                                        height: parent.height
                                                        radius: PrismTheme.dp(8)
                                                        far: 1
                                                        tone: partArea.pressed ? PrismTheme.fillPress : partArea.containsMouse ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
                                                        border.width: partArea.activeFocus ? 1 : 0
                                                        border.color: PrismTheme.navVoice
                                                    }
                                                    PrismText {
                                                        id: partName
                                                        x: parts.at + PrismTheme.dp(10)
                                                        width: parent.width - x - PrismTheme.dp(8)
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: Translation.tr(part.modelData)
                                                        color: part.here || partArea.containsMouse || partArea.activeFocus ? PrismTheme.ink : PrismTheme.ink2
                                                        font.pixelSize: PrismTheme.small
                                                        font.weight: Font.Medium
                                                        Behavior on color { enabled: !Recolour.moving; ColorAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                                                        wrapMode: Text.WordWrap
                                                        maximumLineCount: 2
                                                        elide: Text.ElideRight
                                                    }
                                                    MouseArea {
                                                        id: partArea
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        Accessible.role: Accessible.Link
                                                        function visit(): void { root.peeking = false; root.pickGroup(part.modelData) }
                                                        Accessible.name: Translation.tr(part.modelData)
                                                        Accessible.onPressAction: partArea.visit()
                                                        activeFocusOnTab: activeFocus || parts.open
                                                        onActiveFocusChanged: if (activeFocus) { revealLater.stop(); root.reveal(part, 0) }
                                                        Keys.onReturnPressed: partArea.visit()
                                                        Keys.onSpacePressed: partArea.visit()
                                                        onClicked: partArea.visit()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Every chapter open at once, or folded back to the rule: what was opened or shut by hand is let go.
            Item { width: 1; height: PrismTheme.dp(8) }
            PrismNavItem {
                id: everyLine
                objectName: "everyPage"
                width: column.width
                step: root.step
                quiet: true
                text: PrismState.everyPage ? Translation.tr("Fold to sections") : Translation.tr("Show every page")
                onFocused: { revealLater.stop(); root.reveal(everyLine, 0) }
                onClicked: {
                    PrismState.unfolded = ({})
                    PrismState.everyPage = !PrismState.everyPage
                }
            }
        }
    }

    // The list fades where it meets the column's ends: into the fill over a solid body, through the mask over glass.
    IrisScrollEdge {
        id: listEdge
        flick: flick
        anchors.fill: flick
        blurs: false
        // A Rectangle clamps each corner to half its height.
        reach: Math.max(PrismTheme.dp(24), 2 * root.corner)
        headReach: PrismTheme.dp(24)
        veil: PrismTheme.glass && !root.peeking ? "transparent" : PrismTheme.canvas
        bottomLeftRadius: root.corner
    }
    }

    // The narrow column: the search, Home and a mark per chapter, each named on hover. A mark opens the map on its chapter.
    Item {
        id: thin
        width: root.thinWidth
        height: parent.height
        opacity: root.full ? 0 : 1
        visible: opacity > 0
        enabled: !root.full
        Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }

        component ThinMark: Item {
            id: mark
            property string glyph: "circle"
            property string name: ""
            property color tone: PrismTheme.accent
            readonly property color voice: PrismTheme.inkOf(mark.tone)
            property bool here: false
            signal pressed()
            objectName: "mark " + mark.name
            width: thin.width
            height: PrismTheme.dp(42)
            PrismFade {
                x: PrismTheme.dp(8)
                width: parent.width - 2 * x
                height: parent.height
                far: 1
                tone: markArea.pressed ? PrismTheme.fillPress : mark.here ? PrismTheme.wash(mark.tone)
                    : markArea.containsMouse ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
                border.width: markArea.activeFocus ? 1 : 0
                border.color: mark.voice
            }
            PrismGlyph {
                anchors.centerIn: parent
                text: mark.glyph
                iconSize: PrismTheme.dp(20)
                filled: mark.here
                color: mark.here ? mark.voice : markArea.containsMouse || markArea.activeFocus ? PrismTheme.ink : PrismTheme.ink2
            }
            MouseArea {
                id: markArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: mark.name
                Accessible.onPressAction: mark.pressed()
                activeFocusOnTab: true
                Keys.onReturnPressed: mark.pressed()
                Keys.onSpacePressed: mark.pressed()
                onClicked: mark.pressed()
            }
            StyledToolTip {
                text: mark.name
                position: "right"
                extraVisibleCondition: markArea.containsMouse
            }
        }

        Column {
            id: thinHead
            width: thin.width
            Item { width: 1; height: PrismTheme.dp(16) }
            ThinMark {
                glyph: "search"
                name: Translation.tr("Search settings")
                onPressed: { root.peekAt(""); Qt.callLater(() => searchField.input.forceActiveFocus()) }
            }
            Item {
                width: thin.width
                height: PrismTheme.dp(46)
                PrismFade {
                    anchors.centerIn: parent
                    width: PrismTheme.dp(40)
                    height: width
                    radius: width / 2
                    far: 1
                    tone: you.current ? PrismTheme.washNear(PrismTheme.navHue) : thinYou.containsMouse ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
                    border.width: thinYou.activeFocus ? 1 : 0
                    border.color: PrismTheme.navVoice
                }
                PrismAvatar {
                    anchors.centerIn: parent
                    implicitWidth: PrismTheme.dp(30)
                }
                MouseArea {
                    id: thinYou
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.PageTab
                    Accessible.name: Translation.tr("Home")
                    activeFocusOnTab: true
                    Keys.onReturnPressed: root.visit("general")
                    Keys.onSpacePressed: root.visit("general")
                    onClicked: root.visit("general")
                }
                StyledToolTip {
                    text: Translation.tr("Home")
                    position: "right"
                    extraVisibleCondition: thinYou.containsMouse
                }
            }
            Item {
                width: thin.width
                height: PrismTheme.dp(9)
                IrisHairline {
                    x: PrismTheme.dp(14)
                    y: PrismTheme.dp(4)
                    width: parent.width - 2 * x
                }
            }
        }
        Flickable {
            id: thinFlick
            y: thinHead.height
            width: thin.width
            height: parent.height - y
            contentHeight: thinList.implicitHeight + PrismTheme.dp(16)
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Column {
                id: thinList
                width: thin.width
                spacing: PrismTheme.dp(2)
                Repeater {
                    model: PrismModel.groups.filter(group => group.length > 0)
                    delegate: ThinMark {
                        id: thinGroup
                        required property string modelData
                        readonly property var pages: PrismModel.inGroup(thinGroup.modelData)
                        readonly property bool leaf: thinGroup.pages.length === 1 && thinGroup.pages[0].name === thinGroup.modelData
                        visible: thinGroup.pages.length > 0
                        glyph: thinGroup.leaf ? String(thinGroup.pages[0]?.glyph ?? "circle") : PrismModel.chapterGlyph(String(thinGroup.pages[0]?.chapter ?? ""))
                        name: Translation.tr(thinGroup.modelData)
                        tone: PrismModel.chapterTone(String(thinGroup.pages[0]?.chapter ?? ""))
                        here: !PrismState.searching && thinGroup.pages.some(page => page.pageId === PrismState.page)
                        onPressed: thinGroup.leaf ? PrismState.go(String(thinGroup.pages[0].pageId)) : root.peekAt(thinGroup.modelData)
                    }
                }
            }
        }
        IrisScrollEdge {
            flick: thinFlick
            anchors.fill: thinFlick
            blurs: false
            reach: Math.max(PrismTheme.dp(20), 2 * root.corner)
            headReach: PrismTheme.dp(20)
            bottomLeftRadius: root.corner
            veil: PrismTheme.glass ? "transparent" : PrismTheme.canvas
        }
    }
}
