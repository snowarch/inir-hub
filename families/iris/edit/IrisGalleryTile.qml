import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// One widget in the gallery, as a record in a row of them: what it shows, alone and in the page's ink, on a plate every
// tile shares, and its name under it. The hand on it lifts the plate a step and brings the key that puts it on or takes it
// off; one that is out has a mark beside its name. Pulled, it comes off the gallery (WidgetCarry): it stays alive and
// visible while it is carried.
MouseArea {
    id: root

    required property var modelData
    property string pictureUrl: ""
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
    // Read by the carrier (WidgetCarry), which carries the picture as it is.
    readonly property bool posed: true
    readonly property var live: null
    readonly property bool pictured: root.pictureUrl.length > 0 && shot.painted
    readonly property bool lifted: root.carrier?.tile === root
    readonly property real d: IrisStyle.density
    readonly property real caption: Math.round((root.spoken ? 40 : 26) * root.d)
    readonly property real stage: root.height - root.caption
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

    // Three widths of plate, so the row keeps a beat whatever shape a widget has.
    readonly property real ratio: shot.implicitHeight > 0 ? shot.implicitWidth / shot.implicitHeight : 1
    width: Math.round(root.stage * (!root.pictured || root.ratio < 1.35 ? 1 : root.ratio < 2.4 ? 1.75 : 2.2))

    Rectangle {
        id: frame
        width: root.width
        height: root.stage
        radius: IrisStyle.radiusTile
        color: root.hot ? IrisTone.key : IrisTone.card
        opacity: root.lifted ? 0.4 : 1
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }

        IrisImage {
            id: shot
            anchors.fill: parent
            anchors.margins: Math.round(4 * root.d)
            decodeWidth: Math.round(root.stage * 2)
            decodeHeight: Math.round(root.stage * 2)
            source: root.pictureUrl
            fillMode: Image.PreserveAspectFit
            visible: root.pictured
        }
        // A widget with nothing to show yet: its glyph in the page's ink.
        MaterialSymbol {
            anchors.centerIn: parent
            visible: !root.pictured
            text: root.modelData.glyph || "widgets"
            iconSize: Math.round(root.stage * 0.32)
            color: IrisTone.ink3
        }
        Rectangle {
            anchors.fill: parent
            visible: root.activeFocus || root.marked
            radius: parent.radius
            color: "transparent"
            border.width: 2
            border.color: IrisTone.ink
        }
    }

    // Under the hand: on, or off. It rides the corner, clear of what the widget says there.
    Rectangle {
        id: badge
        readonly property bool shown: root.hot
        x: Math.round(frame.width - width * 0.72)
        y: -Math.round(height * 0.28)
        width: Math.round(28 * root.d)
        height: width
        radius: width / 2
        color: badgeArea.containsMouse ? IrisStyle.danger : IrisTone.solid
        opacity: badge.shown && !root.lifted ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(120); easing.type: IrisStyle.feedbackEasing } }
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(110); easing.type: IrisStyle.feedbackEasing } }
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.on ? "remove" : "add"
            iconSize: Math.round(19 * root.d)
            font.weight: Font.Bold
            color: badgeArea.containsMouse ? IrisStyle.inkOnDanger : IrisTone.solidInk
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

    Item {
        y: root.stage + Math.round(7 * root.d)
        width: root.width
        MaterialSymbol {
            id: outMark
            visible: root.on
            anchors.right: parent.right
            anchors.verticalCenter: name.verticalCenter
            text: "check_circle"
            fill: 1
            iconSize: Math.round(17 * root.d)
            color: IrisTone.solid
        }
        IrisText {
            id: name
            width: parent.width - (root.on ? outMark.width + Math.round(6 * root.d) : 0)
            text: root.modelData.name
            elide: Text.ElideRight
            color: IrisTone.ink
            font.pixelSize: IrisStyle.typeMeta + 1
            font.weight: IrisStyle.weight(Font.DemiBold)
        }
        IrisText {
            width: parent.width
            anchors.top: name.bottom
            visible: root.spoken
            text: root.modelData.categoryName ?? ""
            elide: Text.ElideRight
            color: IrisTone.ink2
            font.pixelSize: IrisStyle.typeFootnote
        }
    }
}
