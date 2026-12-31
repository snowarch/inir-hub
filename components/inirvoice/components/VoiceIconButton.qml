pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

// Quiet icon button matching PrintIconButton / CalIconButton / ConnectIconButton across all 5 families.
MouseArea {
    id: root

    property string materialIcon: "mic"
    property int iconSize: Math.round(16 * VoiceStyle.density)
    property bool selected: false

    readonly property var ansiGlyphMap: ({
        refresh: "r",
        dock_to_bottom: "bar",
        open_in_new: "win",
        close_fullscreen: "ovl",
        keep: "pin",
        close: "x",
        mic: "rec",
        stop: "[]"
    })
    readonly property string ansiTag: root.ansiGlyphMap[root.materialIcon] ?? "*"
    readonly property color fg: root.selected ? VoiceStyle.accent : (root.containsMouse ? VoiceStyle.text : VoiceStyle.subtext)

    implicitWidth: VoiceStyle.isAnsi
        ? Math.max(Math.round(30 * VoiceStyle.density), ansiFace.implicitWidth + 10)
        : Math.round(30 * VoiceStyle.density)
    implicitHeight: Math.round((VoiceStyle.isAnsi ? 26 : 30) * VoiceStyle.density)
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: VoiceStyle.isAnsi ? 0 : (VoiceStyle.isNihil ? Math.round(height / 2) : VoiceStyle.radiusButton)
        color: root.selected ? VoiceStyle.tintFill(VoiceStyle.accent)
            : (root.containsMouse ? VoiceStyle.fillHover : "transparent")
        border.width: VoiceStyle.isAnsi && (root.selected || root.containsMouse) ? 1 : 0
        border.color: root.selected ? VoiceStyle.accent : VoiceStyle.border
        Behavior on color { enabled: VoiceStyle.motionEnabled; ColorAnimation { duration: VoiceStyle.feedbackDuration } }
    }

    Text {
        id: ansiFace
        visible: VoiceStyle.isAnsi
        anchors.centerIn: parent
        text: `[${root.ansiTag}]`
        textFormat: Text.PlainText
        color: root.fg
        font.family: VoiceStyle.fontMono
        font.pixelSize: VoiceStyle.typeCaption
        font.weight: root.selected || root.containsMouse ? Font.Bold : Font.Normal
        renderType: Text.NativeRendering
    }

    MaterialSymbol {
        visible: !VoiceStyle.isAnsi
        anchors.centerIn: parent
        text: root.materialIcon
        iconSize: root.iconSize
        fill: root.selected ? 1 : 0
        animateFill: true
        font.weight: root.selected || root.containsMouse ? VoiceStyle.weight(Font.DemiBold) : VoiceStyle.weight(Font.Normal)
        color: root.fg
    }
}
