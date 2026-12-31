pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import "../state"
import "../components"

// Faithful NiHiL glass surface host for iNiRVoice (NGlass + NFold + barEdge auto-placement).
Item {
    id: host

    property bool windowed: false
    property bool open: false

    readonly property alias frame: panelFrame
    readonly property Region blurRegion: pane.region
    readonly property bool blurActive: (NihilStyle.nativeBlurAvailable ?? false) && (host.windowed ? host.open : foldAnim.blurs)
    readonly property real pad: Math.round(16 * VoiceStyle.density)
    readonly property string placement: String(VoiceState.panelPosition || "auto")

    readonly property real viewW: host.width > 0 ? host.width : (host.QsWindow.window?.screen?.width ?? 1920)
    readonly property real viewH: host.height > 0 ? host.height : (host.QsWindow.window?.screen?.height ?? 1080)
    readonly property var safeBox: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(host.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })
    readonly property real edgeGap: typeof NihilStyle.s === "function" ? NihilStyle.s(10) : Math.round(10 * VoiceStyle.density)
    readonly property real outerMargin: NihilStyle.screenMargin ?? Math.round(14 * VoiceStyle.density)
    readonly property real padL: (host.safeBox?.left ?? 0) > 0 ? host.safeBox.left + host.edgeGap : host.outerMargin
    readonly property real padR: (host.safeBox?.right ?? 0) > 0 ? host.safeBox.right + host.edgeGap : host.outerMargin
    readonly property real padT: (host.safeBox?.top ?? 0) > 0 ? host.safeBox.top + host.edgeGap : host.outerMargin
    readonly property real padB: (host.safeBox?.bottom ?? 0) > 0 ? host.safeBox.bottom + host.edgeGap : host.outerMargin
    readonly property real freeW: Math.max(0, host.viewW - host.padL - host.padR)
    readonly property real freeH: Math.max(0, host.viewH - host.padT - host.padB)

    implicitWidth: VoiceState.panelTargetWidth
    implicitHeight: Math.round(dashboard.naturalHeight + 2 * host.pad)

    NFold {
        id: foldAnim
        open: host.open && !host.windowed
        rolls: true
    }

    Shortcut {
        sequence: "Escape"
        enabled: host.open
        onActivated: VoiceState.open = false
    }
    Shortcut {
        sequence: "Ctrl+W"
        enabled: host.open
        onActivated: VoiceState.windowed = !VoiceState.windowed
    }

    Rectangle {
        anchors.fill: parent
        color: NihilStyle.scrim
        opacity: host.windowed || VoiceState.pinned ? 0 : foldAnim.value * 0.22
        visible: opacity > 0.002
    }

    MouseArea {
        anchors.fill: parent
        enabled: host.open && !host.windowed && !VoiceState.pinned
        onClicked: VoiceState.open = false
    }

    Item {
        id: panelFrame

        readonly property real progress: host.windowed ? (host.open ? 1.0 : 0.0) : foldAnim.value
        readonly property real targetH: dashboard.naturalHeight + 2 * host.pad

        width: host.windowed ? host.viewW : Math.round(Math.min(host.freeW, VoiceState.panelTargetWidth))
        height: host.windowed ? host.viewH : Math.round(Math.min(host.freeH, panelFrame.targetH))

        readonly property real centeredX: Math.round(host.padL + (host.freeW - width) / 2)
        readonly property real centeredY: Math.round(host.padT + (host.freeH - height) / 2)

        x: {
            if (host.windowed) return 0
            if (host.placement === "left" || host.placement === "top-left" || host.placement === "bottom-left") return Math.round(host.padL)
            if (host.placement === "right" || host.placement === "top-right" || host.placement === "bottom-right") return Math.round(host.viewW - host.padR - width)
            if (host.placement === "center" || host.placement === "top" || host.placement === "bottom") return panelFrame.centeredX
            if (NihilStyle.barEdge === "left") return Math.round(host.padL)
            if (NihilStyle.barEdge === "right") return Math.round(host.viewW - host.padR - width)
            return panelFrame.centeredX
        }

        y: {
            if (host.windowed) return 0
            if (host.placement === "top" || host.placement === "top-left" || host.placement === "top-right") return Math.round(host.padT)
            if (host.placement === "bottom" || host.placement === "bottom-left" || host.placement === "bottom-right") return Math.round(host.viewH - host.padB - height)
            if (host.placement === "center" || host.placement === "left" || host.placement === "right") return panelFrame.centeredY
            if (NihilStyle.barEdge === "top") return Math.round(host.padT)
            if (NihilStyle.barEdge === "bottom") return Math.round(host.viewH - host.padB - height)
            return panelFrame.centeredY
        }

        visible: host.windowed ? host.open : foldAnim.shown
        opacity: host.windowed ? 1.0 : foldAnim.fade
        scale: host.windowed ? 1.0 : foldAnim.grow

        Behavior on x {
            enabled: !host.windowed && foldAnim.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? 220; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: !host.windowed && foldAnim.value > 0.98 && (NihilStyle.motion ?? 1) > 0
            NumberAnimation { duration: NihilStyle.durationMedium ?? 220; easing.type: Easing.OutCubic }
        }

        NGlass {
            id: pane
            anchors.fill: parent
            visible: host.windowed ? host.open : foldAnim.shown
            radius: host.windowed ? 0 : (NihilStyle.radiusPanel ?? VoiceStyle.radiusPanel)
            shadow: host.windowed ? 0 : 1
            followPointer: true
            blurArea: host.windowed ? "widgets" : "panels"
            blurred: host.windowed ? host.open : foldAnim.blurs
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        VoiceBody {
            id: dashboard
            open: host.open
            anchors.fill: parent
            anchors.margins: host.pad
            opacity: host.windowed ? 1.0 : foldAnim.content
        }
    }
}
