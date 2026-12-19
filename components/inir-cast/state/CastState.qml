pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import "plan.js" as Plan

// Reactive state, preferences persistence, launcher registration, display probe,
// and on-demand LAN device scanner for iNiR Cast.
Singleton {
    id: root

    property bool open: false
    property bool settingsOpen: false
    property bool aboutOpen: false
    property var heldScreen: null

    // Persisted user preferences via ~/.config/inir/plugins/inir-cast.json
    property alias windowed: prefs.windowed
    property alias pinned: prefs.pinned
    property alias verticalLayout: prefs.verticalLayout
    property alias qualityPreset: prefs.qualityPreset
    property alias preferredTarget: prefs.preferredTarget
    property alias castSource: prefs.castSource
    property alias wirelessTab: prefs.wirelessTab
    property alias activeChannel: prefs.activeChannel
    property alias wirelessExtend: prefs.wirelessExtend
    property alias vncVirtualExtend: prefs.vncVirtualExtend
    property alias lanPort: prefs.lanPort

    readonly property int panelTargetWidth: Math.round((root.verticalLayout ? 520 : 720) * CastStyle.density)
    readonly property string vkmsCommandText: "modprobe vkms"
    readonly property bool isLightTheme: !CastStyle.dark
    property bool _updatingAppMap: false

    // Dynamic probe snapshot
    property string probedCompositor: ""
    readonly property string compositor: CompositorService.isHyprland ? "hyprland"
        : CompositorService.isUmbriel ? "umbriel"
        : CompositorService.niriNative ? "niri"
        : root.probedCompositor

    property var outputs: []
    property bool outputsReady: false
    property string probeError: ""
    property var mirrors: []
    property string lanIp: ""
    property bool vaapiReady: false
    property string vaapiDevice: ""
    property var tools: ({})

    // On-demand LAN device discovery state (0 background polling when closed)
    property var discoveredDevices: []
    property bool scanningDevices: false
    property bool hasScannedDevices: false
    property string selectedDeviceLabel: ""

    readonly property var capabilities: Plan.evaluateCapabilities(
        root.compositor,
        root.tools,
        { vaapiReady: root.vaapiReady, lanIp: root.lanIp },
        root.outputs
    )
    readonly property var primaryOutput: Plan.selectPrimary(root.outputs)
    readonly property var secondaryOutputs: Plan.listSecondaries(root.outputs, false)
    readonly property var virtualOutputs: Plan.listVirtualOutputs(root.outputs)
    readonly property var selectedTarget: Plan.pickSecondary(root.outputs, root.preferredTarget, false)
    readonly property string activeWiredMode: root.outputsReady ? Plan.inferWiredMode(root.outputs, root.mirrors) : ""

    // Wired switching lifecycle: "idle" | "applying" | "done" | "failed"
    property string wiredPhase: "idle"
    property string applyingMode: ""
    property string errorMessage: ""
    property bool _pendingApply: false
    property bool urlCopied: false
    property bool vkmsCopied: false

    // Stream facade bindings
    readonly property bool casting: stream.casting
    readonly property string activeBackend: stream.activeBackend
    readonly property string castUrl: stream.castUrl
    readonly property string qrPath: stream.qrPath
    readonly property int qrStamp: stream.qrStamp
    readonly property string activeEncoder: stream.activeEncoder
    readonly property string activeCaptureOutput: stream.activeCaptureOutput
    readonly property int connectedClients: stream.connectedClients
    readonly property string castError: stream.castError

    Component.onCompleted: root.registerAppEntry()
    onIsLightThemeChanged: root.registerAppEntry()

    Connections {
        target: AppSearch
        function on_StartupClassMapChanged(): void { root.registerAppEntry() }
    }

    function registerAppEntry(): void {
        if (root._updatingAppMap)
            return
        const iconPath = root.scriptPath(root.isLightTheme ? "assets/icon-light.svg" : "assets/icon-dark.svg")
        const cur = AppSearch._startupClassMap?.["inir-cast"]
        if (cur && cur.icon === iconPath)
            return
        root._updatingAppMap = true
        const nextMap = Object.assign({}, AppSearch._startupClassMap ?? {})
        nextMap["inir-cast"] = {
            id: "",
            name: "iNiR Cast",
            icon: iconPath,
            command: [],
            execute: () => { root.toggle() }
        }
        AppSearch._startupClassMap = nextMap
        root._updatingAppMap = false
    }

    function scriptPath(relPath: string): string {
        const viaPlugin = Plugins.path("inir-cast", relPath)
        if (viaPlugin.length > 0)
            return viaPlugin
        return Quickshell.shellPath(`modules/inir-cast/${relPath}`)
    }

    function show(): void {
        if (root.open)
            return
        root.heldScreen = GlobalStates.focusedScreen
        root.open = true
        root.refresh()
        root.scanDevices()
    }

    function hide(): void {
        if (!root.open)
            return
        closeDeferTimer.restart()
    }

    function toggle(): void {
        if (root.open)
            root.hide()
        else
            root.show()
    }

    function toggleSheet(name: string): void {
        if (name === "settings") {
            const next = !root.settingsOpen
            root.settingsOpen = next
            if (next) root.aboutOpen = false
        } else if (name === "about") {
            const next = !root.aboutOpen
            root.aboutOpen = next
            if (next) root.settingsOpen = false
        }
    }

    function toggleWindowed(): void { root.windowed = !root.windowed }
    function togglePinned(): void { root.pinned = !root.pinned }
    function toggleLayout(): void { root.verticalLayout = !root.verticalLayout }

    function selectChannel(channelId: string): void {
        if (["wired", "browser", "miracast", "vnc", "network"].includes(channelId)) {
            root.activeChannel = channelId
            if (Plan.CAST_TABS.includes(channelId))
                root.wirelessTab = channelId
        }
    }

    function refresh(): void {
        if (!probeProc.running)
            probeProc.running = true
    }

    function scanDevices(): void {
        if (discoverProc.running)
            return
        root.scanningDevices = true
        discoverProc.running = true
    }

    function connectToDevice(dev: var): void {
        if (!dev)
            return
        root.selectedDeviceLabel = String(dev.name ?? dev.ip ?? "")
        const protos = Array.isArray(dev.protocols) ? dev.protocols : []
        if (protos.includes("VNC") && root.capabilities.vnc.available) {
            root.selectChannel("vnc")
            root.startCast("vnc")
            return
        }
        if (protos.includes("Miracast") && root.capabilities.miracast.available) {
            root.selectChannel("miracast")
            root.startCast("miracast")
            return
        }
        root.selectChannel("browser")
        if (!root.casting || root.activeBackend !== "browser")
            root.startCast("browser")
    }

    function compositorLabel(): string {
        if (root.compositor === "niri")
            return "Niri"
        if (root.compositor === "umbriel")
            return "Umbriel"
        if (root.compositor === "hyprland")
            return "Hyprland"
        return Translation.tr("Unknown")
    }

    function modeLabel(mode: string): string {
        switch (mode) {
        case "pcOnly": return Translation.tr("PC screen only")
        case "duplicate": return Translation.tr("Duplicate")
        case "extend": return Translation.tr("Extend")
        case "secondOnly": return Translation.tr("Second screen only")
        }
        return mode
    }

    function canSelectWiredMode(mode: string): bool {
        if (!root.capabilities.wired.supported || !root.outputsReady || root.wiredPhase === "applying" || !root.primaryOutput)
            return false
        if (mode === "pcOnly")
            return true
        if (!root.selectedTarget)
            return false
        if (mode === "duplicate" && !root.capabilities.wired.duplicateReady)
            return false
        return true
    }

    function applyWiredMode(mode: string): void {
        if (root.wiredPhase === "applying")
            return
        root.errorMessage = ""
        root.applyingMode = mode
        if (!Plan.WIRE_MODES.includes(mode)) {
            root._reportWiredFailure(Translation.tr("Unknown projection mode: %1").arg(mode))
            return
        }
        root.wiredPhase = "applying"
        root._pendingApply = true
        root.refresh()
    }

    function _continueWiredApply(): void {
        if (!root._pendingApply)
            return
        root._pendingApply = false
        if (root.probeError.length > 0) {
            root._reportWiredFailure(Translation.tr("Could not query displays: %1").arg(root.probeError))
            return
        }
        const planResult = Plan.buildWiredPlan({
            mode: root.applyingMode,
            compositor: root.compositor,
            outputs: root.outputs,
            targetName: root.preferredTarget,
            mirrors: root.mirrors
        })
        if (planResult.error) {
            root._reportWiredFailure(root._translatePlanError(planResult.error))
            return
        }
        if (root.applyingMode === "duplicate" && !root.capabilities.wired.duplicateReady) {
            root._reportWiredFailure(Translation.tr("wl-mirror is required for Duplicate mode"))
            return
        }
        if (root.open && root.heldScreen && Plan.disablesOutput(planResult.steps, String(root.heldScreen.name ?? "")))
            root.open = false
        stream.runWiredSteps(planResult.steps)
    }

    function _translatePlanError(code: string): string {
        if (code === "unsupportedCompositor")
            return Translation.tr("Wired switching supports Niri, Umbriel and Hyprland")
        if (code === "noDisplays")
            return Translation.tr("No active displays detected")
        if (code === "noSecondary")
            return Translation.tr("Connect an external screen or use Wireless / TV Cast")
        return Translation.tr("Unknown projection mode: %1").arg(root.applyingMode)
    }

    function _reportWiredFailure(msg: string): void {
        root._pendingApply = false
        root.errorMessage = msg
        root.wiredPhase = "failed"
        if (!root.open)
            root.show()
    }

    function startCast(method: string): void {
        const chosen = method.length > 0 ? method : root.wirelessTab
        if (Plan.CAST_TABS.includes(chosen)) {
            root.wirelessTab = chosen
            root.activeChannel = chosen
        }

        if (chosen === "browser") {
            if (!root.capabilities.browser.available) {
                root.errorMessage = Translation.tr("Install wf-recorder (recommended) or grim to stream to a TV browser")
                if (!root.open) root.show()
                return
            }
            const useExtend = root.wirelessExtend && root.capabilities.wirelessExtend.ready
            stream.startBrowserStream(
                root._resolvedCastOutput(),
                root.qualityPreset,
                root.lanPort,
                root.vaapiReady ? root.vaapiDevice : "none",
                root.compositor,
                root.outputs,
                useExtend
            )
            return
        }

        if (chosen === "miracast") {
            if (!root.capabilities.miracast.available) {
                root.errorMessage = Translation.tr("Install gnome-network-displays to use Miracast")
                if (!root.open) root.show()
                return
            }
            stream.startMiracastApp()
            return
        }

        if (chosen === "vnc") {
            if (!root.capabilities.vnc.available) {
                root.errorMessage = Translation.tr("Install wayvnc to start a VNC display server")
                if (!root.open) root.show()
                return
            }
            const useVirt = root.vncVirtualExtend && root.capabilities.vnc.virtualExtendSupported
            stream.startVncStream(root.compositor, root.outputs, root.lanIp, root._resolvedCastOutput(), useVirt)
        }
    }

    function stopCast(): void {
        stream.stopStream()
    }

    function toggleCast(method: string): void {
        if (root.casting && (method.length === 0 || root.activeBackend === method))
            root.stopCast()
        else
            root.startCast(method)
    }

    function _resolvedCastOutput(): string {
        const enabledList = root.outputs.filter(o => o.enabled && !o.virtual)
        if (root.castSource.length > 0 && enabledList.some(o => o.name === root.castSource))
            return root.castSource
        if (root.primaryOutput && root.primaryOutput.enabled)
            return String(root.primaryOutput.name)
        return enabledList.length > 0 ? String(enabledList[0].name) : ""
    }

    function _copyText(value: string): void {
        if (value.length === 0)
            return
        if (root.capabilities.browser.clipboardAvailable)
            Quickshell.execDetached(["wl-copy", value])
        else
            Quickshell.clipboardText = value
    }

    function copyUrl(): void {
        const targetUrl = root.castUrl.length > 0
            ? root.castUrl
            : (root.lanIp.length > 0 ? `http://${root.lanIp}:${root.lanPort}` : "")
        if (targetUrl.length === 0)
            return
        root._copyText(targetUrl)
        root.urlCopied = true
        copiedResetTimer.restart()
    }

    function copyVkmsCommand(): void {
        root._copyText(root.vkmsCommandText)
        root.vkmsCopied = true
        vkmsCopiedResetTimer.restart()
    }

    onOpenChanged: {
        if (!root.open) {
            root.settingsOpen = false
            root.aboutOpen = false
            if (root.wiredPhase !== "applying") {
                root.wiredPhase = "idle"
                root.errorMessage = ""
            }
        }
    }

    StreamController {
        id: stream
        probeScriptPath: root.scriptPath("scripts/probe_displays.py")
        lanScriptPath: root.scriptPath("scripts/lan_cast.py")
        onRequestProbe: root.refresh()
        onWiredCompleted: {
            root.wiredPhase = "done"
            root.refresh()
            if (root.open)
                wiredDoneTimer.restart()
            else
                root.wiredPhase = "idle"
        }
        onWiredFailed: message => {
            root._reportWiredFailure(
                message.length > 0
                    ? Translation.tr("Display switch failed: %1").arg(message)
                    : Translation.tr("Display switch failed")
            )
        }
    }

    FileView {
        id: prefsFile
        path: Directories.pluginFile("inir-cast")
        watchChanges: true
        atomicWrites: false
        onFileChanged: prefsFile.reload()
        onAdapterUpdated: prefsFile.writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                prefsFile.writeAdapter()
        }
        JsonAdapter {
            id: prefs
            property bool windowed: false
            property bool pinned: false
            property bool verticalLayout: false
            property string qualityPreset: "balanced"
            property string preferredTarget: ""
            property string castSource: ""
            property string wirelessTab: "browser"
            property string activeChannel: "wired"
            property bool wirelessExtend: false
            property bool vncVirtualExtend: false
            property int lanPort: 8765
        }
    }

    Timer { id: closeDeferTimer; interval: 0; repeat: false; onTriggered: root.open = false }
    Timer { id: wiredDoneTimer; interval: 700; repeat: false; onTriggered: if (root.wiredPhase === "done") root.wiredPhase = "idle" }
    Timer { id: copiedResetTimer; interval: 1800; repeat: false; onTriggered: root.urlCopied = false }
    Timer { id: vkmsCopiedResetTimer; interval: 1800; repeat: false; onTriggered: root.vkmsCopied = false }

    // Hot-plug refresh ONLY while the panel is visible on screen.
    Timer {
        id: hotplugTimer
        interval: 2500
        repeat: true
        running: root.open && root.wiredPhase !== "applying"
        onTriggered: root.refresh()
    }

    Process {
        id: probeProc
        command: ["python3", "-B", root.scriptPath("scripts/probe_displays.py")]
        stdout: StdioCollector { id: probeOut }
        stderr: StdioCollector { id: probeErr }
        onExited: exitCode => {
            if (exitCode === 0) {
                try {
                    const data = JSON.parse(probeOut.text)
                    root.probedCompositor = String(data.compositor ?? "")
                    root.tools = data.tools ?? ({})
                    root.lanIp = String(data.lanIp ?? "")
                    root.vaapiReady = Boolean(data.vaapiReady)
                    root.vaapiDevice = String(data.vaapiDevice ?? "")
                    root.mirrors = Plan.parseMirrorProcesses(String(data.mirrorsText ?? ""))
                    const activeComp = root.compositor
                    if (data.outputs !== null && data.outputs !== undefined) {
                        root.outputs = Plan.normalizeOutputs(activeComp, data.outputs)
                        root.outputsReady = true
                        root.probeError = ""
                    } else {
                        root.outputs = []
                        root.outputsReady = true
                        root.probeError = String(data.outputsError ?? "")
                    }
                } catch (e) {
                    root.probeError = String(e)
                }
            } else {
                root.probeError = String(probeErr.text ?? "").trim().split("\n")[0] || `exit ${exitCode}`
            }
            root._continueWiredApply()
        }
    }

    Process {
        id: discoverProc
        command: ["python3", "-B", root.scriptPath("scripts/discover_devices.py")]
        stdout: StdioCollector { id: discoverOut }
        onExited: exitCode => {
            root.scanningDevices = false
            root.hasScannedDevices = true
            if (exitCode === 0) {
                try {
                    const parsed = JSON.parse(discoverOut.text)
                    root.discoveredDevices = Array.isArray(parsed.devices) ? parsed.devices : []
                } catch (e) {}
            }
        }
    }
}
