pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "../state"

// Selectable wired projection mode tile with keyboard shortcut badge and live state caption.
Rectangle {
    id: tile

    required property string mode
    property int tileIndex: 0
    property bool current: false
    property bool highlighted: false
    property bool applying: false
    property bool completed: false

    signal activated()
    signal hovered()

    readonly property real d: CastStyle.density
    readonly property bool selectable: CastState.canSelectWiredMode(tile.mode)
    readonly property real vPad: Math.round(12 * tile.d)
    readonly property real hPad: Math.round(10 * tile.d)

    implicitWidth: Math.round(142 * tile.d)
    implicitHeight: mainCol.implicitHeight + stateLabel.implicitHeight + tile.vPad * 2 + Math.round(8 * tile.d)
    radius: CastStyle.radiusTile
    color: !tile.selectable ? CastStyle.fillQuiet
        : hitArea.pressed ? CastStyle.fillActive
        : tile.current ? (hitArea.containsMouse ? CastStyle.tintFillHover(CastStyle.accent) : CastStyle.tintFill(CastStyle.accent))
        : hitArea.containsMouse ? CastStyle.fillHover
        : CastStyle.surface
    border.width: CastStyle.tileBorderWidth
    border.color: tile.current ? CastStyle.accent
        : tile.highlighted ? CastStyle.hairlineStrong
        : CastStyle.border
    scale: hitArea.pressed ? CastStyle.pressScale(0.97) : 1.0

    Behavior on color { ColorAnimation { duration: CastStyle.feedbackDuration } }
    Behavior on border.color { ColorAnimation { duration: CastStyle.duration(200) } }
    Behavior on scale {
        NumberAnimation {
            duration: CastStyle.feedbackDuration
            easing.type: CastStyle.feedbackEasing
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: CastState.modeLabel(tile.mode)
    Accessible.description: tile.current ? Translation.tr("Active") : ""

    // Numeric key shortcut badge (1-4)
    Rectangle {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Math.round(7 * tile.d)
        width: Math.round(18 * tile.d)
        height: width
        radius: CastStyle.radiusChip
        color: tile.current ? CastStyle.tintFill(CastStyle.accent) : CastStyle.fillQuiet
        border.width: CastStyle.isAnsi ? 1 : 0
        border.color: tile.current ? CastStyle.accent : CastStyle.border

        StyledText {
            anchors.centerIn: parent
            text: String(tile.tileIndex + 1)
            color: tile.current ? CastStyle.accent : CastStyle.muted
            font.family: CastStyle.fontNumbers
            font.pixelSize: CastStyle.typeFootnote
            font.weight: CastStyle.weight(Font.Medium)
        }
    }

    Column {
        id: mainCol
        anchors.top: parent.top
        anchors.topMargin: tile.vPad + Math.round(4 * tile.d)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - tile.hPad * 2
        spacing: Math.round(10 * tile.d)

        ModePicture {
            anchors.horizontalCenter: parent.horizontalCenter
            mode: tile.mode
            enabledState: tile.selectable
            highlighted: tile.current || tile.highlighted
            opacity: tile.selectable ? 1.0 : 0.55
        }

        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: CastState.modeLabel(tile.mode)
            color: !tile.selectable ? CastStyle.muted
                : tile.current ? CastStyle.textStrong
                : CastStyle.text
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeLabel
            font.weight: CastStyle.weight(tile.current ? Font.DemiBold : Font.Medium)
        }
    }

    StyledText {
        id: stateLabel
        anchors.bottom: parent.bottom
        anchors.bottomMargin: tile.vPad
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - tile.hPad * 2
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: tile.completed ? Translation.tr("Done")
            : tile.applying ? Translation.tr("Applying…")
            : tile.current ? Translation.tr("Active")
            : " "
        color: tile.completed ? CastStyle.success : CastStyle.accent
        font.family: CastStyle.fontMain
        font.pixelSize: CastStyle.typeFootnote
        font.weight: CastStyle.weight(Font.Medium)
    }

    MouseArea {
        id: hitArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: tile.selectable
        cursorShape: Qt.PointingHandCursor
        onEntered: tile.hovered()
        onClicked: tile.activated()
    }
}
