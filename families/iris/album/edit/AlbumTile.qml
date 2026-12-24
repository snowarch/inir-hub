pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// One widget in the gallery: a picture of the widget itself, as wide as it really is beside the others, and its name
// under it. One that is out on the desktop carries a check at its corner; under the hand the corner says what a click does.
AlbumPull {
    id: root

    required modelData
    // The one Enter takes from the search field.
    property bool marked: false
    // Tab lands on it: one of each aisle, and the arrows go on from there.
    property bool stop: false
    readonly property bool hot: root.containsMouse || takeOff.containsMouse || root.activeFocus || root.marked
    readonly property real caption: Math.round(24 * root.d)
    readonly property real side: Math.max(0, root.height - root.caption)
    // The picture is as big as its widget: its shape is the tile's, held to a square and to a banner.
    readonly property real shape: shot.status === Image.Ready && shot.implicitHeight > 0 ? Math.max(1, Math.min(2.2, shot.implicitWidth / shot.implicitHeight)) : 1

    picture: plate
    width: Math.max(Math.round(root.side * root.shape), Math.min(name.implicitWidth, Math.round(root.side * 1.25)))
    activeFocusOnTab: activeFocus || root.stop
    Accessible.role: Accessible.Button
    Accessible.name: root.on ? Translation.tr("%1, on the desktop").arg(root.modelData.name) : Translation.tr("Add %1").arg(root.modelData.name)
    Accessible.description: root.modelData.about ?? ""
    Accessible.onPressAction: root.taken(false)
    Keys.onReturnPressed: root.taken(true)
    Keys.onEnterPressed: root.taken(true)
    Keys.onSpacePressed: root.taken(true)
    Keys.onDeletePressed: root.putBack()

    Rectangle {
        id: plate
        width: parent.width
        height: root.side
        radius: IrisStyle.radiusCard
        color: root.hot ? IrisTone.key : IrisTone.light ? IrisTone.ground : IrisTone.card
        opacity: root.lifted ? 0.4 : 1
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
        IrisImage {
            id: shot
            anchors.fill: parent
            anchors.margins: Math.round(6 * root.d)
            source: root.pictureUrl
            decodeWidth: Math.round(root.side * 3)
            decodeHeight: Math.round(root.side * 1.5)
            fillMode: Image.PreserveAspectFit
            visible: root.pictured
        }
        MaterialSymbol {
            anchors.centerIn: parent
            visible: !root.pictured
            text: root.modelData.glyph || "widgets"
            fill: 1
            iconSize: Math.round(root.side * 0.32)
            color: IrisTone.ink3
        }
        Rectangle {
            anchors.fill: parent
            visible: root.activeFocus || root.marked
            radius: plate.radius
            color: "transparent"
            border.width: 2
            border.color: IrisTone.spark
        }
    }
    // Its state, and what a click does, on the picture's corner.
    Rectangle {
        id: corner
        x: plate.width - width - Math.round(6 * root.d)
        y: Math.round(6 * root.d)
        width: Math.round(20 * root.d)
        height: width
        radius: width / 2
        opacity: root.on || root.hot ? 1 : 0
        visible: opacity > 0.01
        color: takeOff.containsMouse ? IrisStyle.danger : root.on ? IrisTone.voice : IrisTone.solid
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(120); easing.type: IrisStyle.feedbackEasing } }
        MaterialSymbol {
            anchors.centerIn: parent
            text: !root.on ? "add" : root.hot ? "remove" : "check"
            iconSize: Math.round(15 * root.d)
            font.weight: IrisStyle.weight(Font.Bold)
            color: takeOff.containsMouse ? IrisStyle.inkOnDanger : root.on ? IrisTone.voiceInk : IrisTone.solidInk
        }
        MouseArea {
            id: takeOff
            anchors.fill: parent
            anchors.margins: -Math.round(4 * root.d)
            enabled: root.on
            hoverEnabled: enabled
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Remove %1").arg(root.modelData.name)
            onClicked: root.putBack()
        }
    }
    IrisText {
        id: name
        y: root.side + Math.round(6 * root.d)
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.modelData.name
        elide: Text.ElideRight
        color: root.hot || root.on ? IrisTone.ink : IrisTone.ink2
        font.pixelSize: IrisStyle.typeMeta
        font.weight: IrisStyle.weight(Font.Medium)
    }
}
