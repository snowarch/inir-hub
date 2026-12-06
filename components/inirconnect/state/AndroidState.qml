pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

Singleton {
    id: root

    property bool open: false
    property alias windowed: adapter.windowed
    property alias verticalLayout: adapter.verticalLayout
    property alias pinned: adapter.pinned
    property alias mediaVisible: adapter.mediaVisible
    property alias showMirror: adapter.showMirror
    property alias showNavButtons: adapter.showNavButtons
    property alias showStatus: adapter.showStatus
    property alias showQuickActions: adapter.showQuickActions
    property alias mirrorInPanel: adapter.mirrorInPanel
    property alias mirrorFloating: adapter.mirrorFloating
    property alias audioEnabled: adapter.audioEnabled
    property alias hiddenActions: adapter.hiddenActions
    property alias actionSizes: adapter.actionSizes
    property alias actionOrder: adapter.actionOrder
    property alias hiddenHeaderButtons: adapter.hiddenHeaderButtons

    property bool wirelessOpen: false
    property bool devicesOpen: false
    property bool shareOpen: false
    property bool notificationsOpen: false
    property bool customizeOpen: false
    property bool moreOpen: false

    readonly property var actionIds: [
        "share", "files", "notifications", "sms",
        "clipboard", "screenshot", "ring", "record",
        "ping", "keepAwake", "screenOff", "kdeApp",
        "mirror", "muteCall"
    ]
    readonly property var defaultActionSizes: ({
        share: 50,
        files: 50,
        notifications: 50,
        sms: 50,
        clipboard: 25,
        screenshot: 25,
        ring: 25,
        record: 25,
        ping: 25,
        keepAwake: 25,
        screenOff: 25,
        kdeApp: 25,
        mirror: 100,
        muteCall: 50
    })
    readonly property var orderedActionIds: {
        const saved = Array.from(root.actionOrder ?? []).filter(id => root.actionIds.includes(id))
        const result = []
        for (const id of saved)
            if (!result.includes(id)) result.push(id)
        for (const id of root.actionIds)
            if (!result.includes(id)) result.push(id)
        return result
    }
    readonly property bool hasVisibleActions: root.showQuickActions && root.actionIds.some(id => !(root.hiddenActions ?? []).includes(id))
    readonly property bool hasRightColumn: root.showStatus || root.mediaVisible || root.hasVisibleActions
    readonly property bool anyModuleVisible: root.showMirror || root.hasRightColumn
    readonly property bool forceSingleColumn: !root.showMirror || !root.hasRightColumn
    readonly property bool effectiveVertical: root.verticalLayout || root.forceSingleColumn
    readonly property int panelTargetWidth: Math.round((root.effectiveVertical ? 440 : 640) * ConnectStyle.baseDensity)

    property bool keepAwake: false
    property bool recording: false
    readonly property bool mirrorRunning: mirrorCtrl.running
    property int phoneScreenW: 1080
    property int phoneScreenH: 2400
    property bool incomingCall: false
    property string incomingCallCaller: ""
    property bool mirrorKeyboardOpen: false
    property bool mirrorDetached: false
    readonly property var scrcpyWindow: {
        if (!root.mirrorRunning) return null
        const list = NiriService.windows ?? []
        return list.find(w => {
            const aid = String(w.appId ?? w.app_id ?? "").toLowerCase()
            const ttl = String(w.title ?? "")
            return aid.includes("scrcpy") || ttl === "iNiRConnectMirror" || (root.deviceName.length > 0 && ttl === root.deviceName)
        }) ?? null
    }
    readonly property int scrcpyWindowId: root.scrcpyWindow ? Number(root.scrcpyWindow.id) : -1
    readonly property bool mirrorEmbeddedActive: root.mirrorRunning && root.mirrorInPanel && !root.mirrorDetached

    property bool mediaPlaying: false
    property string mediaTitle: ""
    property string mediaArtist: ""
    property string mediaAlbum: ""
    property string mediaArtUrl: ""
    property string mediaPlayer: ""
    property var mediaPlayers: []
    property int mediaVolume: -1
    property int _lastNonZeroVolume: 50
    property int mediaLength: 0
    property int mediaPosition: 0
    property bool mediaCanSeek: false
    property double _mediaPlayHoldUntil: 0
    property var phoneNotifications: []
    signal mediaSynced()

    readonly property bool isLightTheme: !ConnectStyle.dark
    readonly property string iconInk: Qt.color(ConnectStyle.text).toString()

    Component.onCompleted: iconWriter.syncIcon()
    onIconInkChanged: iconWriter.syncIcon()
    onIsLightThemeChanged: iconWriter.syncIcon()
    onScrcpyWindowIdChanged: mirrorCtrl.onWindowDetected()
    onMirrorFloatingChanged: if (root.mirrorRunning && !root.mirrorEmbeddedActive) mirrorCtrl.applyPlacement()
    onMirrorInPanelChanged: {
        if (root.mirrorRunning) {
            root.mirrorDetached = !root.mirrorInPanel
            mirrorCtrl.applyPlacement()
        }
    }

    Connections {
        target: AppSearch
        function on_StartupClassMapChanged(): void { iconWriter.registerAppEntry() }
    }

    MirrorController {
        id: mirrorCtrl
        state: root
    }

    DeviceActions {
        id: devActions
        state: root
    }

    FileView {
        id: iconWriter
        path: Plugins.path("inirconnect", "icon.svg")
        printErrors: false
        property bool _updatingMap: false
        function registerAppEntry(): void {
            if (iconWriter._updatingMap) return
            const variantFile = Plugins.path("inirconnect", root.isLightTheme ? "assets/icon-light.svg" : "assets/icon-dark.svg")
            const cur = AppSearch._startupClassMap?.["inirconnect"]
            if (cur && cur.icon === variantFile) return
            iconWriter._updatingMap = true
            const nextMap = Object.assign({}, AppSearch._startupClassMap ?? {})
            nextMap["inirconnect"] = {
                id: "",
                name: "iNiRConnect",
                icon: variantFile,
                command: [],
                execute: () => { root.open = !root.open }
            }
            AppSearch._startupClassMap = nextMap
            iconWriter._updatingMap = false
        }
        function syncIcon(): void {
            if (!iconWriter.path || iconWriter.path.length === 0) return
            const c = root.isLightTheme ? "#221F1B" : "#F5F2EB" // literal: adaptive light/dark SVG stroke
            iconWriter.setText(`<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 24 24" fill="none">\n  <rect x="5.5" y="2.5" width="13" height="19" rx="3" stroke="${c}" stroke-width="2"/>\n  <line x1="10" y1="5.5" x2="14" y2="5.5" stroke="${c}" stroke-width="1.8" stroke-linecap="round"/>\n  <circle cx="12" cy="18.3" r="1.15" fill="${c}"/>\n</svg>\n`)
            iconWriter.registerAppEntry()
        }
    }

    FileView {
        id: optionsFile
        path: Directories.pluginFile("inirconnect")
        watchChanges: true
        atomicWrites: false
        onFileChanged: optionsFile.reload()
        onAdapterUpdated: optionsFile.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) optionsFile.writeAdapter() }
        JsonAdapter {
            id: adapter
            property bool windowed: false
            property bool verticalLayout: false
            property bool mediaVisible: true
            property bool pinned: false
            property string preferredDeviceId: ""
            property bool showMirror: true
            property bool showNavButtons: true
            property bool showStatus: true
            property bool showQuickActions: true
            property bool mirrorInPanel: true
            property bool mirrorFloating: true
            property bool audioEnabled: false
            property list<string> hiddenActions: ["mirror", "muteCall"]
            property var actionSizes: ({})
            property list<string> actionOrder: []
            property list<string> hiddenHeaderButtons: []
        }
    }

    property var devices: []
    property var recentFiles: []
    property string selectedDeviceId: adapter.preferredDeviceId
    property string selectedSerial: ""
    property string selectedKdeId: ""
    property string deviceIp: ""
    property string deviceName: "Android Device"
    property string deviceBrand: "android"
    property string connectionType: "none"
    property int batteryLevel: -1
    property bool isCharging: false
    property string networkType: "—"
    property string signalQuality: "Offline"
    property string statusMessage: ""

    property string qrImagePath: "/tmp/inir_adb_qr.png"
    property string qrStatus: "idle"
    property string qrMessage: ""
    property string qrCode: ""
    property string qrService: ""
    property real qrUpdated: 0

    onWirelessOpenChanged: {
        if (root.wirelessOpen)
            devActions.startQrPairing()
        else
            devActions.stopQrPairing()
    }

    readonly property bool connected: root.selectedSerial.length > 0 || root.selectedKdeId.length > 0
    readonly property bool hasAdb: root.selectedSerial.length > 0
    readonly property bool hasKde: root.selectedKdeId.length > 0

    function toggleSheet(sheet: string): void {
        root.devicesOpen = (sheet === "devices") ? !root.devicesOpen : false
        root.shareOpen = (sheet === "share") ? !root.shareOpen : false
        root.notificationsOpen = (sheet === "notifications") ? !root.notificationsOpen : false
        root.wirelessOpen = (sheet === "wireless") ? !root.wirelessOpen : false
        root.customizeOpen = (sheet === "customize") ? !root.customizeOpen : false
    }

    function actionSize(actionId: string): int {
        const raw = Number((adapter.actionSizes ?? ({}))[actionId])
        if ([25, 50, 75, 100].includes(raw)) return raw
        return root.defaultActionSizes[actionId] ?? 50
    }

    function setActionSize(actionId: string, pct: int): void {
        const clamped = [25, 50, 75, 100].includes(pct) ? pct : 50
        const next = Object.assign({}, adapter.actionSizes ?? ({}))
        next[actionId] = clamped
        adapter.actionSizes = next
    }

    function cycleActionSize(actionId: string): void {
        const steps = [25, 50, 75, 100]
        const cur = root.actionSize(actionId)
        root.setActionSize(actionId, steps[(steps.indexOf(cur) + 1) % steps.length])
    }

    function setAllActionSizes(pct: int): void {
        const clamped = [25, 50, 75, 100].includes(pct) ? pct : 50
        const next = {}
        for (const id of root.actionIds)
            next[id] = clamped
        adapter.actionSizes = next
    }

    function moveAction(actionId: string, delta: int): void {
        const list = Array.from(root.orderedActionIds)
        const idx = list.indexOf(actionId)
        const target = idx + delta
        if (idx < 0 || target < 0 || target >= list.length) return
        const item = list.splice(idx, 1)[0]
        list.splice(target, 0, item)
        adapter.actionOrder = list
    }

    function isActionVisible(actionId: string): bool {
        return !(adapter.hiddenActions ?? []).includes(actionId)
    }

    function toggleAction(actionId: string): void {
        const current = Array.from(adapter.hiddenActions ?? [])
        const idx = current.indexOf(actionId)
        if (idx >= 0) current.splice(idx, 1)
        else current.push(actionId)
        adapter.hiddenActions = current
    }

    function isHeaderButtonVisible(btnId: string): bool {
        return !(adapter.hiddenHeaderButtons ?? []).includes(btnId)
    }

    function toggleHeaderButton(btnId: string): void {
        const current = Array.from(adapter.hiddenHeaderButtons ?? [])
        const idx = current.indexOf(btnId)
        if (idx >= 0) current.splice(idx, 1)
        else current.push(btnId)
        adapter.hiddenHeaderButtons = current
    }

    function resetCustomization(): void {
        adapter.showMirror = true
        adapter.showNavButtons = true
        adapter.showStatus = true
        adapter.mediaVisible = true
        adapter.showQuickActions = true
        adapter.mirrorInPanel = true
        adapter.mirrorFloating = true
        adapter.windowed = false
        adapter.hiddenActions = ["mirror", "muteCall"]
        adapter.actionSizes = ({})
        adapter.actionOrder = []
        adapter.hiddenHeaderButtons = []
    }

    function detectBrand(modelStr: string): string {
        const lower = modelStr.toLowerCase()
        if (lower.includes("xiaomi") || lower.includes("redmi") || lower.includes("poco") || lower.startsWith("2"))
            return "xiaomi"
        if (lower.includes("pixel") || lower.includes("google"))
            return "google"
        if (lower.includes("moto") || lower.includes("motorola"))
            return "motorola"
        if (lower.includes("oppo") || lower.includes("cph") || lower.includes("realme") || lower.includes("oneplus"))
            return "oppo"
        return "android"
    }

    function applySelectedDevice(): void {
        const onlineList = root.devices.filter(d => d.online)
        let chosen = root.devices.find(d => d.id === root.selectedDeviceId && d.online)
            ?? onlineList[0]
            ?? root.devices.find(d => d.id === root.selectedDeviceId)
            ?? null

        if (!chosen) {
            root.selectedSerial = ""
            root.selectedKdeId = ""
            root.deviceIp = ""
            root.connectionType = "none"
            root.batteryLevel = -1
            root.networkType = "—"
            root.signalQuality = "Offline"
            root.mediaPlaying = false
            root.mediaTitle = ""
            root.mediaArtist = ""
            root.mediaAlbum = ""
            root.mediaArtUrl = ""
            root.mediaPlayer = ""
            root.mediaPlayers = []
            root.mediaVolume = -1
            root.mediaLength = 0
            root.mediaPosition = 0
            root.mediaCanSeek = false
            root.incomingCall = false
            root.incomingCallCaller = ""
            root.phoneNotifications = []
            root.mediaSynced()
            return
        }

        root.selectedDeviceId = chosen.id
        root.selectedSerial = chosen.online ? (chosen.serial ?? "") : ""
        root.selectedKdeId = chosen.online ? (chosen.kdeId ?? "") : ""
        root.deviceIp = chosen.ip ?? ""
        root.deviceName = chosen.name || chosen.serial || "Android"
        root.deviceBrand = root.detectBrand(root.deviceName)
        if (root.selectedSerial.length > 0)
            root.connectionType = root.selectedSerial.includes(":") ? "wireless" : "adb"
        else if (root.selectedKdeId.length > 0)
            root.connectionType = "kdeconnect"
        else
            root.connectionType = "none"
        root.batteryLevel = chosen.batteryLevel ?? -1
        root.isCharging = Boolean(chosen.isCharging)
        root.networkType = chosen.networkType || "Wi-Fi"
        root.signalQuality = chosen.online ? (chosen.signalQuality || "Good") : "Offline"
        if ((chosen.screenWidth ?? 0) > 0 && (chosen.screenHeight ?? 0) > 0) {
            root.phoneScreenW = chosen.screenWidth
            root.phoneScreenH = chosen.screenHeight
        }
        root.incomingCall = Boolean(chosen.incomingCall)
        root.incomingCallCaller = chosen.incomingCallCaller ?? ""
        if (Date.now() >= root._mediaPlayHoldUntil)
            root.mediaPlaying = Boolean(chosen.mediaPlaying)
        root.mediaTitle = chosen.mediaTitle ?? ""
        root.mediaArtist = chosen.mediaArtist ?? ""
        root.mediaAlbum = chosen.mediaAlbum ?? ""
        root.mediaArtUrl = chosen.mediaArtUrl ?? ""
        root.mediaPlayer = chosen.mediaPlayer ?? ""
        root.mediaPlayers = chosen.mediaPlayers ?? []
        const vol = chosen.mediaVolume ?? -1
        root.mediaVolume = vol
        if (vol > 0) root._lastNonZeroVolume = vol
        root.mediaLength = Math.max(0, chosen.mediaLength ?? 0)
        root.mediaPosition = Math.max(0, chosen.mediaPosition ?? 0)
        root.mediaCanSeek = Boolean(chosen.mediaCanSeek)
        root.phoneNotifications = chosen.notifications ?? []
        root.mediaSynced()
    }

    function selectDevice(id: string): void {
        root.selectedDeviceId = id
        adapter.preferredDeviceId = id
        root.applySelectedDevice()
        root.devicesOpen = false
    }

    function rescanNetwork(): void {
        Quickshell.execDetached(["sh", "-c", "kdeconnect-cli --refresh >/dev/null 2>&1 || true"])
        Qt.callLater(root.refresh)
    }

    function refresh(): void {
        if (!adbProbeProc.running)
            adbProbeProc.running = true
    }

    function pausePollingForMirror(): void {
        pollTimer.stop()
        if (adbProbeProc.running) adbProbeProc.running = false
    }

    function resumePolling(): void {
        if (root.open) pollTimer.start()
    }

    onOpenChanged: {
        if (root.open) {
            root.refresh()
            pollTimer.start()
        } else {
            pollTimer.stop()
            root.wirelessOpen = false
            root.devicesOpen = false
            root.shareOpen = false
            root.notificationsOpen = false
            root.customizeOpen = false
            root.mirrorKeyboardOpen = false
            root.moreOpen = false
            if (root.mirrorEmbeddedActive)
                mirrorCtrl.stop()
        }
    }

    Timer {
        id: pollTimer
        interval: root.mirrorRunning ? 4500 : 2500
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: adbProbeProc
        command: ["python3", Plugins.path("inirconnect", "scripts/probe.py")]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim()
                if (!line.startsWith("JSON|")) return
                try {
                    const parsed = JSON.parse(line.slice(5))
                    root.devices = parsed.devices ?? []
                    root.recentFiles = parsed.recent ?? []
                    root.applySelectedDevice()
                } catch (e) {}
            }
        }
    }

    function requireAdbOrGuide(featureName: string): bool {
        if (root.selectedSerial.length > 0)
            return true
        root.toggleSheet("wireless")
        root.wirelessOpen = true
        const ipHint = root.deviceIp.length > 0 ? `${root.deviceIp}:puerto` : "IP:puerto"
        root.statusMessage = `${featureName} requiere Depuración inalámbrica (ADB). Actívala en Opciones de desarrollador y conecta en ${ipHint}.`
        Quickshell.execDetached([
            "notify-send", "-a", "AndroidConnect",
            featureName,
            `Activa Depuración inalámbrica (ADB) en tu teléfono y conecta en ${ipHint}`
        ])
        return false
    }

    // Facade delegates
    function openScrcpyWindow(): void { mirrorCtrl.openOrToggle() }
    function turnScreenOff(): void { mirrorCtrl.turnScreenOff() }
    function popOutMirror(): void { mirrorCtrl.popOut() }
    function embedMirror(): void { mirrorCtrl.embed() }
    function stopMirror(): void { mirrorCtrl.stop() }
    function sendTap(normX: real, normY: real): void { mirrorCtrl.sendTap(normX, normY) }
    function sendSwipe(nx1: real, ny1: real, nx2: real, ny2: real, durationMs: int): void { mirrorCtrl.sendSwipe(nx1, ny1, nx2, ny2, durationMs) }
    function sendScroll(normX: real, normY: real, deltaY: real): void { mirrorCtrl.sendScroll(normX, normY, deltaY) }

    function runAdb(args: var): void { devActions.runAdb(args) }
    function wakeAndUnlock(): void { devActions.wakeAndUnlock() }
    function sendKeyEvent(key: string): void { devActions.sendKeyEvent(key) }
    function takeScreenshot(): void { devActions.takeScreenshot() }
    function toggleRecording(): void { devActions.toggleRecording() }
    function toggleKeepAwake(): void { devActions.toggleKeepAwake() }
    function findPhone(): void { devActions.findPhone() }
    function browseFiles(): void { devActions.browseFiles() }
    function shareFile(): void { root.toggleSheet("share") }
    function shareFileDialog(): void { devActions.shareFileDialog() }
    function sendFilePath(filePath: string): void { devActions.sendFilePath(filePath) }
    function sendTextOrPath(val: string): void { devActions.sendTextOrPath(val) }
    function pingDevice(customMsg: string): void { devActions.pingDevice(customMsg) }
    function dismissNotification(publicId: string): void { devActions.dismissNotification(publicId) }
    function replyNotification(publicId: string, replyId: string, message: string): void { devActions.replyNotification(publicId, replyId, message) }
    function openSmsApp(): void { devActions.openSmsApp() }
    function sendRemoteText(text: string, submitEnter: bool): void { devActions.sendRemoteText(text, submitEnter) }
    function sendRemoteBackspace(): void { devActions.sendRemoteBackspace() }
    function muteIncomingCall(): void { devActions.muteIncomingCall() }
    function endIncomingCall(): void { devActions.endIncomingCall() }
    function openKdeConnectApp(): void { devActions.openKdeConnectApp() }
    function sendClipboard(): void { devActions.sendClipboard() }
    function mediaAction(cmd: string): void { devActions.mediaAction(cmd) }
    function setMediaVolume(pct: int): void { devActions.setMediaVolume(pct) }
    function toggleMediaMute(): void { devActions.toggleMediaMute() }
    function seekMedia(ms: int): void { devActions.seekMedia(ms) }
    function seekMediaBy(deltaMs: int): void { devActions.seekMedia(root.mediaPosition + deltaMs) }
    function selectMediaPlayer(playerName: string): void { devActions.selectMediaPlayer(playerName) }
    function cycleMediaPlayer(): void {
        const list = root.mediaPlayers ?? []
        if (list.length < 2) return
        const idx = list.indexOf(root.mediaPlayer)
        devActions.selectMediaPlayer(list[(idx + 1) % list.length])
    }
    function startQrPairing(): void { devActions.startQrPairing() }
    function stopQrPairing(): void { devActions.stopQrPairing() }
    function pairAndConnect(ip: string, pairPort: string, code: string, connectPort: string): void { devActions.pairAndConnect(ip, pairPort, code, connectPort) }
    function enableUsbTcpip(): void { devActions.enableUsbTcpip() }
    function pairWireless(hostPort: string, code: string): void { devActions.pairWireless(hostPort, code) }
    function connectWireless(hostPort: string): void { devActions.connectWireless(hostPort) }
}
