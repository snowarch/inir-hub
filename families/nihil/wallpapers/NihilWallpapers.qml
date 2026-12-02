pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.nihil.style
import qs.modules.nihil.state

// The wallpapers: the marked one large, with light or dark for the colours taken from it, over the folder as pictures in
// a panel of its own and beside it in the dashboard. The arrows or a click mark one; Enter, a double click or the key
// wears it.
Item {
    id: root

    property var screen: null
    property bool open: false
    property bool slim: false

    readonly property bool narrow: root.slim || root.width < NihilStyle.s(640)
    readonly property real idealWidth: NihilStyle.s(520)
    readonly property real idealHeight: sheet.inset * 2 + NihilStyle.s(140) + NihilStyle.s(10) + NihilStyle.s(34) + NihilStyle.s(14)
        + NihilStyle.s(40) + NihilStyle.s(6) + Math.round(Math.floor((NihilStyle.s(520) - sheet.inset * 2) / 3) * 10 / 16) * 3

    property string query: ""
    property bool dark: NihilStyle.dark

    readonly property var shown: {
        const words = root.query.trim().toLowerCase()
        const all = Wallpapers.wallpapers ?? []
        return words.length === 0 ? all : all.filter(path => FileUtils.fileNameForPath(path).toLowerCase().includes(words))
    }

    onOpenChanged: {
        if (!root.open)
            return
        root.query = ""
        root.dark = NihilStyle.dark
        search.clear()
        search.take()
        Wallpapers.generateThumbnail("large")
        grid.currentIndex = Math.max(0, root.shown.indexOf(Wallpapers.effectiveWallpaperPath))
        grid.positionViewAtIndex(grid.currentIndex, GridView.Center)
    }

    // Ctrl+F: the search, with what is written chosen.
    function find(): void { search.take() }
    function close(): void {
        GlobalStates.wallpaperSelectorOpen = false
        GlobalStates.wallpaperLauncherOpen = false
        GlobalStates.coverflowSelectorOpen = false
    }

    function pick(path: string): void {
        if (path.length === 0)
            return
        Wallpapers.select(path, root.dark)
        root.close()
    }

    Item {
        id: sheet

        readonly property real inset: NihilStyle.s(16)

        x: sheet.inset
        y: sheet.inset
        width: root.width - sheet.inset * 2
        height: root.height - sheet.inset * 2

        // The marked wallpaper, large, with what wearing it will do.
        Item {
            id: hero

            readonly property string path: root.shown[grid.currentIndex] ?? ""
            readonly property bool video: Wallpapers.isVideoFile(hero.path)

            width: root.narrow ? sheet.width : Math.round(sheet.width * 0.56)
            height: root.narrow ? NihilStyle.s(140) + NihilStyle.s(10) + foot.height : sheet.height

            ClippingRectangle {
                id: picture
                width: hero.width
                height: Math.round(hero.height - foot.height - NihilStyle.s(root.narrow ? 10 : 14))
                radius: NihilStyle.radiusCard
                color: NihilStyle.fill

                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 1280
                    source: !root.open || hero.path.length === 0 ? ""
                        : "file://" + (hero.video ? String(Wallpapers.getVideoFirstFramePath(hero.path) ?? "") : hero.path)
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: NihilStyle.durationMedium } }
                }
                // Its name over the foot of the picture, in the picture's own ink.
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: NihilStyle.s(56)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(NihilStyle.pictureShade, 0) }
                        GradientStop { position: 1; color: Qt.alpha(NihilStyle.pictureShade, 0.62) }
                    }
                }
                NText {
                    x: NihilStyle.s(14)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: NihilStyle.s(10)
                    width: parent.width - NihilStyle.s(28)
                    text: FileUtils.fileNameForPath(hero.path).replace(/\.[^.]+$/, "")
                    font.pixelSize: root.narrow ? NihilStyle.textBody : NihilStyle.textLarge
                    font.weight: Font.Medium
                    color: NihilStyle.pictureInk
                }
            }

            Column {
                id: foot
                anchors.bottom: parent.bottom
                width: hero.width

                Item {
                    width: parent.width
                    height: NihilStyle.s(34)

                    NSegmented {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(NihilStyle.s(180), parent.width - keys.width - NihilStyle.s(8))
                        height: NihilStyle.s(34)
                        options: [
                            { value: true, label: Translation.tr("Dark") },
                            { value: false, label: Translation.tr("Light") }
                        ]
                        current: root.dark
                        onPicked: value => {
                            root.dark = value
                            MaterialThemeLoader.setDarkMode(value)
                        }
                    }
                    Row {
                        id: keys
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: NihilStyle.s(6)

                        NButton {
                            width: NihilStyle.s(34)
                            height: NihilStyle.s(34)
                            icon: "shuffle"
                            Accessible.name: Translation.tr("Random")
                            onClicked: {
                                Wallpapers.randomFromCurrentFolder(root.dark)
                                root.close()
                            }
                        }
                        NButton {
                            height: NihilStyle.s(34)
                            icon: "check"
                            label: Translation.tr("Use this wallpaper")
                            highlighted: true
                            enabled: hero.path.length > 0
                            onClicked: root.pick(hero.path)
                        }
                    }
                }
            }
        }

        Item {
            id: shelf
            x: root.narrow ? 0 : hero.width + NihilStyle.s(14)
            y: root.narrow ? hero.height + NihilStyle.s(14) : 0
            width: sheet.width - x
            height: sheet.height - y

            NField {
                id: search
                width: shelf.width
                height: NihilStyle.s(40)
                glyph: "search"
                placeholder: Translation.tr("Search wallpapers")
                clearable: true
                onEdited: text => {
                    root.query = text
                    grid.currentIndex = 0
                }
                onStepped: by => by > 0 ? grid.moveCurrentIndexDown() : grid.moveCurrentIndexUp()
                onWalked: by => by > 0 ? grid.moveCurrentIndexRight() : grid.moveCurrentIndexLeft()
                onEntered: root.pick(root.shown[grid.currentIndex] ?? "")
            }

            GridView {
                id: grid

                y: search.height + NihilStyle.s(6)
                width: shelf.width
                height: shelf.height - y
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor(width / (root.narrow ? 3 : 2))
                cellHeight: Math.round(cellWidth * 10 / 16)
                model: root.shown
                keyNavigationEnabled: true
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)

                delegate: WallpaperThumb {
                    id: thumb
                    required property string modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    path: thumb.modelData
                    current: thumb.modelData === Wallpapers.effectiveWallpaperPath
                    focused: grid.currentIndex === thumb.index
                    live: root.open
                    onMarked: grid.currentIndex = thumb.index
                    onPicked: root.pick(thumb.modelData)
                }
            }

            NEmpty {
                anchors.centerIn: grid
                width: Math.min(grid.width, NihilStyle.s(340))
                visible: grid.count === 0
                icon: root.query.length > 0 ? "search_off" : "image"
                title: root.query.length > 0 ? Translation.tr("Nothing by that name") : Translation.tr("No wallpapers in this folder")
                note: root.query.length > 0 ? Translation.tr("Try another word") : Wallpapers.effectiveDirectory
            }
        }
    }
}
