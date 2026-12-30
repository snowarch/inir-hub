pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "plan.js" as Plan

// Manages wired display transition steps and active wireless streaming processes
// (LAN Smart TV HTTP server with Mirror or Virtual Extend, Miracast, and WayVNC).
Item {
    id: ctrl
    visible: false

    property string probeScriptPath: ""
    property string lanScriptPath: ""

    // Active wireless stream telemetry
    property string activeBackend: ""
    readonly property bool casting: lanProc.running || miracastProc.running || vncProc.running || virtCreateProc.running
    property bool transitioning: false
    property var _pendingRestart: null
    property string castUrl: ""
    property string castPin: ""
    property string qrPath: ""
    property int qrStamp: 0
    property string activeEncoder: ""
    property string activeCaptureOutput: ""
    property int connectedClients: 0
    property string castError: ""
    property string virtualOutputName: ""
    property string virtualCompositor: ""
    property var _virtualTeardownCmd: null

    // Pending browser/VNC launch args when waiting for virtual output creation or enable
    property var _pendingBrowserArgs: null
    property var _pendingConfigureCmd: null
    property bool _pendingForVnc: false
    property bool _vncTriedGpu: false
    property bool _vncIsVirtual: false
    property bool _vncUserStopping: false
    property string _vncTargetOutput: ""

    // Wired execution queue
    property var _queue: []
    property var _currentStep: null
    property string _awaitTarget: ""
    property int _awaitAttempts: 0

    signal wiredCompleted()
    signal wiredFailed(string message)
    signal requestProbe()

    Component.onDestruction: ctrl.stopStream()

    function runWiredSteps(steps: var): void {
        ctrl._queue = Array.isArray(steps) ? steps.slice() : []
        ctrl._currentStep = null
        ctrl._advanceWired()
    }

    function _advanceWired(): void {
        if (ctrl._queue.length === 0) {
            ctrl._currentStep = null
            ctrl.wiredCompleted()
            return
        }
        const nextStep = ctrl._queue[0]
        ctrl._queue = ctrl._queue.slice(1)
        ctrl._currentStep = nextStep

        if (nextStep.action === "enable" || nextStep.action === "disable" || nextStep.action === "stopMirrors" || nextStep.action === "setMode") {
            if (!nextStep.command || nextStep.command.length === 0) {
                stepDelayTimer.interval = 0
                stepDelayTimer.restart()
                return
            }
            wiredStepProc.command = nextStep.command
            wiredStepProc.running = true
            return
        }

        if (nextStep.action === "awaitOutput") {
            ctrl._awaitTarget = String(nextStep.output ?? "")
            ctrl._awaitAttempts = 0
            awaitCheckProc.running = true
            return
        }

        if (nextStep.action === "startMirror") {
            Quickshell.execDetached(["env", "INIR_CAST_MIRROR=1"].concat(nextStep.command))
            mirrorSettleTimer.restart()
            return
        }

        stepDelayTimer.interval = 0
        stepDelayTimer.restart()
    }

    function _buildLanCommand(outputName: string, presetId: string, port: int, vaapiDevice: string): var {
        const preset = Plan.QUALITY_PRESETS[presetId] ?? Plan.QUALITY_PRESETS.balanced
        const cmd = [
            "python3",
            "-B",
            ctrl.lanScriptPath,
            "--port", String(port > 0 ? port : 8765),
            "--width", String(preset.width),
            "--fps", String(preset.fps),
            "--quality", String(preset.quality)
        ]
        if (outputName.length > 0) {
            cmd.push("--output")
            cmd.push(outputName)
        }
        if (vaapiDevice.length > 0) {
            cmd.push("--vaapi-device")
            cmd.push(vaapiDevice)
        }
        return cmd
    }

    function _hasLiveStreamProc(): bool {
        return lanProc.running || miracastProc.running || vncProc.running || virtCreateProc.running || virtDestroyProc.running
    }

    function _queueOrRun(spec: var): void {
        if (ctrl._hasLiveStreamProc()) {
            ctrl._pendingRestart = spec
            ctrl.transitioning = true
            ctrl._stopActiveProcesses()
            stopFallbackTimer.restart()
            return
        }
        ctrl.transitioning = false
        ctrl._executeStreamSpec(spec)
    }

    function _checkPendingRestart(): void {
        if (!ctrl._pendingRestart)
            return
        if (ctrl._hasLiveStreamProc())
            return
        stopFallbackTimer.stop()
        restartSettleTimer.restart()
    }

    function _executeStreamSpec(spec: var): void {
        if (!spec)
            return
        if (spec.kind === "browser") {
            ctrl._doStartBrowser(spec.outputName, spec.presetId, spec.port, spec.vaapiDevice, spec.compositor, spec.outputs, spec.extendWireless)
        } else if (spec.kind === "miracast") {
            ctrl._doStartMiracast()
        } else if (spec.kind === "vnc") {
            ctrl._doStartVnc(spec.compositor, spec.outputs, spec.lanIp, spec.outputName, spec.virtualExtend)
        }
    }

    function startBrowserStream(outputName: string, presetId: string, port: int, vaapiDevice: string, compositor: string, outputs: var, extendWireless: bool): void {
        ctrl._queueOrRun({
            kind: "browser",
            outputName: outputName,
            presetId: presetId,
            port: port,
            vaapiDevice: vaapiDevice,
            compositor: compositor,
            outputs: outputs,
            extendWireless: extendWireless
        })
    }

    function _doStartBrowser(outputName: string, presetId: string, port: int, vaapiDevice: string, compositor: string, outputs: var, extendWireless: bool): void {
        ctrl.castError = ""
        ctrl.connectedClients = 0
        ctrl.activeEncoder = "starting"
        ctrl.activeBackend = "browser"

        if (extendWireless) {
            const plan = Plan.resolveWirelessExtendPlan(compositor, outputs, presetId)
            if (plan.ready && plan.needsCreate && plan.createCommand) {
                ctrl.virtualOutputName = plan.outputName
                ctrl.virtualCompositor = compositor
                ctrl._virtualTeardownCmd = plan.destroyCommand
                ctrl._pendingForVnc = false
                ctrl._pendingConfigureCmd = plan.configureCommand
                ctrl._pendingBrowserArgs = { output: plan.outputName, preset: presetId, port: port, vaapi: vaapiDevice }
                virtCreateProc.command = plan.createCommand
                virtCreateProc.running = true
                return
            }
            if (plan.ready && plan.outputName.length > 0) {
                ctrl.virtualOutputName = plan.outputName
                ctrl.virtualCompositor = compositor
                ctrl._virtualTeardownCmd = plan.disableCommand
                if (plan.enableCommand) {
                    ctrl._pendingForVnc = false
                    ctrl._pendingConfigureCmd = null
                    ctrl._pendingBrowserArgs = { output: plan.outputName, preset: presetId, port: port, vaapi: vaapiDevice }
                    virtCreateProc.command = plan.enableCommand
                    virtCreateProc.running = true
                    return
                }
                ctrl.activeCaptureOutput = plan.outputName
                lanProc.command = ctrl._buildLanCommand(plan.outputName, presetId, port, vaapiDevice)
                lanProc.running = true
                return
            }
        }

        ctrl.activeCaptureOutput = outputName
        lanProc.command = ctrl._buildLanCommand(outputName, presetId, port, vaapiDevice)
        lanProc.running = true
    }

    function startMiracastApp(): void {
        ctrl._queueOrRun({ kind: "miracast" })
    }

    function _doStartMiracast(): void {
        ctrl.castError = ""
        ctrl.castUrl = ""
        ctrl.qrPath = ""
        ctrl.activeCaptureOutput = ""
        ctrl.activeEncoder = "miracast"
        ctrl.activeBackend = "miracast"
        miracastProc.command = ["gnome-network-displays"]
        miracastProc.running = true
    }

    function startVncStream(compositor: string, outputs: var, lanIp: string, outputName: string, virtualExtend: bool): void {
        ctrl._queueOrRun({
            kind: "vnc",
            compositor: compositor,
            outputs: outputs,
            lanIp: lanIp,
            outputName: outputName,
            virtualExtend: virtualExtend
        })
    }

    function _doStartVnc(compositor: string, outputs: var, lanIp: string, outputName: string, virtualExtend: bool): void {
        ctrl._vncUserStopping = false
        ctrl.castError = ""
        ctrl.qrPath = ""
        ctrl.connectedClients = 0
        ctrl.activeEncoder = virtualExtend ? "vnc-virtual" : "vnc"
        ctrl.activeBackend = "vnc"
        ctrl.castUrl = "vnc://127.0.0.1:5900"

        if (virtualExtend) {
            const plan = Plan.resolveWirelessExtendPlan(compositor, outputs, "balanced")
            if (plan.ready && plan.needsCreate && plan.createCommand) {
                ctrl.virtualOutputName = plan.outputName
                ctrl.virtualCompositor = compositor
                ctrl._virtualTeardownCmd = plan.destroyCommand
                ctrl._pendingForVnc = true
                ctrl._pendingConfigureCmd = plan.configureCommand
                ctrl._pendingBrowserArgs = null
                virtCreateProc.command = plan.createCommand
                virtCreateProc.running = true
                return
            }
            if (plan.ready && plan.outputName.length > 0) {
                ctrl.virtualOutputName = plan.outputName
                ctrl.virtualCompositor = compositor
                ctrl._virtualTeardownCmd = plan.disableCommand
                if (plan.enableCommand) {
                    ctrl._pendingForVnc = true
                    ctrl._pendingConfigureCmd = null
                    ctrl._pendingBrowserArgs = null
                    virtCreateProc.command = plan.enableCommand
                    virtCreateProc.running = true
                    return
                }
                ctrl._launchWayvnc(plan.outputName, true, false)
                return
            }
        }
        ctrl._launchWayvnc(outputName, virtualExtend || Plan.isVirtualOutput(outputName), true)
    }

    function _launchWayvnc(targetOutput: string, isVirtual: bool, allowGpu: bool): void {
        const spec = Plan.buildWayvncCommand({
            output: targetOutput,
            port: 5900,
            virtualExtend: isVirtual,
            allowGpu: allowGpu
        })
        ctrl._vncTargetOutput = targetOutput
        ctrl._vncIsVirtual = spec.isVirtual
        ctrl._vncTriedGpu = spec.useGpu
        ctrl.activeCaptureOutput = targetOutput
        vncProc.command = spec.command
        vncProc.running = true
    }

    function stopStream(): void {
        ctrl._pendingRestart = null
        restartSettleTimer.stop()
        stopFallbackTimer.stop()
        ctrl.transitioning = false
        ctrl._stopActiveProcesses()
    }

    function _stopActiveProcesses(): void {
        ctrl._vncUserStopping = true
        ctrl._pendingBrowserArgs = null
        ctrl._pendingConfigureCmd = null
        ctrl._pendingForVnc = false
        virtualLaunchDelayTimer.stop()
        if (virtCreateProc.running)
            virtCreateProc.running = false
        if (lanProc.running)
            lanProc.running = false
        if (miracastProc.running)
            miracastProc.running = false
        if (vncProc.running)
            vncProc.running = false
        ctrl._cleanupVirtualOutput()
        ctrl.activeBackend = ""
        ctrl.castUrl = ""
        ctrl.castPin = ""
        ctrl.qrPath = ""
        ctrl.activeEncoder = ""
        ctrl.activeCaptureOutput = ""
        ctrl.connectedClients = 0
    }

    function _cleanupVirtualOutput(): void {
        const teardown = ctrl._virtualTeardownCmd
        ctrl._virtualTeardownCmd = null
        const prevName = ctrl.virtualOutputName
        const prevComp = ctrl.virtualCompositor
        ctrl.virtualOutputName = ""
        ctrl.virtualCompositor = ""
        if (Array.isArray(teardown) && teardown.length > 0) {
            virtDestroyProc.command = teardown
            virtDestroyProc.running = true
            return
        }
        if (prevName.length === 0)
            return
        const spec = Plan.virtualOutputSpec(prevComp, prevName, "1280x720@30")
        if (spec.supported && spec.destroyCommand) {
            virtDestroyProc.command = spec.destroyCommand
            virtDestroyProc.running = true
        }
    }

    Timer {
        id: stepDelayTimer
        interval: 80
        repeat: false
        onTriggered: ctrl._advanceWired()
    }

    Timer {
        id: mirrorSettleTimer
        interval: 240
        repeat: false
        onTriggered: ctrl._advanceWired()
    }

    Timer {
        id: awaitRetryTimer
        interval: 150
        repeat: false
        onTriggered: awaitCheckProc.running = true
    }

    Timer {
        id: restartSettleTimer
        interval: 220
        repeat: false
        onTriggered: {
            const spec = ctrl._pendingRestart
            ctrl._pendingRestart = null
            ctrl.transitioning = false
            if (spec)
                ctrl._executeStreamSpec(spec)
        }
    }

    Timer {
        id: stopFallbackTimer
        interval: 1600
        repeat: false
        onTriggered: {
            if (ctrl._hasLiveStreamProc()) {
                ctrl._pendingRestart = null
                ctrl.transitioning = false
                ctrl._stopActiveProcesses()
                ctrl.castError = "stopTimeout"
                return
            }
            if (ctrl._pendingRestart)
                restartSettleTimer.restart()
            else
                ctrl.transitioning = false
        }
    }

    Timer {
        id: virtualLaunchDelayTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (ctrl._pendingForVnc) {
                ctrl._pendingForVnc = false
                ctrl._launchWayvnc(ctrl.virtualOutputName, true, false)
                return
            }
            if (ctrl._pendingBrowserArgs) {
                const a = ctrl._pendingBrowserArgs
                ctrl._pendingBrowserArgs = null
                ctrl.activeCaptureOutput = a.output
                lanProc.command = ctrl._buildLanCommand(a.output, a.preset, a.port, a.vaapi)
                lanProc.running = true
            }
        }
    }

    Process {
        id: wiredStepProc
        stderr: StdioCollector { id: wiredStepErr }
        onExited: exitCode => {
            const step = ctrl._currentStep
            if (exitCode !== 0 && step && step.action !== "stopMirrors" && step.action !== "setMode") {
                const line = String(wiredStepErr.text ?? "").trim().split("\n")[0].trim()
                ctrl._queue = []
                ctrl._currentStep = null
                ctrl.wiredFailed(line)
                return
            }
            stepDelayTimer.interval = 60
            stepDelayTimer.restart()
        }
    }

    Process {
        id: awaitCheckProc
        command: ["python3", "-B", ctrl.probeScriptPath]
        stdout: StdioCollector { id: awaitCheckOut }
        onExited: exitCode => {
            let ready = false
            if (exitCode === 0) {
                try {
                    const snap = JSON.parse(awaitCheckOut.text)
                    const list = Plan.normalizeOutputs(snap.compositor, snap.outputs)
                    ready = list.some(o => o.name === ctrl._awaitTarget && o.enabled)
                } catch (e) {}
            }
            if (ready || ctrl._awaitAttempts >= 12) {
                ctrl._advanceWired()
            } else {
                ctrl._awaitAttempts += 1
                awaitRetryTimer.restart()
            }
        }
    }

    Process {
        id: lanProc
        stdout: SplitParser {
            onRead: data => {
                const line = String(data ?? "").trim()
                if (!line.startsWith("STATUS|"))
                    return
                try {
                    const info = JSON.parse(line.slice(7))
                    if (info.state === "error") {
                        ctrl.castError = String(info.error ?? "streamFailed")
                        ctrl.castUrl = ""
                        ctrl.castPin = ""
                        ctrl.qrPath = ""
                        ctrl.activeEncoder = ""
                        ctrl.connectedClients = 0
                        return
                    }
                    if (typeof info.url === "string" && info.url.length > 0)
                        ctrl.castUrl = info.url
                    if (typeof info.pin === "string" && info.pin.length > 0)
                        ctrl.castPin = info.pin
                    if (typeof info.qrPath === "string") {
                        ctrl.qrPath = info.qrPath
                        ctrl.qrStamp += 1
                    }
                    if (typeof info.encoder === "string" && info.encoder.length > 0)
                        ctrl.activeEncoder = info.encoder
                    if (typeof info.clients === "number")
                        ctrl.connectedClients = info.clients
                } catch (e) {}
            }
        }
        onExited: () => {
            ctrl._cleanupVirtualOutput()
            if (ctrl.activeBackend === "browser") {
                ctrl.activeBackend = ""
                ctrl.castUrl = ""
                ctrl.castPin = ""
                ctrl.qrPath = ""
                ctrl.activeEncoder = ""
                ctrl.activeCaptureOutput = ""
                ctrl.connectedClients = 0
            }
            ctrl._checkPendingRestart()
        }
    }

    Process {
        id: miracastProc
        onExited: () => {
            if (ctrl.activeBackend === "miracast") {
                ctrl.activeBackend = ""
                ctrl.activeEncoder = ""
            }
            ctrl._checkPendingRestart()
        }
    }

    Process {
        id: virtCreateProc
        stderr: StdioCollector { id: virtCreateErr }
        onExited: exitCode => {
            if (!ctrl._pendingBrowserArgs && !ctrl._pendingForVnc) {
                ctrl._checkPendingRestart()
                return
            }
            if (exitCode !== 0) {
                ctrl.castError = String(virtCreateErr.text ?? "").trim().split("\n")[0] || "virtualOutputFailed"
                ctrl.virtualOutputName = ""
                ctrl.virtualCompositor = ""
                ctrl._pendingBrowserArgs = null
                ctrl._pendingConfigureCmd = null
                ctrl._pendingForVnc = false
                ctrl.activeBackend = ""
                ctrl._checkPendingRestart()
                return
            }
            if (ctrl._pendingConfigureCmd) {
                Quickshell.execDetached(ctrl._pendingConfigureCmd)
                ctrl._pendingConfigureCmd = null
            }
            ctrl.requestProbe()
            virtualLaunchDelayTimer.restart()
        }
    }

    Process {
        id: virtDestroyProc
        onExited: () => {
            ctrl.requestProbe()
            ctrl._checkPendingRestart()
        }
    }

    Process {
        id: vncProc
        stderr: StdioCollector { id: vncErr }
        onExited: exitCode => {
            if (exitCode !== 0 && ctrl.activeBackend === "vnc" && !ctrl._vncUserStopping) {
                // If wayvnc -g crashed (at start or on first client connect), retry once without -g.
                if (ctrl._vncTriedGpu) {
                    ctrl._launchWayvnc(ctrl._vncTargetOutput, ctrl._vncIsVirtual, false)
                    return
                }
                const detail = String(vncErr.text ?? "").trim().split("\n")[0]
                if (detail.length > 0)
                    ctrl.castError = detail
            }
            ctrl._cleanupVirtualOutput()
            if (ctrl.activeBackend === "vnc") {
                ctrl.activeBackend = ""
                ctrl.castUrl = ""
                ctrl.activeEncoder = ""
                ctrl.activeCaptureOutput = ""
            }
            ctrl._checkPendingRestart()
        }
    }
}
