pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import qs.modules.waffle.looks

ClippingRectangle {
    id: tile

    property string title: ""
    property string picture: ""
    property bool on: false
    readonly property bool awake: tile.on || pointer.hovered || tile.activeFocus
    readonly property int pad: Lattice.space4
    signal toggled()

    implicitHeight: Lattice.s(156)
    radius: Lattice.radiusCard
    color: pointer.pressed ? Looks.settings.cardPressed : pointer.hovered || tile.activeFocus ? Looks.settings.cardHover : Looks.settings.card
    border.width: 1
    border.color: Looks.settings.cardStroke
    activeFocusOnTab: true
    Keys.onReturnPressed: tile.toggled()
    Keys.onEnterPressed: tile.toggled()
    Keys.onSpacePressed: tile.toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.name: tile.title
    Accessible.checkable: true
    Accessible.checked: tile.on
    Accessible.onPressAction: tile.toggled()
    Behavior on color { animation: ColorAnimation { duration: Lattice.brisk } }

    Item {
        id: stage
        property real wake: tile.awake ? 1 : 0
        anchors.fill: parent
        layer.enabled: stage.wake < 1
        layer.effect: MultiEffect { saturation: stage.wake - 1 }
        Behavior on wake { animation: NumberAnimation { duration: Lattice.slow; easing.type: Easing.OutCubic } }

        ClippingRectangle {
            id: desk
            x: tile.pad
            y: head.height
            width: tile.width - x
            height: tile.height - y
            topLeftRadius: Lattice.radiusCard
            color: Looks.settings.wallpaperStandIn
            StyledImage {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: Wallpapers.effectiveWallpaperUrl
                sourceSize.width: 512
                asynchronous: true
            }
            Image {
                id: shot
                readonly property real ratio: shot.implicitHeight > 0 ? shot.implicitWidth / shot.implicitHeight : 1
                width: Math.round(Math.min(desk.width - Lattice.s(24), (desk.height - Lattice.s(20)) * shot.ratio))
                height: Math.round(width / shot.ratio)
                x: Math.round((desk.width - width) / 2)
                y: Math.round((desk.height - height) / 2)
                source: tile.picture
                asynchronous: true
                mipmap: true
                retainWhileLoading: true
            }
        }
    }
    Item {
        id: head
        width: tile.width
        height: Lattice.s(44)
        LText {
            anchors { left: parent.left; leftMargin: tile.pad; right: mark.left; rightMargin: Lattice.space3; verticalCenter: parent.verticalCenter }
            text: tile.title
            strong: true
            elide: Text.ElideRight
        }
        LIcon {
            id: mark
            anchors { right: parent.right; rightMargin: tile.pad; verticalCenter: parent.verticalCenter }
            name: tile.on ? "checkmark" : "add"
            color: tile.on ? Lattice.accent : tile.awake ? Lattice.text : Lattice.textTertiary
            size: Lattice.s(16)
        }
    }

    WFocusVisual { shown: tile.activeFocus; radius: tile.radius; margin: 0 }
    LPointer {
        id: pointer
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.toggled()
    }
}
