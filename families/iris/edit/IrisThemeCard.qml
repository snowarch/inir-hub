pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.settings

MouseArea {
    id: card

    required property var theme
    property var screen: GlobalStates.focusedScreen
    property bool settingsHistory: false
    property var wearer: null
    property bool shareable: true
    property bool lit: false
    signal shareRequested()

    readonly property real d: IrisStyle.density
    readonly property var look: IrisThemes.swatch(card.theme)
    readonly property bool current: IrisThemes.activeId === card.theme.id
    readonly property bool mine: Boolean(card.theme.user)
    readonly property bool awake: card.lit || card.current || card.containsMouse || card.activeFocus
    readonly property real s: Math.max(0.35, Math.min(1.45, card.look.shape))
    readonly property bool lightPlate: {
        const c = card.look.surface
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b > 0.55
    }
    readonly property color ink: card.lightPlate ? "#16161a" : "#f4f4f6" // iris-literal: ink over the theme this card shows, not the worn one
    readonly property real pad: Math.round(Math.max(13 * card.d, Math.min(20, card.height * 0.1)))

    implicitHeight: Math.round(Math.max(132 * card.d, width * 0.66))
    hoverEnabled: true
    activeFocusOnTab: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Accessible.name: card.theme.name
    onClicked: card.wear()
    Keys.onReturnPressed: card.wear()
    Keys.onSpacePressed: card.wear()

    function wear(): void {
        if (card.wearer) card.wearer(card.theme)
        else if (card.settingsHistory) IrisOptions.wearTheme(card.theme)
        else IrisEditHistory.applyTheme(card.theme)
    }

    ClippingRectangle {
        id: plate
        anchors.fill: parent
        radius: Math.round(18 * card.d * Math.min(1.25, card.s))
        color: card.look.surface

        Loader {
            anchors.fill: parent
            active: card.look.glass
            sourceComponent: Item {
                IrisWallpaperView {
                    anchors.fill: parent
                    screen: card.screen
                    live: false
                    decodeSize: Qt.size(Math.round(width), Math.round(height))
                }
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha(card.look.surface, Math.max(0.5, Math.min(0.86, card.look.tint + 0.22)))
                }
            }
        }

        Text {
            id: letters
            readonly property int size: Math.round(Math.min(plate.height * 0.86, plate.width * 0.5))
            x: Math.round(plate.width - implicitWidth * 0.9)
            y: Math.round(plate.height - baselineOffset + letters.size * 0.05)
            text: "Aa"
            color: card.awake ? card.look.accent : Qt.alpha(card.ink, 0.17)
            font.family: card.look.titleFont
            font.pixelSize: letters.size
            font.weight: card.look.figureWeight
            font.letterSpacing: -letters.size * 0.04
            Behavior on color { enabled: IrisStyle.motionEnabled; ColorAnimation { duration: 320; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(card.ink, 0.07)
            visible: card.pressed
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: plate.radius + 3
        color: "transparent"
        border.width: 2
        border.color: IrisStyle.accent
        visible: card.activeFocus
    }

    Text {
        id: name
        x: card.pad
        y: card.pad - Math.round(2 * card.d)
        width: card.width - 2 * card.pad - (tools.visible ? tools.width : 24 * card.d)
        text: card.theme.name
        color: card.ink
        font.family: card.look.titleFont
        font.pixelSize: Math.round(Math.max(16 * card.d, Math.min(23, card.height * 0.115)))
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    Text {
        anchors.left: name.left
        anchors.top: name.bottom
        anchors.topMargin: Math.round(2 * card.d)
        width: card.width - 2 * card.pad
        text: [card.look.glass ? Translation.tr("Glass") : Translation.tr("Solid"),
            card.s < 0.75 ? Translation.tr("Sharp") : card.s > 1.15 ? Translation.tr("Round") : Translation.tr("Soft"),
            String(card.look.titleFont).split(",")[0].replace(/ (Nerd Font( Mono| Propo)?|NF|NFM|NFP)$/, "")].join(" · ")
            + (card.mine && card.theme.author ? " · " + Translation.tr("by %1").arg(card.theme.author) : "")
        color: Qt.alpha(card.ink, 0.62)
        font.family: IrisStyle.fontMain
        font.pixelSize: IrisStyle.typeFootnote
        elide: Text.ElideRight
    }

    Row {
        x: card.pad
        anchors.bottom: parent.bottom
        anchors.bottomMargin: card.pad
        spacing: Math.round(4 * card.d)
        Repeater {
            model: [card.look.accent, card.look.highlight, Qt.alpha(card.ink, 0.42)]
            Rectangle {
                required property color modelData
                width: Math.round(16 * card.d)
                height: width
                radius: Math.min(width / 2, Math.round(6 * card.d * card.s))
                color: modelData
            }
        }
    }

    MaterialSymbol {
        anchors.right: parent.right
        anchors.rightMargin: card.pad
        anchors.verticalCenter: name.verticalCenter
        visible: card.current && !tools.visible
        text: "check"
        iconSize: Math.round(18 * card.d)
        color: card.ink
    }
    Row {
        id: tools
        anchors.right: parent.right
        anchors.rightMargin: Math.round(6 * card.d)
        anchors.verticalCenter: name.verticalCenter
        spacing: Math.round(2 * card.d)
        visible: card.shareable && card.containsMouse
        IrisIconButton { materialIcon: "ios_share"; Accessible.name: Translation.tr("Copy to share"); onClicked: card.shareRequested() }
        IrisIconButton { visible: card.mine; materialIcon: "delete"; Accessible.name: Translation.tr("Delete"); onClicked: card.settingsHistory ? IrisOptions.dropTheme(card.theme) : IrisThemes.remove(card.theme.id) }
    }
}
