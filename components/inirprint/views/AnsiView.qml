pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import "../state"
import "../components"
import "../components/ansi"

// Faithful ANSi family host for iNiRPrint: broken-line AnsiPrintFrame, status-line insets,
// compositor blur, CRT scanlines, draw/fade reveal, and zero internal ANSi imports.
Item {
    id: host

    property bool windowed: false
    property bool open: false

    readonly property alias frame: panelFrame
    readonly property Region blurRegion: paneRegion
    readonly property bool blurActive: !host.windowed
        && host.shown
        && FamilyStyle.glassy
        && Boolean(Config.options?.ansi?.look?.blur ?? true)
        && (host.openingMode === "draw" || host.presence > 0.6)

    readonly property real d: PrinterStyle.density
    readonly property string placement: String(PrinterState.panelPosition || "auto")
    readonly property real viewW: host.width > 0 ? host.width : (host.QsWindow.window?.screen?.width ?? 1920)
    readonly property real viewH: host.height > 0 ? host.height : (host.QsWindow.window?.screen?.height ?? 1080)
    readonly property var safeBox: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(host.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })

    readonly property string openingMode: {
        if (!PrinterStyle.motionEnabled) return "none"
        const raw = String(Config.options?.ansi?.look?.opening ?? "draw")
        return raw === "none" || raw === "fade" ? raw : "draw"
    }
    readonly property bool showHints: !host.windowed && Boolean(Config.options?.ansi?.board?.hints ?? true)
    readonly property real veilStrength: Math.max(0, Math.min(0.6, Number(Config.options?.ansi?.board?.veil ?? 0.3)))
    readonly property real scanStrength: Appearance.effectsEnabled
        ? Math.max(0, Math.min(1, Number(Config.options?.ansi?.look?.scanlines ?? 0)))
        : 0

    readonly property real edgeGap: Math.round(12 * host.d)
    readonly property real padL: (host.safeBox?.left ?? 0) > 0 ? host.safeBox.left + host.edgeGap : host.edgeGap
    readonly property real padR: (host.safeBox?.right ?? 0) > 0 ? host.safeBox.right + host.edgeGap : host.edgeGap
    readonly property real padT: (host.safeBox?.top ?? 0) > 0 ? host.safeBox.top + host.edgeGap : host.edgeGap
    readonly property real padB: (host.safeBox?.bottom ?? 0) > 0 ? host.safeBox.bottom + host.edgeGap : host.edgeGap
    readonly property real freeW: Math.max(0, host.viewW - host.padL - host.padR)
    readonly property real freeH: Math.max(0, host.viewH - host.padT - host.padB)

    implicitWidth: PrinterState.panelTargetWidth
    implicitHeight: Math.round(dashboard.naturalHeight + outerFrame.topInset + outerFrame.bottomInset)

    property real presence: host.windowed ? (host.open ? 1.0 : 0.0) : 0.0
    readonly property bool shown: host.open || host.presence > 0.005

    function syncMotion(): void {
        enterAnim.stop()
        exitAnim.stop()
        const target = host.open ? 1.0 : 0.0
        if (host.windowed || host.openingMode === "none") {
            host.presence = target
            return
        }
        const anim = host.open ? enterAnim : exitAnim
        anim.from = host.presence
        anim.start()
    }

    Component.onCompleted: host.syncMotion()
    onOpenChanged: host.syncMotion()
    onWindowedChanged: host.syncMotion()

    NumberAnimation {
        id: enterAnim
        target: host
        property: "presence"
        to: 1.0
        duration: Math.max(1, FamilyStyle.emergeDuration)
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: exitAnim
        target: host
        property: "presence"
        to: 0.0
        duration: Math.max(1, FamilyStyle.recedeDuration)
        easing.type: Easing.InCubic
    }

    Shortcut {
        sequence: "Escape"
        enabled: host.open
        onActivated: PrinterState.open = false
    }

    Shortcut {
        sequence: "Ctrl+R"
        enabled: host.open
        onActivated: PrinterState.refresh()
    }

    Shortcut {
        sequence: "Ctrl+W"
        enabled: host.open
        onActivated: PrinterState.windowed = !PrinterState.windowed
    }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: host.windowed || PrinterState.pinned ? 0 : host.presence * host.veilStrength
        visible: opacity > 0.002
    }

    MouseArea {
        anchors.fill: parent
        enabled: host.open && !host.windowed && !PrinterState.pinned
        onClicked: PrinterState.open = false
    }

    Region {
        id: paneRegion
        item: revealClip
    }

    Item {
        id: panelFrame

        readonly property real progress: host.windowed ? (host.open ? 1.0 : 0.0) : host.presence
        readonly property real targetH: dashboard.naturalHeight + outerFrame.topInset + outerFrame.bottomInset

        width: host.windowed ? host.viewW : Math.round(Math.min(host.freeW, PrinterState.panelTargetWidth))
        height: host.windowed ? host.viewH : Math.round(Math.min(host.freeH, panelFrame.targetH))

        readonly property real centeredX: Math.round(host.padL + (host.freeW - width) / 2)
        readonly property real centeredY: Math.round(host.padT + (host.freeH - height) / 2)

        x: {
            if (host.windowed) return 0
            if (host.placement === "left") return Math.round(host.padL)
            if (host.placement === "right") return Math.round(host.viewW - host.padR - width)
            return panelFrame.centeredX
        }
        y: {
            if (host.windowed) return 0
            if (host.placement === "top") return Math.round(host.padT)
            if (host.placement === "bottom") return Math.round(host.viewH - host.padB - height)
            return panelFrame.centeredY
        }

        visible: host.windowed ? host.open : host.shown

        Behavior on x {
            enabled: !host.windowed && host.presence > 0.98 && PrinterStyle.motionEnabled
            NumberAnimation { duration: FamilyStyle.moveDuration; easing.type: Easing.OutCubic }
        }
        Behavior on y {
            enabled: !host.windowed && host.presence > 0.98 && PrinterStyle.motionEnabled
            NumberAnimation { duration: FamilyStyle.moveDuration; easing.type: Easing.OutCubic }
        }

        readonly property bool draws: !host.windowed && host.openingMode === "draw" && host.presence < 0.999

        Item {
            id: revealClip
            width: panelFrame.width
            height: panelFrame.draws
                ? Math.max(Math.round(6 * host.d), Math.round(panelFrame.height * host.presence))
                : panelFrame.height
            clip: panelFrame.draws
            opacity: host.windowed ? 1.0 : (host.openingMode === "fade" ? host.presence : 1.0)

            AnsiPrintFrame {
                id: outerFrame
                width: panelFrame.width
                height: panelFrame.height
                ground: true
                focused: true
                groundColor: host.windowed ? PrinterStyle.bodySurface : PrinterStyle.surface
                title: "iNiRPrint"
                status: {
                    if (!PrinterState.health?.cupsRunning) return PrinterStyle.say(Translation.tr("CUPS offline"))
                    if (PrinterState.activeJobCount > 0) return PrinterStyle.say(Translation.tr("Printing (%1)").arg(PrinterState.activeJobCount))
                    const p = PrinterState.selectedPrinter
                    if (!p) return PrinterStyle.say(Translation.tr("CUPS online"))
                    const label = String(p.info || p.name)
                    const st = p.connected === false
                        ? Translation.tr("Disconnected")
                        : (p.state === "stopped" ? Translation.tr("Paused") : Translation.tr("Ready"))
                    return `${label} · ${PrinterStyle.say(st)}`
                }
                footer: host.showHints
                    ? `esc ${Translation.tr("Close")}  alt+1..6 ${Translation.tr("Printers")}  ^r ${Translation.tr("Refresh")}  ^w ${Translation.tr("Open in window")}`
                    : ""
                padX: 12
                padY: 6

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                PrintBody {
                    id: dashboard
                    open: host.open
                    anchors.fill: parent
                }
            }

            // Optional CRT scanlines matching ansi.look.scanlines
            Canvas {
                anchors.fill: parent
                visible: host.scanStrength > 0.02
                opacity: host.scanStrength * 0.22
                onWidthChanged: if (visible) requestPaint()
                onHeightChanged: if (visible) requestPaint()
                onVisibleChanged: if (visible) requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.fillStyle = String(FamilyStyle.scrim)
                    for (let y = 0; y < height; y += 3) {
                        ctx.fillRect(0, y, width, 1)
                    }
                }
            }
        }

        // Terminal draw-pen accent line during draw-reveal transition
        Rectangle {
            visible: panelFrame.draws && host.presence > 0.01
            x: 4
            y: Math.max(0, revealClip.height - 2)
            width: Math.max(0, panelFrame.width - 8)
            height: 2
            color: PrinterStyle.accent
        }
    }
}
