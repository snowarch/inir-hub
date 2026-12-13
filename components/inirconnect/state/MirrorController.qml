pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

QtObject {
    id: ctrl

    required property var state
    readonly property bool running: scrcpyProc.running
    property int placementAttempts: 0

    property var scrcpyProc: Process {
        id: scrcpyProc
        onRunningChanged: {
            if (running) {
                ctrl.placementAttempts = 0
                placementTimer.restart()
            } else {
                placementTimer.stop()
                resizeFixTimer.stop()
                ctrl.state.mirrorDetached = false
                ctrl.state.mirrorKeyboardOpen = false
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 127)
                ctrl.state.statusMessage = Translation.tr("scrcpy is not installed")
        }
    }

    property var placementTimer: Timer {
        id: placementTimer
        interval: 120
        repeat: true
        onTriggered: {
            if (!scrcpyProc.running || ctrl.placementAttempts >= 25) {
                placementTimer.stop()
                return
            }
            ctrl.placementAttempts++
            if (ctrl.applyPlacement())
                placementTimer.stop()
        }
    }

    property var resizeFixTimer: Timer {
        id: resizeFixTimer
        interval: 350
        repeat: false
        onTriggered: {
            const win = ctrl.state.scrcpyWindow
            if (!win || !ctrl.state.mirrorEmbeddedActive) return
            const wid = String(win.id)
            const aspect = ctrl.state.phoneScreenW / Math.max(1, ctrl.state.phoneScreenH)
            const targetH = 820
            const targetW = Math.max(240, Math.round(targetH * aspect))
            Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", wid])
            Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", wid, String(targetW)])
            Quickshell.execDetached(["niri", "msg", "action", "set-window-height", "--id", wid, String(targetH)])
        }
    }

    property var bootResumeTimer: Timer {
        id: bootResumeTimer
        interval: 1500
        repeat: false
        onTriggered: ctrl.state.resumePolling()
    }

    function _workspaceInfo(): var {
        const list = Object.values(NiriService.workspaces ?? ({}))
        const active = list.find(ws => ws?.is_focused) ?? list.find(ws => ws?.is_active) ?? null
        const out = active?.output ?? ""
        const sameOut = out.length > 0 ? list.filter(ws => ws?.output === out) : list
        let maxIdx = 1
        for (const ws of sameOut) {
            const idx = Number(ws?.idx ?? 1)
            if (idx > maxIdx) maxIdx = idx
        }
        const activeIdx = Number(active?.idx ?? 1)
        const bgIdx = activeIdx < maxIdx ? maxIdx : maxIdx + 1
        return { activeIdx: activeIdx, bgIdx: bgIdx }
    }

    function applyPlacement(): bool {
        const win = ctrl.state.scrcpyWindow
        if (!win) return false
        const wid = String(win.id)
        const isFloat = Boolean(win.isFloating ?? win.is_floating)
        const ws = ctrl._workspaceInfo()
        const aspect = ctrl.state.phoneScreenW / Math.max(1, ctrl.state.phoneScreenH)
        const targetH = 820
        const targetW = Math.max(240, Math.round(targetH * aspect))
        if (ctrl.state.mirrorEmbeddedActive) {
            if (!isFloat)
                Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", wid])
            Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", wid, String(targetW)])
            Quickshell.execDetached(["niri", "msg", "action", "set-window-height", "--id", wid, String(targetH)])
            Quickshell.execDetached([
                "niri", "msg", "action", "move-window-to-workspace",
                "--window-id", wid, "--focus", "false", String(ws.bgIdx)
            ])
            resizeFixTimer.restart()
        } else {
            Quickshell.execDetached([
                "niri", "msg", "action", "move-window-to-workspace",
                "--window-id", wid, "--focus", "true", String(ws.activeIdx)
            ])
            if (ctrl.state.mirrorFloating) {
                if (!isFloat)
                    Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", wid])
                Quickshell.execDetached(["niri", "msg", "action", "set-window-width", "--id", wid, String(targetW)])
                Quickshell.execDetached(["niri", "msg", "action", "set-window-height", "--id", wid, String(targetH)])
            } else if (isFloat) {
                Quickshell.execDetached(["niri", "msg", "action", "move-window-to-tiling", "--id", wid])
            }
            NiriService.focusWindow(win.id)
        }
        return true
    }

    function onWindowDetected(): void {
        if (ctrl.state.scrcpyWindowId >= 0 && scrcpyProc.running) {
            placementTimer.stop()
            ctrl.applyPlacement()
        }
    }

    function preferredSerial(): string {
        const s = ctrl.state.selectedSerial
        if (s.length === 0) return ""
        if (s.includes(":")) {
            const usbMatch = (ctrl.state.devices ?? []).find(d =>
                d.online
                && d.serial && d.serial.length > 0 && !d.serial.includes(":")
                && d.name && ctrl.state.deviceName
                && d.name.toLowerCase() === ctrl.state.deviceName.toLowerCase()
            )
            if (usbMatch) return usbMatch.serial
        }
        return s
    }

    function _launch(screenOff: bool): void {
        const st = ctrl.state
        st.pausePollingForMirror()
        bootResumeTimer.restart()
        st.mirrorDetached = false
        const serial = ctrl.preferredSerial()
        const title = st.mirrorInPanel ? "iNiRConnectMirror" : st.deviceName
        const aspect = st.phoneScreenW / Math.max(1, st.phoneScreenH)
        const targetH = 820
        const targetW = Math.max(240, Math.round(targetH * aspect))
        const args = [
            "env", "SDL_RENDER_VSYNC=0", "scrcpy",
            "-s", serial,
            "--window-title=" + title,
            "--window-width=" + String(targetW),
            "--window-height=" + String(targetH),
            "--max-fps=60"
        ]
        if (screenOff)
            args.push("--turn-screen-off", "--stay-awake")
        if (st.mirrorInPanel)
            args.push("--window-borderless", "--max-size=960", "--video-bit-rate=6M", "--no-clipboard-autosync", "--no-mouse-hover")
        else
            args.push("--video-bit-rate=12M")
        if (!screenOff && !st.audioEnabled)
            args.push("--no-audio")
        if (!screenOff && st.keepAwake)
            args.push("--stay-awake")
        if (!st.mirrorInPanel && !st.windowed && !st.pinned)
            st.open = false
        scrcpyProc.command = args
        scrcpyProc.running = true
    }

    function openOrToggle(): void {
        if (scrcpyProc.running) {
            scrcpyProc.running = false
            return
        }
        if (!ctrl.state.requireAdbOrGuide(Translation.tr("Screen mirror (scrcpy)"))) return
        ctrl._launch(false)
    }

    function turnScreenOff(): void {
        if (!ctrl.state.requireAdbOrGuide(Translation.tr("Screen off"))) return
        ctrl._launch(true)
    }

    function popOut(): void {
        ctrl.state.mirrorDetached = true
        if (scrcpyProc.running)
            ctrl.applyPlacement()
    }

    function embed(): void {
        ctrl.state.mirrorDetached = false
        if (!ctrl.state.mirrorInPanel)
            ctrl.state.mirrorInPanel = true
        if (scrcpyProc.running)
            ctrl.applyPlacement()
    }

    function stop(): void {
        if (scrcpyProc.running)
            scrcpyProc.running = false
    }

    function sendTap(normX: real, normY: real): void {
        if (ctrl.state.selectedSerial.length === 0) return
        const px = Math.max(0, Math.min(ctrl.state.phoneScreenW, Math.round(normX * ctrl.state.phoneScreenW)))
        const py = Math.max(0, Math.min(ctrl.state.phoneScreenH, Math.round(normY * ctrl.state.phoneScreenH)))
        Quickshell.execDetached(["adb", "-s", ctrl.state.selectedSerial, "shell", "input", "tap", String(px), String(py)])
    }

    function sendSwipe(nx1: real, ny1: real, nx2: real, ny2: real, durationMs: int): void {
        if (ctrl.state.selectedSerial.length === 0) return
        const x1 = Math.max(0, Math.min(ctrl.state.phoneScreenW, Math.round(nx1 * ctrl.state.phoneScreenW)))
        const y1 = Math.max(0, Math.min(ctrl.state.phoneScreenH, Math.round(ny1 * ctrl.state.phoneScreenH)))
        const x2 = Math.max(0, Math.min(ctrl.state.phoneScreenW, Math.round(nx2 * ctrl.state.phoneScreenW)))
        const y2 = Math.max(0, Math.min(ctrl.state.phoneScreenH, Math.round(ny2 * ctrl.state.phoneScreenH)))
        const dur = Math.max(80, Math.min(1200, Math.round(durationMs)))
        Quickshell.execDetached(["adb", "-s", ctrl.state.selectedSerial, "shell", "input", "swipe", String(x1), String(y1), String(x2), String(y2), String(dur)])
    }

    function sendScroll(normX: real, normY: real, deltaY: real): void {
        const dy = deltaY > 0 ? 0.22 : -0.22
        const y1 = Math.max(0.15, Math.min(0.85, normY))
        const y2 = Math.max(0.05, Math.min(0.95, y1 + dy))
        ctrl.sendSwipe(normX, y1, normX, y2, 180)
    }
}
