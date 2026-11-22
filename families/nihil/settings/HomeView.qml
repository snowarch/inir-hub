pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import "NihilOptions.js" as Options
import "../state/NihilProfiles.js" as Profiles

// Settings' first page: the desktop as it stands over its wallpaper, the switches people reach for most, and a way into
// every page.
NScroller {
    id: root

    required property var host

    readonly property var nihil: Config.options?.nihil
    readonly property int hour: DateTime.clock.date.getHours()
    readonly property string greeting: root.hour >= 5 && root.hour < 12 ? Translation.tr("Good morning")
        : root.hour >= 12 && root.hour < 19 ? Translation.tr("Good afternoon") : Translation.tr("Good evening")
    readonly property string profileName: {
        const worn = Profiles.list.find(profile => profile.id === (root.nihil?.profile ?? "vertical"))
        return worn ? Translation.tr(worn.name) : Translation.tr("Custom")
    }
    readonly property bool shellOverview: root.nihil?.overview?.engine === "shell"
    // A switch writes `yes` or `no`; `says` names the two states when "On" and "Off" would not.
    readonly property var quick: [
        { glyph: "moon", word: "Dark mode", key: "look.scheme", yes: "dark", no: "light" },
        { glyph: "contrast", word: "Blur", key: "look.blur", yes: true, no: false },
        { glyph: "pin", word: "Dock", key: "modules.dock", yes: true, no: false },
        { glyph: "bolt", word: "Hot corner", key: "modules.hotCorner", yes: true, no: false },
        { glyph: "grid", word: "Overview", key: "overview.engine", yes: "shell", no: "compositor",
          says: ["NiHiL", "Compositor"] }
    ]
    readonly property int split: Options.pages.findIndex(page => (page.heading ?? "").length > 0)
    readonly property var groups: [
        { title: "NiHiL", pages: Options.pages.slice(0, root.split).filter(page => page.view !== "home") },
        { title: Options.pages[root.split].heading, pages: Options.pages.slice(root.split) }
    ]
    readonly property real gap: NihilStyle.s(10)

    spacing: NihilStyle.s(26)
    bottomPad: NihilStyle.s(32)

    // The desktop as it stands: the wallpaper, the greeting and what is worn.
    ClippingRectangle {
        width: root.innerWidth
        height: NihilStyle.s(236)
        radius: NihilStyle.r(26)
        color: NihilStyle.inset

        Image {
            anchors.fill: parent
            source: Wallpapers.effectiveWallpaperUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: root.innerWidth
        }
        // The words stay readable over any picture.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.25; color: Qt.alpha("#0B0C0F", 0) }
                GradientStop { position: 1; color: Qt.alpha("#0B0C0F", 0.82) }
            }
        }

        Column {
            x: NihilStyle.s(26)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: NihilStyle.s(22)
            width: parent.width - NihilStyle.s(52) - shuffle.width
            spacing: NihilStyle.s(6)

            NText {
                text: DateTime.date
                font.pixelSize: NihilStyle.textSmall
                font.weight: Font.Medium
                color: Qt.alpha("#FFFFFF", 0.78)
            }
            NDisplay {
                width: parent.width
                text: root.greeting
                size: NihilStyle.s(40)
                color: "#FFFFFF"
                rightPadding: NihilStyle.s(4)
            }
            Item { width: 1; height: NihilStyle.s(6) }
            Flow {
                width: parent.width
                spacing: NihilStyle.s(8)

                Repeater {
                    model: [
                        { glyph: "dashboard_customize", word: root.profileName },
                        { glyph: "grid", word: root.shellOverview ? Translation.tr("Drawn by NiHiL") : Translation.tr("The compositor's own") },
                        { glyph: "palette", word: Translation.tr(root.nihil?.look?.scheme === "light" ? "Light" : "Dark"), dot: NihilStyle.accent }
                    ]

                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        width: facts.implicitWidth + NihilStyle.s(24)
                        height: NihilStyle.s(30)
                        radius: height / 2
                        color: Qt.alpha("#FFFFFF", 0.14)
                        border.width: 1
                        border.color: Qt.alpha("#FFFFFF", 0.18)

                        Row {
                            id: facts
                            anchors.centerIn: parent
                            spacing: NihilStyle.s(8)
                            NIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: chip.modelData.glyph
                                size: NihilStyle.s(15)
                                color: "#FFFFFF"
                            }
                            NText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: chip.modelData.word
                                font.pixelSize: NihilStyle.textSmall
                                font.weight: Font.Medium
                                color: "#FFFFFF"
                            }
                            Rectangle {
                                visible: chip.modelData.dot !== undefined
                                anchors.verticalCenter: parent.verticalCenter
                                width: NihilStyle.s(10)
                                height: width
                                radius: width / 2
                                color: chip.modelData.dot ?? "transparent"
                            }
                        }
                    }
                }
            }
        }

        // The wallpaper itself: choose one, or move on to the next.
        Row {
            id: shuffle
            anchors.right: parent.right
            anchors.rightMargin: NihilStyle.s(22)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: NihilStyle.s(22)
            spacing: NihilStyle.s(6)

            Repeater {
                model: [
                    { glyph: "image", word: Translation.tr("Wallpapers"), act: "wallpapers", wide: true },
                    { glyph: "next", word: Translation.tr("Next wallpaper"), act: "nextWallpaper", wide: false }
                ]

                delegate: MouseArea {
                    id: key
                    required property var modelData
                    width: key.modelData.wide ? keyRow.implicitWidth + NihilStyle.s(28) : height
                    height: NihilStyle.s(36)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: key.modelData.word
                    onClicked: root.host.act(key.modelData.act)

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Qt.alpha("#FFFFFF", key.pressed ? 0.3 : key.containsMouse ? 0.24 : 0.16)
                        border.width: 1
                        border.color: Qt.alpha("#FFFFFF", 0.2)
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    Row {
                        id: keyRow
                        anchors.centerIn: parent
                        spacing: NihilStyle.s(8)
                        NIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: key.modelData.glyph
                            size: NihilStyle.s(16)
                            color: "#FFFFFF"
                        }
                        NText {
                            visible: key.modelData.wide
                            anchors.verticalCenter: parent.verticalCenter
                            text: key.modelData.word
                            font.pixelSize: NihilStyle.textSmall
                            font.weight: Font.Medium
                            color: "#FFFFFF"
                        }
                    }
                }
            }
        }
    }

    // The switches people reach for most, each one press away.
    Column {
        width: root.innerWidth
        spacing: NihilStyle.s(10)

        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Quick settings")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }
        Grid {
            id: switches
            readonly property int across: root.innerWidth >= NihilStyle.s(760) ? 5 : 3
            width: parent.width
            columns: switches.across
            spacing: root.gap

            Repeater {
                model: root.quick

                delegate: MouseArea {
                    id: tile
                    required property var modelData
                    readonly property bool on: root.host.read(tile.modelData.key) === tile.modelData.yes
                    readonly property var says: tile.modelData.says ?? ["On", "Off"]

                    width: (switches.width - root.gap * (switches.across - 1)) / switches.across
                    height: NihilStyle.s(76)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: Translation.tr(tile.modelData.word)
                    Accessible.checked: tile.on
                    onClicked: root.host.write(tile.modelData.key, tile.on ? tile.modelData.no : tile.modelData.yes)

                    NInset {
                        anchors.fill: parent
                        radius: NihilStyle.r(20)
                        highlighted: tile.on ? 1 : 0
                        hovered: tile.containsMouse
                    }
                    Rectangle {
                        id: mark
                        x: NihilStyle.s(14)
                        anchors.verticalCenter: parent.verticalCenter
                        width: NihilStyle.s(40)
                        height: width
                        radius: width / 2
                        color: tile.on ? NihilStyle.accent : NihilStyle.fill
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }

                        NIcon {
                            anchors.centerIn: parent
                            text: tile.modelData.glyph
                            size: NihilStyle.s(18)
                            color: tile.on ? NihilStyle.accentText : NihilStyle.textSecondary
                        }
                    }
                    Column {
                        anchors.left: mark.right
                        anchors.leftMargin: NihilStyle.s(12)
                        anchors.right: parent.right
                        anchors.rightMargin: NihilStyle.s(12)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: NihilStyle.s(2)

                        NText {
                            width: parent.width
                            text: Translation.tr(tile.modelData.word)
                            elide: Text.ElideRight
                            font.pixelSize: NihilStyle.textBody
                            font.weight: Font.Medium
                        }
                        NText {
                            width: parent.width
                            text: Translation.tr(tile.on ? tile.says[0] : tile.says[1])
                            elide: Text.ElideRight
                            font.pixelSize: NihilStyle.textCaption
                            color: NihilStyle.textSecondary
                        }
                    }
                }
            }
        }
    }

    // Every page, NiHiL's own first, then the computer's.
    Repeater {
        model: root.groups

        delegate: Column {
            id: group
            required property var modelData
            width: root.innerWidth
            spacing: NihilStyle.s(10)

            NText {
                x: NihilStyle.s(18)
                text: Translation.tr(group.modelData.title)
                font.pixelSize: NihilStyle.textSmall
                font.weight: Font.DemiBold
                color: NihilStyle.textSecondary
            }
            Grid {
                id: doors
                readonly property int across: root.innerWidth >= NihilStyle.s(720) ? 3 : 2
                width: parent.width
                columns: doors.across
                spacing: root.gap

                Repeater {
                    model: group.modelData.pages

                    delegate: MouseArea {
                        id: door
                        required property var modelData

                        width: (doors.width - root.gap * (doors.across - 1)) / doors.across
                        height: NihilStyle.s(84)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.Button
                        Accessible.name: Translation.tr(door.modelData.title)
                        onClicked: root.host.goTo(door.modelData.id)

                        NInset {
                            anchors.fill: parent
                            radius: NihilStyle.r(20)
                            hovered: door.containsMouse
                        }
                        Rectangle {
                            id: seal
                            x: NihilStyle.s(14)
                            anchors.verticalCenter: parent.verticalCenter
                            width: NihilStyle.s(40)
                            height: width
                            radius: width / 2
                            color: door.containsMouse ? NihilStyle.accent : NihilStyle.fill
                            Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }

                            NIcon {
                                anchors.centerIn: parent
                                text: door.modelData.glyph ?? "tune"
                                size: NihilStyle.s(18)
                                color: door.containsMouse ? NihilStyle.accentText : NihilStyle.text
                            }
                        }
                        Column {
                            anchors.left: seal.right
                            anchors.leftMargin: NihilStyle.s(14)
                            anchors.right: parent.right
                            anchors.rightMargin: NihilStyle.s(14)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: NihilStyle.s(3)

                            NText {
                                width: parent.width
                                text: Translation.tr(door.modelData.title)
                                elide: Text.ElideRight
                                font.pixelSize: NihilStyle.textBody
                                font.weight: Font.DemiBold
                            }
                            NText {
                                width: parent.width
                                text: Translation.tr(door.modelData.summary ?? "")
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                font.pixelSize: NihilStyle.textCaption
                                color: NihilStyle.textSecondary
                            }
                        }
                    }
                }
            }
        }
    }
}
