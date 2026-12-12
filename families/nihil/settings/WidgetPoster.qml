import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import qs.modules.nihil.style

MouseArea {
    id: root

    property string title: ""
    property string glyph: "widgets"
    property string picture: ""
    property bool on: false
    property bool wide: false
    readonly property bool awake: root.wide || root.on || root.containsMouse || root.activeFocus || keys.containsMouse || keys.activeFocus
    readonly property int pad: NihilStyle.s(root.wide ? 20 : 14)
    signal toggled()

    implicitHeight: NihilStyle.s(root.wide ? 216 : 164)
    hoverEnabled: !root.wide
    cursorShape: root.wide ? Qt.ArrowCursor : Qt.PointingHandCursor
    activeFocusOnTab: activeFocus || !root.wide
    Keys.onReturnPressed: root.clicked(null)
    Keys.onSpacePressed: root.clicked(null)
    Accessible.role: Accessible.Button
    Accessible.name: root.title
    Accessible.description: root.on ? Translation.tr("On the desktop") : ""

    Rectangle {
        anchors.fill: parent
        radius: NihilStyle.radiusCard
        color: root.pressed ? NihilStyle.fillPressed : root.containsMouse ? NihilStyle.fillHover : NihilStyle.fill
        border.width: 1
        border.color: NihilStyle.border
        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
    }
    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: NihilStyle.radiusCard - 1
        color: "transparent"

        Item {
            id: art
            property real wake: root.awake ? 1 : 0
            anchors.fill: parent
            layer.enabled: art.wake < 1
            layer.effect: MultiEffect { saturation: art.wake - 1 }
            Behavior on wake { NumberAnimation { duration: NihilStyle.durationShort * 2; easing.type: Easing.OutCubic } }

            ClippingRectangle {
                id: stage
                visible: shot.status === Image.Ready
                x: root.pad
                y: NihilStyle.s(root.wide ? 60 : 50)
                width: art.width - x
                height: art.height - y
                topLeftRadius: NihilStyle.r(16)
                color: NihilStyle.inset
                NWallpaperPreview { anchors.fill: parent }
                Rectangle { anchors.fill: parent; color: Qt.alpha(NihilStyle.pictureShade, 0.3) }
                Image {
                    id: shot
                    readonly property real ratio: implicitHeight > 0 ? implicitWidth / implicitHeight : 1
                    readonly property real room: stage.height - NihilStyle.s(20)
                    width: Math.round(Math.min(stage.width - NihilStyle.s(24), shot.room * shot.ratio))
                    height: Math.round(width / shot.ratio)
                    x: Math.round((stage.width - width) / 2)
                    y: Math.round((stage.height - height) / 2)
                    source: root.picture
                    asynchronous: true
                    mipmap: true
                    retainWhileLoading: true
                }
            }
            NIcon {
                visible: !stage.visible
                x: Math.round(art.width - width * 0.84)
                y: Math.round(art.height - height * 0.8)
                text: root.glyph
                size: NihilStyle.s(108)
                color: root.awake ? NihilStyle.accent : Qt.alpha(NihilStyle.text, 0.12)
                Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
            }
        }
    }
    NText {
        x: root.pad
        anchors.verticalCenter: keys.verticalCenter
        width: (root.wide ? root.width - root.pad : keys.x - NihilStyle.s(6)) - x
        text: root.title
        elide: Text.ElideRight
        font.pixelSize: root.wide ? NihilStyle.s(20) : NihilStyle.textSmall
        font.weight: Font.DemiBold
    }
    NButton {
        id: keys
        visible: !root.wide
        x: root.width - width - NihilStyle.s(root.wide ? 16 : 10)
        y: NihilStyle.s(root.wide ? 14 : 10)
        width: NihilStyle.s(30)
        height: width
        icon: root.on ? "check" : "add"
        iconSize: NihilStyle.s(16)
        tone: "transparent"
        hoverBorder: "transparent"
        highlighted: root.on
        ink: root.awake ? NihilStyle.text : NihilStyle.textTertiary
        Accessible.name: Translation.tr("On the desktop") + ", " + root.title
        Accessible.checkable: true
        Accessible.checked: root.on
        onClicked: root.toggled()
    }
    NFocusRing { gap: 0; round: NihilStyle.radiusCard }
}
