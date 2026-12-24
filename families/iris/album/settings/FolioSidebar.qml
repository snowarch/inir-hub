import QtQuick
import QtQuick.Effects
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// The sidebar is the library at a glance: Home, what the person pinned, and every section by its cover and its name. What
// a section holds is its page's own to say (FolioTabs, FolioIndex), so nothing here repeats it.
Item {
    id: root
    // A pinned row opens its page with the row lit.
    signal reach(var row)
    // Enter in the search: the page takes its first hit.
    signal searchEntered()
    property alias search: searchField
    // The body's corner radius: the list's fade meets the body's lower left corner.
    property real corner: 0
    // Narrow room: the sidebar stands as a column of covers, and the search opens the whole list over the page until a
    // page is chosen.
    property bool compact: false
    property bool peeking: false
    readonly property bool full: !root.compact || root.peeking
    FontMetrics { id: titles; font.family: PrismTheme.fontMain; font.pixelSize: PrismTheme.row; font.weight: Font.DemiBold }
    // Longer translations can borrow a little of the page.
    readonly property real fullWidth: {
        const font = titles.font
        const widest = Math.max(0, ...PrismModel.groups.map(name => titles.advanceWidth(Translation.tr(name))))
        return Math.min(PrismTheme.dp(290), Math.max(PrismTheme.dp(248), Math.ceil(widest) + 2 * root.side + root.step + PrismTheme.dp(16)))
    }
    function visit(page: string): void {
        root.peeking = false
        PrismState.go(page)
    }
    readonly property real thinWidth: PrismTheme.dp(64)
    onCompactChanged: if (!root.compact) root.peeking = false
    // The open page's line, which the list scrolls to.
    property Item opened: null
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
        onTriggered: root.reveal(root.opened, 0)
    }
    Connections {
        target: PrismState
        function onPageChanged() {
            root.peeking = false
            // Home has no line in the list: the list goes back to its top.
            if (PrismState.page !== "general") return
            root.opened = null
            slide.to = 0
            slide.restart()
        }
    }
    readonly property real side: PrismTheme.dp(12)
    // Where a line's name starts, past its cover.
    readonly property real step: PrismTheme.dp(47)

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
        // Home is the person's: their picture stands where the sections' marks stand, so it reads as the list's first line.
        Item {
            id: you
            readonly property bool current: !PrismState.searching && PrismState.page === "general"
            width: head.width
            height: PrismTheme.dp(40)
            FolioSlab {
                anchors.fill: parent
                radius: PrismTheme.dp(12)
                face: Qt.alpha(IrisTone.key, 0.6)
                faceOver: face
                visible: you.current || youArea.containsMouse || youArea.activeFocus
                lit: you.current
                pressed: youArea.pressed
                keyed: youArea.activeFocus
                ring: 1
            }
            PrismAvatar {
                x: PrismTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: PrismTheme.dp(28)
            }
            PrismText {
                x: root.step
                width: parent.width - x - PrismTheme.dp(8)
                anchors.verticalCenter: parent.verticalCenter
                text: Translation.tr("Home")
                font.pixelSize: PrismTheme.row
                font.weight: Font.DemiBold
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
            spacing: PrismTheme.dp(2)

            // Pinned rows are the person's own section, under Home: what they come back to stands first.
            Column {
                id: pinned
                width: column.width
                readonly property var rows: PrismModel.pinnedRows()
                visible: pinned.rows.length > 0
                bottomPadding: PrismTheme.dp(14)
                PrismText {
                    x: PrismTheme.dp(9)
                    height: PrismTheme.dp(28)
                    text: Translation.tr("Pinned")
                    color: PrismTheme.ink2
                    font.pixelSize: PrismTheme.small
                    font.weight: Font.DemiBold
                }
                Repeater {
                    model: ScriptModel { objectProp: "key"; values: pinned.rows }
                    delegate: FolioNavItem {
                        id: pinLine
                        required property var modelData
                        width: pinned.width
                        glyph: modelData.glyph
                        text: Translation.tr(modelData.label)
                        trailing: "close"
                        onFocused: { revealLater.stop(); root.reveal(pinLine, 0) }
                        onClicked: { root.peeking = false; root.reach(modelData) }
                        onTrailingClicked: PrismModel.togglePin(modelData)
                    }
                }
            }

            Repeater {
                // Home has its own place above; every other section by its cover.
                model: PrismModel.navOrder.filter(id => PrismModel.frontOf(id).length > 0)
                delegate: FolioNavItem {
                    id: line
                    required property string modelData
                    readonly property var pages: PrismModel.chapterPages(line.modelData)
                    width: column.width
                    cover: line.modelData
                    text: Translation.tr(PrismModel.captionOf(PrismModel.chapterById(line.modelData)))
                    current: !PrismState.searching && line.pages.some(page => page.pageId === PrismState.page)
                    off: line.pages.length === 1 && PrismModel.isOff(String(line.pages[0]?.pageId ?? ""))
                    onCurrentChanged: if (line.current) { root.opened = line; revealLater.restart() }
                    onFocused: { revealLater.stop(); root.reveal(line, 0) }
                    onClicked: root.visit(PrismModel.frontOf(line.modelData))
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

    // The narrow column: the search, Home and a cover per section, each named on hover.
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
            property string glyph: ""
            property string cover: ""
            property string name: ""
            property bool here: false
            signal pressed()
            objectName: "mark " + mark.name
            width: thin.width
            height: PrismTheme.dp(42)
            FolioSlab {
                x: PrismTheme.dp(12)
                width: parent.width - 2 * x
                height: parent.height
                radius: PrismTheme.dp(11)
                visible: mark.here || markArea.containsMouse || markArea.activeFocus
                lit: mark.here
                pressed: markArea.pressed
                keyed: markArea.activeFocus
                ring: 1
                seed: 0.3
            }
            Loader {
                anchors.centerIn: parent
                active: mark.cover.length > 0
                width: PrismTheme.dp(30)
                height: width
                sourceComponent: FolioSectionArt { chapter: mark.cover }
            }
            PrismGlyph {
                visible: mark.cover.length === 0
                anchors.centerIn: parent
                text: mark.glyph
                iconSize: PrismTheme.dp(20)
                filled: mark.here
                color: IrisTone.spark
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
                onPressed: { root.peeking = true; Qt.callLater(() => searchField.input.forceActiveFocus()) }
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
                    tone: you.current ? PrismTheme.wash(PrismTheme.navHue) : thinYou.containsMouse ? PrismTheme.fillHover : Qt.alpha(PrismTheme.fillHover, 0)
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
            Item { width: 1; height: PrismTheme.dp(6) }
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
                    model: PrismModel.navOrder.filter(id => PrismModel.frontOf(id).length > 0)
                    delegate: ThinMark {
                        id: thinLine
                        required property string modelData
                        cover: thinLine.modelData
                        name: Translation.tr(PrismModel.captionOf(PrismModel.chapterById(thinLine.modelData)))
                        here: !PrismState.searching && PrismModel.chapterPages(thinLine.modelData).some(page => page.pageId === PrismState.page)
                        onPressed: PrismState.go(PrismModel.frontOf(thinLine.modelData))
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
