pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.state
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.frame
import qs.modules.iris.widgets
import qs.modules.iris.album.kit

// Home: the desktop's own page, pulled up over it. The wallpaper stays exactly where it is and what is under it rises:
// the day at its foot, what plays, and then a shelf for everything the computer has at hand. Typing searches.
PanelWindow {
    id: root

    readonly property bool open: IrisState.homeOpen
    readonly property real d: IrisStyle.density
    readonly property real edge: Math.round(Math.max(28 * root.d, Math.min(72 * root.d, root.width * 0.04)))
    readonly property real risen: Math.max(0, Math.min(1, rise.value))
    property bool entered: false
    property bool arranging: false

    IrisOutputHold { id: hold; wanted: GlobalStates.focusedScreen; live: root.visible }
    screen: hold.output
    visible: root.open || rise.value > 0.004
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:iris-home"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: PolkitService.active || IrisState.menusUp > 0 ? WlrKeyboardFocus.None : root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { item: root.open ? page : null }

    IrisSpring { id: rise; surface: "panels"; intent: "auto"; minimum: 0; to: root.open && root.entered ? 1 : 0 }
    Component.onCompleted: { root.standOver(); data.recent = Wallpapers.recentWallpapers.slice(); enter.start() }
    Timer { id: enter; interval: 0; onTriggered: root.entered = true }
    onOpenChanged: {
        if (!root.open) return
        root.arranging = false
        flick.contentY = 0
        data.recent = Wallpapers.recentWallpapers.slice()
        page.forceActiveFocus()
    }
    function close(): void { IrisState.homeOpen = false }
    // A new wallpaper put on from here turns the whole page to its colour, slowly.
    Binding { target: root; property: "flows"; value: root.open }
    property bool flows: false
    onFlowsChanged: IrisTone.flow("home", root.flows)
    // Its place among the overlay windows, so a menu over it draws its plate over it.
    function standOver(): void { IrisFrame.stackOverlay("home", root.screen?.name ?? "", root.visible) }
    onVisibleChanged: root.standOver()
    onScreenChanged: root.standOver()
    Component.onDestruction: { IrisTone.flow("home", false); IrisFrame.stackOverlay("home", "", false) }

    AlbumHomeData { id: data; live: root.visible; onLeave: root.close() }

    FocusScope {
        id: page
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) { if (root.arranging) root.arranging = false; else root.close(); event.accepted = true; return }
            if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab && !shelves.active) { shelves.step(-1, 1, root.edge); event.accepted = true; return }
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || !/^[^\s\x00-\x1f\x7f]+$/.test(event.text)) return
            IrisState.spotlightQuery = event.text
            root.close()
            GlobalStates.searchOpen = true
            event.accepted = true
        }

        // The wallpaper as the desktop has it, so opening moves nothing but the page.
        IrisImage {
            id: picture
            width: root.width
            height: root.height
            y: -Math.round(flick.contentY * 0.4)
            source: IrisTone.wallpaper
            opacity: Math.min(1, root.risen * 3)
        }
        Item {
            id: ground
            width: root.width
            height: root.height
            y: Math.round((1 - root.risen) * root.height * 0.6)
            opacity: Math.min(1, root.risen * 2)
            readonly property real meltAt: Math.round(head.height * 0.16 - flick.contentY)
            readonly property real solidAt: Math.round(head.height * 0.94 - flick.contentY)
            Rectangle {
                y: ground.meltAt
                width: parent.width
                height: ground.solidAt - ground.meltAt
                visible: ground.solidAt > 0
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(IrisTone.ground, 0) }
                    GradientStop { position: 0.28; color: Qt.alpha(IrisTone.ground, 0.16) }
                    GradientStop { position: 0.55; color: Qt.alpha(IrisTone.ground, 0.58) }
                    GradientStop { position: 0.8; color: Qt.alpha(IrisTone.ground, 0.92) }
                    GradientStop { position: 1; color: IrisTone.ground }
                }
            }
            Rectangle {
                y: Math.max(0, ground.solidAt)
                width: parent.width
                height: parent.height * 1.6 - y
                color: IrisTone.ground
            }
        }

        Flickable {
            id: flick
            width: root.width
            height: root.height
            y: Math.round((1 - root.risen) * root.height * 0.42)
            opacity: IrisStyle.contentAt(root.risen)
            contentWidth: width
            contentHeight: sheet.height
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            IrisScrollFeel {}
            NumberAnimation { id: glide; target: flick; property: "contentY"; duration: IrisStyle.duration(420); easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.moveCurve }
            function reveal(item: Item): void {
                const y = item.mapToItem(flick.contentItem, 0, 0).y
                const pad = Math.round(40 * root.d)
                glide.stop()
                glide.to = Math.max(0, Math.min(flick.contentHeight - flick.height, Math.max(y + item.height + pad - flick.height, Math.min(flick.contentY, y - pad))))
                glide.start()
            }
            MouseArea { width: flick.contentWidth; height: Math.max(flick.contentHeight, flick.height); onClicked: { page.forceActiveFocus(); if (mouseY < head.height * 0.5) root.close() } }

            Column {
                id: sheet
                width: flick.width
                Item {
                    id: head
                    width: parent.width
                    height: Math.round(Math.max(300 * root.d, root.height * 0.43))
                    Column {
                        x: root.edge
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Math.round(28 * root.d)
                        width: Math.min(parent.width - 2 * root.edge - (now.visible ? now.width + Math.round(40 * root.d) : 0), Math.round(900 * root.d))
                        spacing: Math.round(2 * root.d)
                        readonly property date at: DateTime.clock.date
                        readonly property int hour: at.getHours()
                        AlbumWords {
                            width: parent.width
                            text: IrisFaceData.capitalized(Translation.locale.toString(parent.at, "dddd d MMMM"))
                            color: IrisTone.ink2
                            font.pixelSize: IrisStyle.typeHeadline
                        }
                        AlbumWords {
                            width: parent.width
                            voice: "page"
                            text: parent.hour >= 5 && parent.hour < 12 ? Translation.tr("Good morning") : parent.hour >= 12 && parent.hour < 18 ? Translation.tr("Good afternoon")
                                : parent.hour >= 18 && parent.hour < 22 ? Translation.tr("Good evening") : Translation.tr("Good night")
                            color: IrisTone.ink
                            font.pixelSize: Math.round(52 * root.d) // iris-literal: the page's one title, over a picture
                        }
                        AlbumWords {
                            width: parent.width
                            readonly property string temp: String(Weather.data?.temp ?? "")
                            visible: Weather.enabled && temp.length > 0 && !temp.startsWith("--")
                            text: [temp, String(Weather.data?.description ?? "")].filter(part => part.length > 0).join(" · ")
                            color: IrisTone.ink2
                            font.pixelSize: IrisStyle.typeHeadline
                        }
                    }
                    AlbumHomeNow {
                        id: now
                        live: root.open
                        anchors.right: parent.right
                        anchors.rightMargin: root.edge
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Math.round(28 * root.d)
                    }
                }
                Column {
                    id: shelves
                    width: parent.width
                    spacing: Math.round(18 * root.d)
                    readonly property bool active: activeFocus
                    // The next shelf that can be walked, from the one at `from`.
                    function step(from: int, way: int, x: real): void {
                        for (let i = from + way; i >= 0 && i < list.count; i += way) {
                            const shelf = list.itemAt(i)
                            if (!shelf?.activeFocusOnTab) continue
                            shelf.enter(x)
                            return
                        }
                        if (way < 0) { page.forceActiveFocus(); glide.stop(); glide.to = 0; glide.start() }
                    }
                    move: Transition { NumberAnimation { property: "y"; duration: IrisStyle.duration(320); easing.type: Easing.OutCubic } }
                    Repeater {
                        id: list
                        model: ScriptModel { values: root.arranging ? data.order : data.order.filter(id => data.shows(id)) }
                        delegate: AlbumShelf {
                            id: shelf
                            required property string modelData
                            required property int index
                            width: shelves.width
                            kind: shelf.modelData
                            shelf: data.shelf(shelf.modelData)
                            edge: root.edge
                            arranging: root.arranging
                            shown: data.shows(shelf.modelData)
                            first: shelf.index === 0
                            last: shelf.index === list.count - 1
                            onMoved: step => data.move(shelf.modelData, step)
                            onToggled: data.toggle(shelf.modelData)
                            onStepped: (way, x) => shelves.step(shelf.index, way, x)
                            onFocused: flick.reveal(shelf)
                        }
                    }
                }
                Item { width: 1; height: Math.round(56 * root.d) }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: root.edge - Math.round(10 * root.d)
            y: Math.round(24 * root.d)
            spacing: Math.round(8 * root.d)
            opacity: flick.opacity
            component Key: AlbumMark {
                id: key
                ink: IrisTone.ink
                size: Math.round(21 * root.d)
                Rectangle { anchors.fill: parent; z: -1; radius: Math.round(width * 0.24); color: Qt.alpha(IrisTone.ground, 0.72) }
                Loader { anchors.fill: parent; active: true; sourceComponent: StyledToolTip { text: key.label; position: "bottom"; extraVisibleCondition: key.containsMouse } }
            }
            Key { glyph: "search"; label: Translation.tr("Search"); onClicked: data.go(() => GlobalStates.searchOpen = true) }
            Key { glyph: root.arranging ? "check" : "swap_vert"; label: root.arranging ? Translation.tr("Done") : Translation.tr("Arrange the shelves"); onClicked: root.arranging = !root.arranging }
            Key { glyph: "settings"; label: Translation.tr("Settings"); onClicked: data.go(() => GlobalStates.settingsOverlayOpen = true) }
            Key { glyph: "close"; label: Translation.tr("Close"); onClicked: root.close() }
        }
    }
}
