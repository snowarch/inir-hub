pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.frame
import qs.modules.iris.pieces
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// A section's cover: what the section sets, drawn as the person has it now (the edge the Island sits on, the apps in
// the Dock, the charge, the song). No words: the drawing is the same in every language and its name stands beside it.
// Laid out from its own size, never scaled, so Home's card, a page's head and the way between them draw the same thing.
ClippingRectangle {
    id: root
    property string chapter: ""
    // Off while Settings is put away: the drawing stays as it was and reads nothing.
    property bool reading: true
    property color hue: IrisTone.voice

    // The same greys the cards stand on, and on them the one colour, where the section's own thing is: a drawing in five
    // tones that turns over with the scheme.
    readonly property color tone: root.hue
    readonly property color ground: PrismTheme.light ? IrisStyle.surfaceHighestOpaque : IrisStyle.surfaceOpaque
    readonly property color lit: PrismTheme.light ? "white" : IrisStyle.oklch(0.94, 0.006, IrisStyle.oklchHue(root.ground))
    readonly property color mid: PrismTheme.step(root.ground, root.tone, PrismTheme.light ? 0.62 : 0.6)
    readonly property color low: PrismTheme.light ? PrismTheme.step(root.ground, "black", 0.13) : IrisStyle.surfaceHighestOpaque
    readonly property color deep: PrismTheme.step(PrismTheme.night, PrismTheme.paper, 0.14)
    // A hundredth of the cover's height.
    readonly property real u: root.height / 100
    function n(value: real): real { return Math.round(value * root.u) }

    radius: PrismTheme.dp(11)
    color: root.ground

    Loader {
        anchors.fill: parent
        sourceComponent: ({ look: wallpaperArt, notifications: noticeArt, compositor: windowsArt, islandDock: edgesArt, desk: deskArt,
            devices: Battery.available ? chargeArt : gameArt, lockLogin: lockArt, tools: searchArt, media: musicArt, hub: hubArt })[root.chapter] ?? null
    }

    component Block: Rectangle {
        color: root.low
        radius: root.n(7)
    }
    component Mark: PrismGlyph { filled: true }
    component Wallpaper: Image {
        source: Wallpapers.stillUrlFor(String(Wallpapers.effectiveWallpaperPath ?? ""))
        // One decode for every size the cover takes on its way.
        sourceSize.width: PrismTheme.dp(720)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }
    component Window: Block {
        id: pane
        property bool focused: false
        color: pane.focused ? root.lit : root.low
        radius: root.n(9)
        Row {
            x: root.n(8); y: root.n(8)
            spacing: root.n(4)
            Repeater {
                model: 3
                Block { width: root.n(5); height: width; radius: width / 2; color: pane.focused ? root.tone : root.mid }
            }
        }
    }
    component Edge: Block {
        property string edge: "top"
        property bool welded: false
        property rect at
        x: Math.round(at.x); y: Math.round(at.y); width: Math.round(at.width); height: Math.round(at.height)
        radius: Math.round(Math.min(width, height) * 0.42)
        topLeftRadius: welded && (edge === "top" || edge === "left") ? 0 : radius
        topRightRadius: welded && (edge === "top" || edge === "right") ? 0 : radius
        bottomLeftRadius: welded && (edge === "bottom" || edge === "left") ? 0 : radius
        bottomRightRadius: welded && (edge === "bottom" || edge === "right") ? 0 : radius
    }
    component Share: Block {
        id: item
        property string glyph: ""
        property color ink: root.lit
        width: root.n(54); height: root.n(66); radius: root.n(12)
        Mark { anchors.horizontalCenter: parent.horizontalCenter; y: root.n(12); text: item.glyph; iconSize: Math.max(1, root.n(24)); color: item.ink }
        Block { x: root.n(9); y: parent.height - root.n(20); width: Math.round(parent.width * 0.52); height: root.n(5); color: Qt.alpha(item.ink, 0.8) }
        Block { x: root.n(9); y: parent.height - root.n(12); width: Math.round(parent.width * 0.34); height: root.n(4); color: Qt.alpha(item.ink, 0.36) }
    }

    Component { id: wallpaperArt; Wallpaper {} }

    // Banners as they pile up, the last one in front; quiet, its bell is off and the pile rests.
    Component {
        id: noticeArt
        Item {
            id: notices
            readonly property bool quiet: Notifications.silent
            readonly property real wide: Math.min(width * 0.72, root.n(190))
            Block { width: Math.round(notices.wide * 0.74); height: root.n(40); x: Math.round((parent.width - width) / 2); y: root.n(17); radius: root.n(11) }
            Block { width: Math.round(notices.wide * 0.87); height: root.n(42); x: Math.round((parent.width - width) / 2); y: root.n(26); radius: root.n(12); color: root.mid }
            Block {
                width: Math.round(notices.wide)
                height: root.n(46)
                x: Math.round((parent.width - width) / 2)
                y: root.n(37)
                radius: root.n(13)
                color: notices.quiet ? PrismTheme.step(root.mid, root.lit, 0.45) : root.lit
                Block {
                    id: sender
                    x: root.n(9); y: root.n(9)
                    width: root.n(28); height: width
                    radius: root.n(8)
                    color: notices.quiet ? root.low : root.tone
                    Mark {
                        anchors.centerIn: parent
                        text: notices.quiet ? "notifications_off" : "notifications"
                        iconSize: Math.max(1, root.n(17))
                        color: notices.quiet ? root.lit : root.deep
                    }
                }
                Block { x: root.n(46); y: root.n(14); width: Math.round(parent.width * 0.36); height: root.n(6); color: root.deep }
                Block { x: root.n(46); y: root.n(26); width: Math.round(parent.width * 0.52); height: root.n(5); color: Qt.alpha(root.deep, 0.36) }
            }
        }
    }

    // The compositor's own way with windows: a strip that runs past the screen, or tiles that share it.
    Component {
        id: windowsArt
        Item {
            id: desk
            readonly property bool strip: CompositorConfig.niri || CompositorConfig.umbriel || CompositorConfig.rin
            readonly property real gap: root.n(6)
            readonly property real head: root.n(15)
            readonly property real tall: height - 2 * desk.head
            readonly property real main: Math.round(width * (desk.strip ? 0.44 : 0.5) - desk.gap)
            readonly property real from: desk.strip ? Math.round((width - desk.main) / 2) : root.n(15)
            readonly property real next: desk.from + desk.main + desk.gap
            readonly property real rest: desk.strip ? desk.main : width - desk.next - root.n(15)
            Window {
                visible: desk.strip
                x: desk.from - desk.gap - width; y: desk.head
                width: desk.main; height: desk.tall
            }
            Window {
                focused: true
                x: desk.from; y: desk.head; width: desk.main; height: desk.tall
                Block { x: root.n(8); y: root.n(24); width: Math.round(parent.width * 0.5); height: root.n(6); color: root.deep }
                Block { x: root.n(8); y: root.n(36); width: Math.round(parent.width * 0.7); height: root.n(5); color: Qt.alpha(root.deep, 0.3) }
                Block { x: root.n(8); y: root.n(46); width: Math.round(parent.width * 0.6); height: root.n(5); color: Qt.alpha(root.deep, 0.3) }
            }
            Window { x: desk.next; y: desk.head; width: desk.rest; height: Math.round((desk.tall - desk.gap) / 2); color: root.mid }
            Window { x: desk.next; y: desk.head + Math.round((desk.tall + desk.gap) / 2); width: desk.rest; height: Math.round((desk.tall - desk.gap) / 2) }
        }
    }

    // The Island and the Dock on the edges they sit on, welded or floating, with the person's own apps.
    Component {
        id: edgesArt
        Item {
            id: screen
            function place(edge: string, along: real, thick: real, off: real): rect {
                return edge === "bottom" ? Qt.rect((width - along) / 2, height - thick - off, along, thick)
                    : edge === "left" ? Qt.rect(off, (height - along) / 2, thick, along)
                    : edge === "right" ? Qt.rect(width - thick - off, (height - along) / 2, thick, along)
                    : Qt.rect((width - along) / 2, off, along, thick)
            }
            Edge {
                id: island
                readonly property bool upright: edge === "left" || edge === "right"
                edge: IrisFrame.islandEdge
                welded: IrisFrame.notch
                at: screen.place(edge, upright ? root.n(62) : root.n(84), root.n(24), welded ? 0 : root.n(9))
                color: root.lit
                Block {
                    x: island.upright ? Math.round((parent.width - width) / 2) : root.n(9)
                    y: island.upright ? root.n(8) : Math.round((parent.height - height) / 2)
                    width: root.n(10); height: width; radius: width / 2; color: root.tone
                }
                Block {
                    x: island.upright ? Math.round((parent.width - width) / 2) : root.n(27)
                    y: island.upright ? root.n(26) : Math.round((parent.height - height) / 2)
                    width: island.upright ? root.n(6) : root.n(44); height: island.upright ? root.n(26) : root.n(6); color: root.deep
                }
            }
            Edge {
                id: dock
                readonly property bool upright: edge === "left" || edge === "right"
                readonly property real icon: root.n(23)
                readonly property var apps: Array.from(TaskbarApps.apps ?? []).filter(app => app && !app.separator && String(app.appId ?? "").length > 0 && app.appId !== "SEPARATOR").slice(0, dock.upright ? 3 : 6)
                visible: Boolean(IrisFrame.dock?.enable ?? true) && dock.apps.length > 0
                edge: IrisFrame.dockEdge
                welded: IrisFrame.rail || Boolean(IrisFrame.dock?.notch ?? false)
                at: screen.place(edge, Math.max(1, dock.apps.length) * (dock.icon + root.n(6)) + root.n(8), root.n(35), welded ? 0 : root.n(9))
                color: root.low
                Grid {
                    anchors.centerIn: parent
                    columns: dock.upright ? 1 : 6
                    spacing: root.n(6)
                    Repeater {
                        model: dock.visible ? dock.apps : []
                        SmartAppIcon {
                            required property var modelData
                            width: dock.icon
                            height: dock.icon
                            implicitSize: dock.icon
                            icon: IrisPieces.appIcon(modelData.appId ?? "")
                            fallback: "application-x-executable"
                        }
                    }
                }
            }
        }
    }

    // The desktop's widgets, as many as are out, and a panel beside them.
    Component {
        id: deskArt
        Item {
            id: board
            readonly property var retained: ({ out: 0 })
            readonly property int out: {
                if (root.reading) board.retained.out = PrismModel.widgetsOut()
                return board.retained.out
            }
            readonly property real side: Math.round((height - root.n(36)) / 2)
            Block {
                visible: board.out > 0
                x: root.n(15); y: root.n(15); width: 2 * board.side + root.n(6); height: board.side; radius: root.n(9); color: root.tone
                Block { x: root.n(9); y: root.n(9); width: root.n(26); height: root.n(6); color: root.deep }
                Block { x: root.n(9); y: root.n(19); width: root.n(16); height: root.n(5); color: Qt.alpha(root.deep, 0.4) }
            }
            Block { visible: board.out > 1; x: root.n(15); y: root.n(21) + board.side; width: board.side; height: board.side; radius: root.n(9); color: root.mid }
            Block { visible: board.out > 2; x: root.n(21) + board.side; y: root.n(21) + board.side; width: board.side; height: board.side; radius: board.side / 2; color: root.low }
            Block { visible: board.out > 3; x: root.n(27) + 2 * board.side; y: root.n(15); width: board.side; height: 2 * board.side + root.n(6); radius: root.n(9) }
            Block {
                width: Math.max(root.n(56), Math.round(parent.width * 0.27)); height: parent.height - 2 * root.n(9)
                x: parent.width - width - root.n(9); y: root.n(9)
                radius: root.n(11)
                color: root.lit
                Column {
                    x: root.n(9); y: root.n(11)
                    width: parent.width - 2 * x
                    spacing: root.n(6)
                    Block { width: Math.round(parent.width * 0.6); height: root.n(6); color: root.deep }
                    Block { width: parent.width; height: root.n(20); color: Qt.alpha(root.tone, 0.55) }
                    Block { width: parent.width; height: root.n(12); radius: root.n(5); color: Qt.alpha(root.deep, 0.12) }
                    Block { width: parent.width; height: root.n(12); radius: root.n(5); color: Qt.alpha(root.deep, 0.12) }
                }
            }
        }
    }

    // The charge as it is, and the mark it stops at.
    Component {
        id: chargeArt
        Item {
            Rectangle {
                id: cell
                width: Math.min(root.n(148), parent.width - root.n(40)); height: root.n(50)
                x: Math.round((parent.width - width) / 2) - root.n(3); y: Math.round((parent.height - height) / 2)
                radius: root.n(17)
                color: Qt.alpha(root.tone, 0.1)
                border.width: Math.max(1, root.n(3))
                border.color: root.mid
                Block {
                    x: root.n(8); y: x
                    height: parent.height - 2 * y
                    width: Math.max(height * 0.6, (parent.width - 2 * x) * Math.min(1, Battery.percentage))
                    radius: root.n(10)
                    color: Battery.isCharging ? root.lit : root.tone
                    Mark { visible: Battery.isCharging; anchors.centerIn: parent; text: "bolt"; iconSize: Math.max(1, root.n(24)); color: root.deep }
                }
                Block {
                    visible: Battery.chargeLimitEnabled
                    x: root.n(8) + Math.round((parent.width - 2 * root.n(8)) * Battery.chargeLimitThreshold / 100); y: root.n(12)
                    width: Math.max(1, root.n(3)); height: parent.height - 2 * y
                    color: root.lit
                }
            }
            Block { x: cell.x + cell.width + root.n(4); y: Math.round((parent.height - height) / 2); width: root.n(7); height: root.n(20); radius: root.n(3); color: root.mid }
        }
    }

    // No battery: the pad, lit while game mode is on.
    Component {
        id: gameArt
        Item {
            Repeater {
                model: [104, 74]
                Rectangle {
                    required property int modelData
                    required property int index
                    anchors.centerIn: parent
                    width: root.n(modelData) * 1.5; height: root.n(modelData); radius: height / 2
                    color: Qt.alpha(root.tone, (GameMode.active ? 0.16 : 0.07) + index * 0.05)
                }
            }
            Mark { anchors.centerIn: parent; text: "sports_esports"; iconSize: Math.max(1, root.n(56)); color: GameMode.active ? root.lit : root.tone }
        }
    }

    // The lock as it greets: the wallpaper and the hour.
    Component {
        id: lockArt
        Item {
            Wallpaper { anchors.fill: parent }
            Rectangle { anchors.fill: parent; color: PrismTheme.night; opacity: 0.34 }
            PrismText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.n(20)
                text: DateTime.time
                figures: true
                color: PrismTheme.paper
                font.pixelSize: Math.max(1, root.n(34))
                font.weight: Font.DemiBold
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.n(74)
                width: root.n(52); height: root.n(11); radius: height / 2
                color: Qt.alpha(PrismTheme.paper, 0.32)
            }
        }
    }

    // Spotlight with an answer under it.
    Component {
        id: searchArt
        Item {
            id: finder
            readonly property real wide: Math.min(width - 2 * root.n(18), root.n(200))
            readonly property real from: Math.round((width - finder.wide) / 2)
            Block {
                x: finder.from; y: root.n(15); width: finder.wide; height: root.n(30); radius: height / 2; color: root.lit
                Mark { x: root.n(10); anchors.verticalCenter: parent.verticalCenter; text: "search"; iconSize: Math.max(1, root.n(17)); color: root.deep }
                Block { id: typed; x: root.n(33); anchors.verticalCenter: parent.verticalCenter; width: Math.round(parent.width * 0.26); height: root.n(6); color: root.deep }
                Block { x: typed.x + typed.width + root.n(4); anchors.verticalCenter: parent.verticalCenter; width: Math.max(1, root.n(2)); height: root.n(15); radius: 0; color: root.tone }
            }
            Repeater {
                model: 3
                Block {
                    id: answer
                    required property int index
                    readonly property color ink: answer.index === 0 ? root.lit : root.mid
                    x: finder.from; y: root.n(51 + index * 21); width: finder.wide; height: root.n(18); radius: root.n(7)
                    color: answer.index === 0 ? root.mid : Qt.alpha(root.low, answer.index === 1 ? 0.85 : 0.5)
                    Block { x: root.n(6); anchors.verticalCenter: parent.verticalCenter; width: root.n(9); height: width; radius: root.n(3); color: answer.ink }
                    Block { x: root.n(21); anchors.verticalCenter: parent.verticalCenter; width: Math.round(parent.width * [0.4, 0.3, 0.46][answer.index]); height: root.n(5); color: answer.ink }
                }
            }
        }
    }

    // The song's own cover with its sound beside it; with nothing on, the sound at rest.
    Component {
        id: musicArt
        Item {
            id: stage
            readonly property string art: String(MprisController.activePlayer ? MprisController.artUrlOf(MprisController.activePlayer) : "")
            readonly property bool pictured: stage.art.length > 0
            readonly property var beats: [14, 26, 44, 32, 58, 40, 68, 36, 52, 28, 46, 22, 34, 18, 12]
            IrisArtwork {
                visible: stage.pictured
                x: Math.round(parent.width / 2 - root.n(74)); y: root.n(15)
                width: root.n(70); height: width
                source: stage.art
                radius: root.n(11)
                decodeSize: PrismTheme.dp(160)
            }
            Row {
                x: stage.pictured ? Math.round(parent.width / 2 + root.n(10)) : Math.round((parent.width - width) / 2)
                height: parent.height
                spacing: root.n(5)
                Repeater {
                    model: stage.pictured ? 9 : stage.beats.length
                    Block {
                        required property int index
                        readonly property real beat: stage.beats[index]
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.n(5); height: root.n(beat); radius: width / 2
                        color: PrismTheme.step(root.low, index % 4 === 2 ? root.lit : root.tone, 0.35 + beat / 105)
                    }
                }
            }
        }
    }

    // What people share: a widget, a theme, a web app.
    Component {
        id: hubArt
        Item {
            id: shelf
            readonly property real from: Math.round((width - root.n(54)) / 2)
            Share { x: shelf.from - root.n(61); y: root.n(20); glyph: "widgets"; color: root.mid }
            Share { x: shelf.from + root.n(61); y: root.n(20); glyph: "language"; color: root.low; ink: root.tone }
            Share { x: shelf.from; y: root.n(14); height: root.n(74); glyph: "palette"; color: root.lit; ink: root.deep }
        }
    }
}
