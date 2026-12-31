pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import "../state"
import "../components"

// Dedicated ANSi TUI viewport for iNiRVoice: sharp 1px terminal box, vertical draw reveal,
// subtle scanline overlay, and keyboard-first shortcuts.
Item {
    id: root

    property bool windowed: false
    property bool open: false

    readonly property alias frame: shellBox
    readonly property Region blurRegion: clipAreaRegion
    readonly property bool blurActive: !root.windowed && root.visibleNow && FamilyStyle.glassy && Boolean(Config.options?.ansi?.look?.blur ?? true)

    readonly property var screenInsets: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real gap: Math.round(12 * VoiceStyle.density)
    readonly property real areaW: Math.max(360, (root.width > 0 ? root.width : 1920) - (screenInsets.left + screenInsets.right + gap * 2))
    readonly property real areaH: Math.max(320, (root.height > 0 ? root.height : 1080) - (screenInsets.top + screenInsets.bottom + gap * 2))
    readonly property real scanOpacity: Appearance.effectsEnabled ? Math.max(0, Math.min(1, Number(Config.options?.ansi?.look?.scanlines ?? 0))) * 0.2 : 0

    property real reveal: root.windowed ? (root.open ? 1.0 : 0.0) : 0.0
    readonly property bool visibleNow: root.open || root.reveal > 0.005

    implicitWidth: VoiceState.panelTargetWidth
    implicitHeight: Math.round(voiceContent.naturalHeight + ansiBox.topInset + ansiBox.bottomInset)

    function animateReveal(): void {
        showAnim.stop()
        hideAnim.stop()
        if (root.windowed || !VoiceStyle.motionEnabled) {
            root.reveal = root.open ? 1.0 : 0.0
            return
        }
        (root.open ? showAnim : hideAnim).restart()
    }

    Component.onCompleted: root.animateReveal()
    onOpenChanged: root.animateReveal()
    onWindowedChanged: root.animateReveal()

    NumberAnimation { id: showAnim; target: root; property: "reveal"; to: 1.0; duration: Math.max(1, FamilyStyle.emergeDuration); easing.type: Easing.OutCubic }
    NumberAnimation { id: hideAnim; target: root; property: "reveal"; to: 0.0; duration: Math.max(1, FamilyStyle.recedeDuration); easing.type: Easing.InCubic }

    Shortcut { sequence: "Escape"; enabled: root.open; onActivated: VoiceState.open = false }
    Shortcut { sequence: "Ctrl+R"; enabled: root.open; onActivated: VoiceState.refreshAll() }
    Shortcut { sequence: "Ctrl+W"; enabled: root.open; onActivated: VoiceState.windowed = !VoiceState.windowed }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: root.windowed || VoiceState.pinned ? 0 : root.reveal * 0.26
        visible: opacity > 0.003
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !VoiceState.pinned
        onClicked: VoiceState.open = false
    }

    Region { id: clipAreaRegion; item: drawMask }

    Item {
        id: shellBox
        readonly property real progress: root.windowed ? (root.open ? 1.0 : 0.0) : root.reveal
        readonly property string pos: String(VoiceState.panelPosition || "auto")

        width: root.windowed ? root.width : Math.round(Math.min(root.areaW, VoiceState.panelTargetWidth))
        height: root.windowed ? root.height : Math.round(Math.min(root.areaH, voiceContent.naturalHeight + ansiBox.topInset + ansiBox.bottomInset))

        x: root.windowed ? 0
            : (pos.indexOf("left") >= 0 ? Math.round(root.screenInsets.left + root.gap)
            : (pos.indexOf("right") >= 0 ? Math.round(root.width - root.screenInsets.right - root.gap - width)
            : Math.round(root.screenInsets.left + root.gap + (root.areaW - width) / 2)))

        y: root.windowed ? 0
            : (pos.indexOf("top") >= 0 ? Math.round(root.screenInsets.top + root.gap)
            : (pos.indexOf("bottom") >= 0 ? Math.round(root.height - root.screenInsets.bottom - root.gap - height)
            : Math.round(root.screenInsets.top + root.gap + (root.areaH - height) / 2)))

        visible: root.windowed ? root.open : root.visibleNow

        Item {
            id: drawMask
            width: shellBox.width
            height: root.windowed ? shellBox.height : Math.max(6, Math.round(shellBox.height * root.reveal))
            clip: !root.windowed && root.reveal < 0.999

            AnsiVoiceFrame {
                id: ansiBox
                width: shellBox.width
                height: shellBox.height
                ground: true
                focused: true
                groundColor: root.windowed ? VoiceStyle.bodySurface : VoiceStyle.surface
                title: "iNiRVoice"
                status: VoiceState.recording ? `REC ${VoiceState.fmtDuration(VoiceState.recordSec)}` : VoiceState.resolvedSttLabel
                footer: root.windowed ? "" : "esc close · alt+1..5 tabs · ^r refresh · ^w window"

                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

                VoiceBody {
                    id: voiceContent
                    open: root.open
                    anchors.fill: parent
                }
            }

            Rectangle {
                visible: root.scanOpacity > 0.01
                anchors.fill: parent
                color: "transparent"
                opacity: root.scanOpacity
                Repeater {
                    model: root.scanOpacity > 0.01 ? Math.floor(shellBox.height / 4) : 0
                    delegate: Rectangle {
                        required property int index
                        y: index * 4
                        width: shellBox.width
                        height: 1
                        color: FamilyStyle.scrim
                    }
                }
            }
        }
    }
}
