pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.waffle.looks
import qs.modules.waffle.welcome

ClippingRectangle {
    id: tile

    property var page: ({})
    readonly property string art: tile.page?.art ?? ""
    readonly property bool awake: pointer.hovered || tile.activeFocus
    readonly property int pad: Lattice.space5
    readonly property real artTop: Math.max(Lattice.s(72), words.y + words.implicitHeight + Lattice.space4)
    signal opened()

    implicitHeight: Lattice.s(176)
    radius: Lattice.radiusCard
    color: pointer.pressed ? Looks.settings.cardPressed : tile.awake ? Looks.settings.cardHover : Looks.settings.card
    border.width: 1
    border.color: Looks.settings.cardStroke
    activeFocusOnTab: true
    Keys.onReturnPressed: tile.opened()
    Keys.onEnterPressed: tile.opened()
    Keys.onSpacePressed: tile.opened()
    Accessible.role: Accessible.Link
    Accessible.name: tile.page?.name ?? ""
    Accessible.description: tile.page?.desc ?? ""
    Accessible.onPressAction: tile.opened()
    Behavior on color { animation: ColorAnimation { duration: Lattice.brisk } }

    Item {
        id: stage
        property real wake: tile.awake ? 1 : 0
        anchors.fill: parent
        layer.enabled: tile.art.length > 0 && stage.wake < 1
        layer.effect: MultiEffect { saturation: stage.wake - 1 }
        Behavior on wake { animation: NumberAnimation { duration: Lattice.slow; easing.type: Easing.OutCubic } }

        Loader {
            x: tile.pad
            y: tile.artTop
            width: tile.width - tile.pad
            height: tile.height - tile.artTop
            sourceComponent: tile.art === "palette" ? paletteArt : tile.art.length > 0 ? desktopArt : null
        }
        FluentIcon {
            id: shade
            visible: tile.art.length === 0
            x: tile.width - width + Lattice.s(22)
            y: tile.height - height + Lattice.s(30)
            icon: tile.page?.glyph ?? tile.page?.icon ?? ""
            filled: true
            implicitSize: Lattice.s(136)
            roundToIconSize: false
            opacity: 0.1 * (1 - stage.wake)
            color: Lattice.text
        }
        FluentIcon {
            visible: shade.visible && opacity > 0
            x: shade.x
            y: shade.y
            icon: shade.icon
            filled: true
            implicitSize: shade.implicitSize
            roundToIconSize: false
            opacity: stage.wake
            color: Lattice.accent
        }
    }

    Component {
        id: desktopArt
        ClippingRectangle {
            topLeftRadius: Lattice.radiusCard
            color: Looks.settings.wallpaperStandIn
            StyledImage {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: Wallpapers.effectiveWallpaperUrl
                sourceSize.width: 512
                asynchronous: true
            }
            Loader {
                anchors.fill: parent
                active: tile.art === "taskbar"
                sourceComponent: WaffleDesktop {}
            }
        }
    }
    Component {
        id: paletteArt
        Item {
            Repeater {
                model: [Lattice.accent, Appearance.colors.colSecondary, Appearance.colors.colTertiary, Appearance.colors.colPrimaryContainer]
                Rectangle {
                    required property color modelData
                    required property int index
                    z: -index
                    width: Lattice.s(116)
                    height: width
                    radius: width / 2
                    x: index * Lattice.s(54)
                    y: 0
                    color: modelData
                }
            }
        }
    }

    ColumnLayout {
        id: words
        x: tile.pad
        y: Lattice.space4
        width: tile.width - 2 * tile.pad
        spacing: Lattice.space1
        RowLayout {
            Layout.fillWidth: true
            spacing: Lattice.space3
            LText {
                Layout.fillWidth: true
                text: tile.page?.name ?? ""
                strong: true
            }
            LIcon {
                name: "chevron-right"
                color: tile.awake ? Lattice.text : Lattice.textTertiary
                size: Lattice.s(14)
            }
        }
        LText {
            Layout.fillWidth: true
            text: tile.page?.desc ?? ""
            kind: "caption"
            color: Lattice.textSecondary
            wrapMode: Text.WordWrap
            maximumLineCount: 2
        }
    }

    WFocusVisual { shown: tile.activeFocus; radius: tile.radius; margin: 0 }
    LPointer {
        id: pointer
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.opened()
    }
}
