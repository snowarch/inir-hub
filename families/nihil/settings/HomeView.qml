pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import "NihilOptions.js" as Options
import "../state/NihilProfiles.js" as Profiles

// Settings' first page: the desktop as it stands over its wallpaper, with the accent to wear; then the look, the parts
// people turn on and off most, and the keys NiHiL answers to. The side lists every page, so Home does not.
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
    // The look, as Appearance sets it: the same rows.
    readonly property var lookRows: ["look.scheme", "look.material", "look.blur"]
        .map(key => Options.allRows().find(row => row.key === key && !row.module)).filter(row => row)
    // The parts people turn on and off most.
    readonly property var quick: [
        { glyph: "dock_to_bottom", word: "Dock", key: "modules.dock" },
        { glyph: "bolt", word: "Hot corner", key: "modules.hotCorner" },
        { glyph: "layers", word: "Workspace list", key: "modules.thumbnails" },
        { glyph: "search", word: "Search line", key: "search.showEntry" },
        { glyph: "volume_up", word: "Volume popup", key: "modules.osd" },
        { glyph: "notifications", word: "Notifications", key: "modules.notifications" }
    ]
    // NiHiL's own keys, inside its surfaces; the compositor's keys are its own.
    readonly property bool escapeCloses: (root.nihil?.overview?.escapeKey ?? "default") === "close"
    readonly property var keys: [
        { caps: ["Alt", "1–9"], word: "A page of the dashboard" },
        { caps: ["Ctrl", "Tab"], word: "The next page, here and in the dashboard" },
        { caps: ["Ctrl", "F"], word: "Search the page" },
        { caps: ["Esc"], word: root.escapeCloses ? "Close at once" : "One view back" },
        { caps: ["A–Z"], word: "Search, typed over the overview" },
        { caps: ["Page Up", "Page Down"], word: "Another workspace, in the overview", off: !(root.nihil?.overview?.pageShortcuts ?? true) }
    ].filter(item => !item.off)
    readonly property real gap: NihilStyle.s(10)

    spacing: NihilStyle.s(26)
    bottomPad: NihilStyle.s(32)

    // The desktop as it stands: the wallpaper, the greeting, the profile worn and the accent over it.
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
                GradientStop { position: 0.25; color: Qt.alpha(NihilStyle.pictureShade, 0) }
                GradientStop { position: 1; color: Qt.alpha(NihilStyle.pictureShade, 0.82) }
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
                color: Qt.alpha(NihilStyle.pictureInk, 0.78)
            }
            NDisplay {
                width: parent.width
                text: root.greeting
                size: NihilStyle.s(40)
                color: NihilStyle.pictureInk
                rightPadding: NihilStyle.s(4)
            }
            Item { width: 1; height: NihilStyle.s(8) }
            AccentSwatches {
                host: root.host
                availableWidth: parent.width
            }
        }
        // The profile worn, and the way to the others.
        MouseArea {
            id: worn
            x: NihilStyle.s(22)
            y: NihilStyle.s(22)
            width: Math.ceil(wornRow.implicitWidth + NihilStyle.s(28))
            height: NihilStyle.s(34)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Profiles")
            Keys.onSpacePressed: root.host.goTo("profiles")
            Keys.onReturnPressed: root.host.goTo("profiles")
            onClicked: root.host.goTo("profiles")

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Qt.alpha(NihilStyle.pictureShade, worn.pressed ? 0.62 : worn.containsMouse ? 0.52 : 0.4)
                border.width: 1
                border.color: Qt.alpha(NihilStyle.pictureInk, 0.16)
                Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
            }
            Row {
                id: wornRow
                x: Math.round((worn.width - width) / 2)
                y: Math.round((worn.height - height) / 2)
                spacing: NihilStyle.s(8)
                NIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "dashboard_customize"
                    size: NihilStyle.s(15)
                    color: NihilStyle.pictureInk
                }
                NText {
                    anchors.verticalCenter: parent.verticalCenter
                    // Whole pixels: the chevron after it lands on the grid.
                    width: Math.ceil(implicitWidth)
                    text: root.profileName
                    font.pixelSize: NihilStyle.textSmall
                    font.weight: Font.Medium
                    color: NihilStyle.pictureInk
                }
                NIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "chevron_right"
                    size: NihilStyle.s(15)
                    color: Qt.alpha(NihilStyle.pictureInk, 0.7)
                }
            }
            NFocusRing { round: height / 2 }
        }

        // The wallpaper itself: choose one, or move on to the next.
        Row {
            id: shuffle
            // On whole pixels, so the glyphs in its keys stay sharp.
            x: Math.round(parent.width - width - NihilStyle.s(22))
            y: Math.round(parent.height - height - NihilStyle.s(22))
            spacing: NihilStyle.s(6)

            Repeater {
                model: [
                    { glyph: "image", word: Translation.tr("Wallpapers"), act: "wallpapers", wide: true },
                    { glyph: "next", word: Translation.tr("Next wallpaper"), act: "nextWallpaper", wide: false }
                ]

                delegate: MouseArea {
                    id: key
                    required property var modelData
                    width: key.modelData.wide ? Math.ceil(keyRow.implicitWidth + NihilStyle.s(28)) : height
                    height: NihilStyle.s(36)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: key.modelData.word
                    activeFocusOnTab: true
                    Keys.onSpacePressed: root.host.act(key.modelData.act)
                    Keys.onReturnPressed: root.host.act(key.modelData.act)
                    onClicked: root.host.act(key.modelData.act)

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Qt.alpha(NihilStyle.pictureInk, key.pressed ? 0.3 : key.containsMouse ? 0.24 : 0.16)
                        border.width: 1
                        border.color: Qt.alpha(NihilStyle.pictureInk, 0.2)
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    Row {
                        id: keyRow
                        x: Math.round((key.width - width) / 2)
                        y: Math.round((key.height - height) / 2)
                        spacing: NihilStyle.s(8)
                        NIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: key.modelData.glyph
                            size: NihilStyle.s(16)
                            color: NihilStyle.pictureInk
                        }
                        NText {
                            visible: key.modelData.wide
                            anchors.verticalCenter: parent.verticalCenter
                            text: key.modelData.word
                            font.pixelSize: NihilStyle.textSmall
                            font.weight: Font.Medium
                            color: NihilStyle.pictureInk
                        }
                    }
                    NFocusRing { round: height / 2 }
                }
            }
        }
    }


    // The look: scheme, material and blur, as Appearance sets them.
    Column {
        width: root.innerWidth
        spacing: NihilStyle.s(10)

        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Look")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }
        Rectangle {
            width: parent.width
            height: look.implicitHeight
            radius: NihilStyle.r(22)
            color: NihilStyle.fill
            border.width: 1
            border.color: NihilStyle.border

            Column {
                id: look
                x: NihilStyle.s(20)
                width: parent.width - NihilStyle.s(40)
                Repeater {
                    model: root.lookRows
                    delegate: SettingRow {
                        required property var modelData
                        width: look.width
                        option: modelData
                        host: root.host
                    }
                }
            }
        }
    }

    // The parts people turn on and off most, each one press away.
    Column {
        width: root.innerWidth
        spacing: NihilStyle.s(10)

        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("On the desktop")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }
        Grid {
            id: switches
            readonly property int across: root.innerWidth >= NihilStyle.s(640) ? 3 : 2
            width: parent.width
            columns: switches.across
            spacing: root.gap

            Repeater {
                model: root.quick

                delegate: MouseArea {
                    id: tile
                    required property var modelData
                    readonly property bool on: root.host.read(tile.modelData.key) !== false
                    function flip(): void { root.host.write(tile.modelData.key, !tile.on) }

                    width: Math.floor((switches.width - root.gap * (switches.across - 1)) / switches.across)
                    height: NihilStyle.s(64)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    activeFocusOnTab: true
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: Translation.tr(tile.modelData.word)
                    Accessible.checked: tile.on
                    Keys.onSpacePressed: tile.flip()
                    Keys.onReturnPressed: tile.flip()
                    onClicked: tile.flip()

                    Rectangle {
                        anchors.fill: parent
                        radius: NihilStyle.r(20)
                        color: tile.pressed ? NihilStyle.fillPressed : tile.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
                        border.width: 1
                        border.color: NihilStyle.border
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    NIcon {
                        id: mark
                        x: NihilStyle.s(18)
                        anchors.verticalCenter: parent.verticalCenter
                        text: tile.modelData.glyph
                        size: NihilStyle.s(20)
                        color: tile.on ? NihilStyle.text : NihilStyle.textTertiary
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    NText {
                        anchors.left: mark.right
                        anchors.leftMargin: NihilStyle.s(14)
                        anchors.right: flick.left
                        anchors.rightMargin: NihilStyle.s(10)
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr(tile.modelData.word)
                        elide: Text.ElideRight
                        font.pixelSize: NihilStyle.textBody
                        font.weight: Font.Medium
                        color: tile.on ? NihilStyle.text : NihilStyle.textSecondary
                    }
                    NSwitch {
                        id: flick
                        anchors.right: parent.right
                        anchors.rightMargin: NihilStyle.s(16)
                        anchors.verticalCenter: parent.verticalCenter
                        activeFocusOnTab: false
                        name: Translation.tr(tile.modelData.word)
                        on: tile.on
                        onToggled: tile.flip()
                    }
                    NFocusRing { round: NihilStyle.r(20) }
                }
            }
        }
    }

    // NiHiL's keys, so the keyboard reaches everything the pointer does.
    Column {
        width: root.innerWidth
        spacing: NihilStyle.s(10)

        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Keys")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }
        Rectangle {
            width: parent.width
            height: keyGrid.implicitHeight + NihilStyle.s(16)
            radius: NihilStyle.r(22)
            color: NihilStyle.fill
            border.width: 1
            border.color: NihilStyle.border

            Grid {
                id: keyGrid
                x: NihilStyle.s(20)
                y: NihilStyle.s(8)
                readonly property int across: root.innerWidth >= NihilStyle.s(640) ? 2 : 1
                width: parent.width - NihilStyle.s(40)
                columns: keyGrid.across
                columnSpacing: NihilStyle.s(28)

                Repeater {
                    model: root.keys

                    delegate: Item {
                        id: line
                        required property var modelData
                        width: Math.floor((keyGrid.width - keyGrid.columnSpacing * (keyGrid.across - 1)) / keyGrid.across)
                        height: NihilStyle.s(48)

                        Row {
                            id: caps
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: NihilStyle.s(4)
                            Repeater {
                                model: line.modelData.caps
                                delegate: Rectangle {
                                    id: cap
                                    required property string modelData
                                    width: Math.max(height, word.implicitWidth + NihilStyle.s(16))
                                    height: NihilStyle.s(26)
                                    radius: NihilStyle.s(7)
                                    color: NihilStyle.fillHover
                                    border.width: 1
                                    border.color: NihilStyle.border
                                    NText {
                                        id: word
                                        anchors.centerIn: parent
                                        text: cap.modelData
                                        figures: true
                                        font.pixelSize: NihilStyle.textCaption
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                        NText {
                            anchors.left: caps.right
                            anchors.leftMargin: NihilStyle.s(14)
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: Translation.tr(line.modelData.word)
                            elide: Text.ElideRight
                            font.pixelSize: NihilStyle.textSmall
                            color: NihilStyle.textSecondary
                        }
                    }
                }
            }
        }
    }
}
