pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import "../state"
import "../components/ansi"

// Faithful ANSi family host for iNiRConnect: broken-line AnsiFrame, tiled TUI panes,
// status-line insets, compositor blur, scanlines, and draw/fade reveal — 100% public API.
Item {
    id: root

    property bool windowed: false
    property bool open: false
    readonly property alias frame: surfaceFrame
    readonly property Region blurRegion: paneRegion
    readonly property bool blurActive: !root.windowed
        && root.shown
        && FamilyStyle.glassy
        && Boolean(Config.options?.ansi?.look?.blur ?? true)
        && (root.openingMode === "draw" || root.presence > 0.6)

    readonly property real d: ConnectStyle.density
    readonly property real availW: root.width > 0 ? root.width : (root.QsWindow.window?.screen?.width ?? 1920)
    readonly property real availH: root.height > 0 ? root.height : (root.QsWindow.window?.screen?.height ?? 1080)
    readonly property var screenInsets: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(root.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })

    readonly property string openingMode: {
        if (!ConnectStyle.motionEnabled) return "none"
        const raw = String(Config.options?.ansi?.look?.opening ?? "draw")
        return raw === "none" || raw === "fade" ? raw : "draw"
    }
    readonly property bool showHints: !root.windowed && Boolean(Config.options?.ansi?.board?.hints ?? true)
    readonly property real veilStrength: Math.max(0, Math.min(0.6, Number(Config.options?.ansi?.board?.veil ?? 0.3)))
    readonly property real scanStrength: Appearance.effectsEnabled
        ? Math.max(0, Math.min(1, Number(Config.options?.ansi?.look?.scanlines ?? 0)))
        : 0

    readonly property real edgeGap: Math.round(12 * root.d)
    readonly property real leftInset: (root.screenInsets?.left ?? 0) > 0 ? root.screenInsets.left + root.edgeGap : root.edgeGap
    readonly property real rightInset: (root.screenInsets?.right ?? 0) > 0 ? root.screenInsets.right + root.edgeGap : root.edgeGap
    readonly property real topInset: (root.screenInsets?.top ?? 0) > 0 ? root.screenInsets.top + root.edgeGap : root.edgeGap
    readonly property real bottomInset: (root.screenInsets?.bottom ?? 0) > 0 ? root.screenInsets.bottom + root.edgeGap : root.edgeGap
    readonly property real roomW: Math.max(0, root.availW - root.leftInset - root.rightInset)
    readonly property real roomH: Math.max(0, root.availH - root.topInset - root.bottomInset)

    implicitWidth: Math.max(AndroidState.panelTargetWidth, Math.round(640 * root.d))
    implicitHeight: Math.round(body.naturalHeight + outerFrame.topInset + outerFrame.bottomInset)

    property real presence: root.windowed ? (root.open ? 1.0 : 0.0) : 0.0
    readonly property bool shown: root.open || root.presence > 0.005

    function syncMotion(): void {
        enterAnim.stop()
        exitAnim.stop()
        const target = root.open ? 1.0 : 0.0
        if (root.windowed || root.openingMode === "none") {
            root.presence = target
            return
        }
        const anim = root.open ? enterAnim : exitAnim
        anim.from = root.presence
        anim.start()
    }

    Component.onCompleted: root.syncMotion()
    onOpenChanged: root.syncMotion()
    onWindowedChanged: root.syncMotion()

    NumberAnimation {
        id: enterAnim
        target: root
        property: "presence"
        to: 1.0
        duration: Math.max(1, FamilyStyle.emergeDuration)
        easing.type: Easing.OutCubic
    }

    NumberAnimation {
        id: exitAnim
        target: root
        property: "presence"
        to: 0.0
        duration: Math.max(1, FamilyStyle.recedeDuration)
        easing.type: Easing.InCubic
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: AndroidState.open = false
    }

    Shortcut {
        sequence: "Ctrl+R"
        enabled: root.open
        onActivated: AndroidState.refresh()
    }

    Shortcut {
        sequence: "Ctrl+M"
        enabled: root.open
        onActivated: AndroidState.openScrcpyWindow()
    }

    Shortcut {
        sequence: "Ctrl+W"
        enabled: root.open
        onActivated: AndroidState.windowed = !AndroidState.windowed
    }

    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: root.windowed || AndroidState.pinned ? 0 : root.presence * root.veilStrength
        visible: opacity > 0.002
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !AndroidState.pinned
        onClicked: AndroidState.open = false
    }

    Region {
        id: paneRegion
        item: revealClip
    }

    Item {
        id: surfaceFrame

        readonly property real progress: root.windowed ? (root.open ? 1.0 : 0.0) : root.presence
        readonly property real targetW: Math.max(AndroidState.panelTargetWidth, Math.round(640 * root.d))
        readonly property real naturalH: body.naturalHeight + outerFrame.topInset + outerFrame.bottomInset
        readonly property real minTargetH: Math.round(180 * root.d)

        width: root.windowed ? root.availW : Math.round(Math.min(root.roomW, surfaceFrame.targetW))
        height: root.windowed ? root.availH : Math.round(Math.min(root.roomH, Math.max(surfaceFrame.minTargetH, surfaceFrame.naturalH)))
        x: root.windowed ? 0 : Math.round(root.leftInset + (root.roomW - width) / 2)
        y: root.windowed ? 0 : Math.round(root.topInset + (root.roomH - height) / 2)
        visible: root.windowed ? root.open : root.shown

        Behavior on width {
            enabled: !root.windowed && root.presence > 0.98 && ConnectStyle.motionEnabled
            NumberAnimation { duration: FamilyStyle.moveDuration; easing.type: Easing.OutCubic }
        }
        Behavior on height {
            enabled: !root.windowed && root.presence > 0.98 && ConnectStyle.motionEnabled
            NumberAnimation { duration: FamilyStyle.moveDuration; easing.type: Easing.OutCubic }
        }

        readonly property bool draws: !root.windowed && root.openingMode === "draw" && root.presence < 0.999

        Item {
            id: revealClip
            width: surfaceFrame.width
            height: surfaceFrame.draws
                ? Math.max(Math.round(6 * root.d), Math.round(surfaceFrame.height * root.presence))
                : surfaceFrame.height
            clip: surfaceFrame.draws
            opacity: root.windowed ? 1.0 : (root.openingMode === "fade" ? root.presence : 1.0)

            AnsiFrame {
                id: outerFrame
                width: surfaceFrame.width
                height: surfaceFrame.height
                ground: true
                focused: true
                groundColor: root.windowed ? ConnectStyle.bodySurface : ConnectStyle.surface
                title: Translation.tr("iNiRConnect")
                status: {
                    if (!AndroidState.connected) return ConnectStyle.say(Translation.tr("Offline"))
                    if (AndroidState.hasAdb && AndroidState.hasKde) return "adb+kde"
                    if (AndroidState.connectionType === "wireless") return "wireless"
                    return AndroidState.hasAdb ? "adb" : "kde"
                }
                footer: root.showHints
                    ? `esc ${Translation.tr("Close")}  ^r ${Translation.tr("Refresh")}  ^m ${Translation.tr("Mirror")}  ^w ${Translation.tr("Window")}`
                    : ""
                padX: 14
                padY: 8

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                AnsiBody {
                    id: body
                    open: root.open
                    anchors.fill: parent
                }
            }

            // Optional subtle CRT scanlines matching ansi.look.scanlines (e.g. tube preset)
            Canvas {
                anchors.fill: parent
                visible: root.scanStrength > 0.02
                opacity: root.scanStrength * 0.22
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
            visible: surfaceFrame.draws && root.presence > 0.01
            x: 4
            y: Math.max(0, revealClip.height - 2)
            width: Math.max(0, surfaceFrame.width - 8)
            height: 2
            color: ConnectStyle.accent
        }
    }
}
