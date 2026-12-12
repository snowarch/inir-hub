pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style

MouseArea {
    id: card

    property string title: ""
    property bool chosen: false
    property bool naming: false
    property bool tooled: false
    property real calm: 0
    property string restGlyph: ""
    property real titleRoom: keys.visible ? keys.width : rest.visible ? rest.width + Math.round(4 * card.d) : 0
    default property alias art: pieces.data
    property alias tools: keys.data
    signal named(string name)
    signal namingLeft()

    readonly property real d: IrisStyle.density
    readonly property url backdrop: Wallpapers.stillUrlFor(String((card.calm === 0 ? Wallpapers.internalPreviewPath : "") || Wallpapers.effectiveWallpaperPath || ""))
    readonly property bool hot: card.containsMouse || card.activeFocus
    readonly property bool awake: card.chosen || card.hot
    readonly property real pad: Math.round(10 * card.d)
    readonly property real head: Math.round(34 * card.d)
    readonly property real artWidth: card.width
    readonly property real artHeight: card.height - card.head

    hoverEnabled: true
    activeFocusOnTab: true
    cursorShape: Qt.PointingHandCursor
    Accessible.role: Accessible.Button
    Keys.onReturnPressed: card.clicked(null)
    Keys.onSpacePressed: card.clicked(null)

    ClippingRectangle {
        id: plate
        anchors.fill: parent
        radius: IrisStyle.radiusTile
        color: "#050507"

        Image {
            anchors.fill: parent
            source: card.backdrop
            sourceSize: card.calm > 0 ? Qt.size(2, 2) : Qt.size(Math.ceil(card.width / 64) * 128, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            retainWhileLoading: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.02, 0.02, 0.028, 0.88) }
                GradientStop { position: 0.4; color: Qt.rgba(0.02, 0.02, 0.028, 0.42 - 0.3 * stage.wake) }
                GradientStop { position: 1; color: Qt.rgba(0.02, 0.02, 0.028, 0.3 - 0.3 * stage.wake) }
            }
        }

        Item {
            id: stage
            property real wake: card.awake ? 1 : 0
            y: card.head
            width: card.artWidth
            height: card.artHeight
            clip: true
            Behavior on wake { enabled: IrisStyle.motionEnabled; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Item { id: pieces; anchors.fill: parent }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: plate.radius
        color: "transparent"
        border.width: 2
        border.color: IrisStyle.accent
        visible: card.activeFocus
    }

    IrisText {
        id: title
        x: card.pad
        width: card.width - card.pad - Math.max(card.pad, card.titleRoom)
        height: card.head
        verticalAlignment: Text.AlignVCenter
        visible: !card.naming
        text: card.title
        color: "#f6f6f8"
        font.pixelSize: IrisStyle.typeLabel
        font.weight: IrisStyle.weight(Font.DemiBold)
        elide: Text.ElideRight
    }
    MaterialSymbol {
        id: rest
        anchors.right: parent.right
        anchors.rightMargin: Math.round(8 * card.d)
        y: Math.round((card.head - height) / 2)
        visible: card.restGlyph.length > 0 && !keys.visible && !card.naming
        text: card.restGlyph
        iconSize: Math.round(17 * card.d)
        color: card.chosen ? IrisStyle.accent : "#f6f6f8"
    }
    Row {
        id: keys
        anchors.right: parent.right
        anchors.rightMargin: Math.round(3 * card.d)
        y: Math.round((card.head - height) / 2)
        visible: card.tooled && card.hot && !card.naming
    }

    Loader {
        x: card.pad
        width: card.width - 2 * card.pad
        height: card.head
        active: card.naming
        sourceComponent: TextInput {
            id: field
            property bool hadFocus: false
            verticalAlignment: TextInput.AlignVCenter
            text: card.title
            color: "#f6f6f8"
            selectionColor: IrisStyle.accent
            selectedTextColor: IrisStyle.inkOnAccent
            font.family: IrisStyle.fontMain
            font.pixelSize: IrisStyle.typeLabel
            font.weight: IrisStyle.weight(Font.DemiBold)
            clip: true
            Accessible.name: Translation.tr("Rename")
            Component.onCompleted: Qt.callLater(() => { field.forceActiveFocus(); field.selectAll() })
            onAccepted: card.named(field.text)
            onActiveFocusChanged: {
                if (field.activeFocus) field.hadFocus = true
                else if (field.hadFocus) card.named(field.text)
            }
            Keys.onEscapePressed: event => { field.hadFocus = false; card.namingLeft(); event.accepted = true }
            Rectangle {
                width: parent.width
                height: 1
                y: parent.height - Math.round(6 * card.d)
                color: IrisStyle.accent
            }
        }
    }
}
