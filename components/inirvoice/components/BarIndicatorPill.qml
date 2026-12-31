pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common.widgets
import "../state"

// Optional compact bar status pill (left-click toggles studio, right-click toggles global dictation!).
PanelWindow {
    id: pillWin

    readonly property real d: VoiceStyle.density
    readonly property bool isRec: VoiceState.recording
    readonly property bool isActive: VoiceState.busy || VoiceState.playingMemoId.length > 0
    readonly property color dotColor: pillWin.isRec ? VoiceStyle.danger
        : (VoiceState.statusIsError ? VoiceStyle.danger : (pillWin.isActive ? VoiceStyle.accent : VoiceStyle.success))

    screen: GlobalStates.focusedScreen
    visible: VoiceState.barIndicatorEnabled
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:inirvoice-indicator"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string pos: String(VoiceState.barIndicatorPosition || "top-right")
    readonly property bool isBottom: pos.indexOf("bottom") === 0
    readonly property bool isLeft: pos.indexOf("-left") >= 0
    readonly property bool isCenter: pos.indexOf("-center") >= 0
    readonly property bool isRight: !isLeft && !isCenter

    anchors {
        top: !pillWin.isBottom
        bottom: pillWin.isBottom
        left: pillWin.isLeft || pillWin.isCenter
        right: pillWin.isRight || pillWin.isCenter
    }

    implicitWidth: pillHost.implicitWidth + Math.round(28 * pillWin.d)
    implicitHeight: pillHost.implicitHeight + Math.round(20 * pillWin.d)

    margins {
        top: !pillWin.isBottom ? Math.round(46 * pillWin.d) : 0
        bottom: pillWin.isBottom ? Math.round(14 * pillWin.d) : 0
        left: pillWin.isLeft ? Math.round(16 * pillWin.d) : 0
        right: pillWin.isRight ? Math.round(16 * pillWin.d) : 0
    }

    mask: Region { item: pillHost }

    Rectangle {
        id: pillHost
        anchors.verticalCenter: parent.verticalCenter
        anchors.horizontalCenter: pillWin.isCenter ? parent.horizontalCenter : undefined
        anchors.left: pillWin.isLeft ? parent.left : undefined
        anchors.leftMargin: pillWin.isLeft ? Math.round(4 * pillWin.d) : 0
        anchors.right: pillWin.isRight ? parent.right : undefined
        anchors.rightMargin: pillWin.isRight ? Math.round(4 * pillWin.d) : 0

        implicitWidth: Math.min(Math.round(210 * pillWin.d), pillRow.implicitWidth + Math.round(20 * pillWin.d))
        implicitHeight: Math.round((VoiceStyle.isAnsi ? 26 : 32) * pillWin.d)
        radius: VoiceStyle.pillRadius(height)
        color: pillMouse.containsMouse ? VoiceStyle.fillHover : Qt.alpha(VoiceStyle.surface, 0.94)
        border.width: VoiceStyle.isAnsi ? 1.5 : 1
        border.color: (pillWin.isActive || pillMouse.containsMouse) ? pillWin.dotColor : VoiceStyle.border

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: Math.round(6 * pillWin.d)

            Rectangle {
                width: Math.round(7 * pillWin.d)
                height: width
                radius: VoiceStyle.pillRadius(width)
                color: pillWin.dotColor
                opacity: pillWin.isRec ? (0.45 + 0.55 * Math.max(0.2, VoiceState.liveRms)) : 1.0
            }

            MaterialSymbol {
                visible: !VoiceStyle.isAnsi
                text: pillWin.isRec ? "graphic_eq" : (VoiceState.phase === "speaking" ? "volume_up" : "mic")
                iconSize: Math.round(15 * pillWin.d)
                color: pillWin.isActive ? pillWin.dotColor : VoiceStyle.text
            }

            Text {
                text: {
                    if (pillWin.isRec) return VoiceStyle.say(`REC ${VoiceState.fmtDuration(VoiceState.recordSec)}`)
                    if (VoiceState.phase === "transcribing") return VoiceStyle.say("STT...")
                    if (VoiceState.phase === "speaking") return VoiceStyle.say("TTS")
                    return VoiceStyle.isAnsi ? VoiceStyle.say("[voice]") : "iNiRVoice"
                }
                textFormat: Text.PlainText
                color: VoiceStyle.text
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: VoiceStyle.typeCaption
                font.weight: Font.DemiBold
                renderType: Text.NativeRendering
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) VoiceState.startCapture("dictate", !VoiceState.open)
                else VoiceState.open = !VoiceState.open
            }
        }
    }
}
