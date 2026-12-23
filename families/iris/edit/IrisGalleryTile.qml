pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// One widget in the gallery: the widget itself, in its own shape, standing on nothing. One that is drawn straight on the
// desktop takes a cut of the wallpaper behind it, so it reads here as it will there. Its name under it as a record's, and
// a second line where there is something to say; the key that puts it on or takes it off rides its corner under the hand. Pulled, it comes off the
// gallery (WidgetCarry): it stays alive and visible while it is carried.
MouseArea {
    id: root

    required property var modelData
    property string pictureUrl: ""
    property bool bare: false
    // Its ink is light, so what it stands on is dark.
    property bool pale: false
    property var live: null
    property bool on: false
    // The one Enter takes from the search field.
    property bool marked: false
    // Away from its aisle it says which one it is of.
    property bool spoken: false
    property Item carrier: null
    property Item ghostLayer: null
    signal taken(bool byKeys)
    signal putBack()

    readonly property string key: root.modelData.key
    readonly property Item picture: frame
    readonly property bool pictured: root.pictureUrl.length > 0 && shot.painted
    readonly property bool lifted: root.carrier?.tile === root
    readonly property real d: IrisStyle.density
    readonly property real stage: Math.round(root.height - root.caption - 8 * root.d)
    readonly property real caption: Math.round(38 * root.d)
    readonly property string note: root.on ? Translation.tr("On the desktop") : root.spoken ? root.modelData.categoryName ?? "" : ""
    readonly property bool hot: (root.containsMouse || root.activeFocus || root.marked) && !root.lifted

    hoverEnabled: true
    activeFocusOnTab: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: root.lifted ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    preventStealing: root.lifted
    Accessible.role: Accessible.Button
    Accessible.name: root.on ? Translation.tr("%1, on the desktop").arg(root.modelData.name) : Translation.tr("Add %1").arg(root.modelData.name)
    Accessible.onPressAction: root.taken(true)
    Keys.onReturnPressed: root.taken(true)
    Keys.onSpacePressed: root.taken(true)
    Keys.onDeletePressed: root.putBack()

    property point pressAt: Qt.point(0, 0)
    property bool pulled: false
    onPressed: mouse => { root.pressAt = Qt.point(mouse.x, mouse.y); root.pulled = false }
    onPositionChanged: mouse => {
        if (!(mouse.buttons & Qt.LeftButton)) return
        const at = root.mapToItem(root.ghostLayer, mouse.x, mouse.y)
        if (!root.pulled && root.carrier && Math.hypot(mouse.x - root.pressAt.x, mouse.y - root.pressAt.y) > 8 * root.d) {
            root.pulled = true
            root.carrier.lift(root, at)
        }
        if (root.lifted) root.carrier.carry(at)
    }
    onReleased: if (root.lifted) root.carrier.drop()
    onCanceled: if (root.lifted) root.carrier.drop()
    onClicked: mouse => {
        if (root.pulled) return
        if (mouse.button === Qt.RightButton) root.putBack()
        else root.taken(false)
    }

    readonly property real ratio: shot.implicitHeight > 0 ? shot.implicitWidth / shot.implicitHeight : 1
    readonly property real fitted: Math.min(root.stage * 2.4, root.stage * root.ratio)
    // As wide as the widget it shows, and never so narrow that its name is lost.
    width: Math.round(Math.max(frame.width, Math.min(words.implicitWidth, 150 * root.d), 96 * root.d))

    IrisBodyShadow {
        visible: root.pictured && !root.lifted
        anchors.fill: frame
        anchors.topMargin: Math.round((root.hot ? 10 : 5) * root.d)
        radius: IrisStyle.radiusTile
        blur: Math.round((root.hot ? 30 : 16) * root.d)
        spread: -Math.round(6 * root.d)
        color: ColorUtils.applyAlpha(IrisStyle.shadow, IrisStyle.shadow.a * (root.hot ? 1 : 0.6))
        Behavior on blur { NumberAnimation { duration: IrisStyle.duration(200); easing.type: IrisStyle.feedbackEasing } }
    }

    Item {
        id: frame
        width: root.pictured ? Math.round(root.fitted) : Math.round(root.stage)
        height: root.pictured ? Math.round(root.fitted / root.ratio) : width
        x: 0
        y: Math.round(root.stage - height - (root.hot && !root.pressed ? 3 * root.d : 0))
        opacity: root.lifted ? 0 : 1
        Behavior on y { NumberAnimation { duration: IrisStyle.duration(200); easing.type: IrisStyle.feedbackEasing } }

        Loader {
            anchors.fill: parent
            active: root.bare || !root.pictured
            sourceComponent: ClippingRectangle {
                radius: IrisStyle.radiusTile
                color: root.pictured ? IrisStyle.posterGround : IrisStyle.raised
                // A calm corner of the wallpaper near the size it has out there, not the whole of it in miniature.
                IrisImage {
                    width: Math.round(Math.max(parent.width, (root.Window.width || 0) * 0.6))
                    height: Math.round(Math.max(parent.height, (root.Window.height || 0) * 0.6))
                    x: -Math.round(Math.min(width - parent.width, width * 0.04))
                    y: -Math.round(Math.min(height - parent.height, height * 0.08))
                    source: Wallpapers.stillUrlFor(String(Wallpapers.effectiveWallpaperPath || ""))
                    decodeWidth: 480 // iris-literal: one decode of the wallpaper for every tile
                    decodeHeight: 0
                    visible: root.pictured
                }
                // Settled against the widget's own ink, so its words lead whatever that corner holds.
                Rectangle {
                    anchors.fill: parent
                    visible: root.pictured
                    color: root.pale !== IrisStyle.light ? IrisStyle.pageGround : root.pale ? IrisStyle.posterGround : IrisStyle.onMedia
                    opacity: 0.56
                }
                // A widget with nothing to show yet: its glyph, small, on a plate of the same standing as the others.
                IrisLight {
                    anchors.centerIn: parent
                    width: Math.round(parent.width * 0.52)
                    height: width
                    visible: !root.pictured
                    glyph: root.modelData.glyph || "widgets"
                    responsive: false
                    centre: Qt.point(0.5, 0.5)
                    reach: 0.8
                    awake: root.hot || root.on
                }
            }
        }
        IrisImage {
            id: shot
            anchors.fill: parent
            decodeWidth: Math.round(root.stage * 2.4)
            decodeHeight: Math.round(root.stage * 2.4)
            source: root.pictureUrl
            fillMode: Image.PreserveAspectFit
            visible: root.pictured
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -Math.round(4 * root.d)
            visible: root.activeFocus || root.marked
            radius: IrisStyle.radiusTile + Math.round(4 * root.d)
            color: "transparent"
            border.width: 2
            border.color: IrisStyle.accent
        }
    }

    // On: the plus is the whole tile's click, drawn where the hand looks for it. Off: a key of its own.
    Rectangle {
        id: badge
        readonly property bool shown: root.hot
        x: Math.round(frame.x + frame.width - width * 0.72)
        y: Math.round(frame.y - height * 0.28)
        width: Math.round(28 * root.d)
        height: width
        radius: width / 2
        color: root.on ? (badgeArea.containsMouse ? IrisStyle.danger : IrisStyle.pageGlass) : IrisStyle.text
        opacity: badge.shown ? 1 : 0
        visible: opacity > 0.01
        scale: badge.shown ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(120); easing.type: IrisStyle.feedbackEasing } }
        Behavior on scale { NumberAnimation { duration: IrisStyle.duration(200); easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(110); easing.type: IrisStyle.feedbackEasing } }
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.on ? "remove" : "add"
            iconSize: Math.round(19 * root.d)
            font.weight: Font.DemiBold
            color: root.on ? (badgeArea.containsMouse ? IrisStyle.inkOnDanger : IrisStyle.text) : IrisStyle.pageGround
        }
        MouseArea {
            id: badgeArea
            anchors.fill: parent
            anchors.margins: -Math.round(4 * root.d)
            enabled: badge.shown && root.on
            hoverEnabled: enabled
            cursorShape: Qt.PointingHandCursor
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Remove %1").arg(root.modelData.name)
            onClicked: root.putBack()
        }
    }

    Column {
        id: words
        y: root.height - root.caption
        width: root.width
        IrisText {
            width: parent.width
            text: root.modelData.name
            elide: Text.ElideRight
            font.pixelSize: IrisStyle.typeMeta + 1
            font.weight: IrisStyle.weight(Font.DemiBold)
        }
        Row {
            visible: root.note.length > 0
            spacing: Math.round(4 * root.d)
            MaterialSymbol {
                visible: root.on
                anchors.verticalCenter: parent.verticalCenter
                text: "check_circle"
                fill: 1
                iconSize: Math.round(13 * root.d)
                color: IrisStyle.accent
            }
            IrisText {
                width: Math.min(implicitWidth, root.width - (root.on ? Math.round(18 * root.d) : 0))
                text: root.note
                elide: Text.ElideRight
                color: IrisStyle.textSecondary
                font.pixelSize: IrisStyle.typeFootnote
            }
        }
    }
}
