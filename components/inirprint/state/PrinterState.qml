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
    property alias pinned: adapter.pinned
    property alias ippHost: adapter.ippHost
    property alias ippPort: adapter.ippPort
    property alias preferredPrinter: adapter.preferredPrinter
    property alias filterJobsByPrinter: adapter.filterJobsByPrinter
    property alias recentFiles: adapter.recentFiles
    property alias optionScope: adapter.optionScope
    property alias autoOpenScan: adapter.autoOpenScan
    property alias autoWatchDevices: adapter.autoWatchDevices
    property alias desktopNotifications: adapter.desktopNotifications
    property alias scanOcr: adapter.scanOcr
    property alias scanOcrLang: adapter.scanOcrLang
    property alias scanCompactPdf: adapter.scanCompactPdf
    property alias barIndicatorEnabled: adapter.barIndicatorEnabled
    property alias barIndicatorAutoHide: adapter.barIndicatorAutoHide
    property alias barIndicatorPosition: adapter.barIndicatorPosition
    property alias panelPosition: adapter.panelPosition
    property alias savedPresetsJson: adapter.savedPresetsJson

    // Active dashboard page: "overview", "queue", "print", "options", "scan", "admin", "connect"
    property string activePage: "overview"

    // Queue tab: "active" or "completed"
    property string jobTab: "active"

    // Live CUPS / IPP state
    property bool loading: false
    property bool busyAction: false
    property bool scanningNow: false
    property bool previewingScan: false
    property string scanPreviewPath: ""
    property bool loadingScannerCaps: false
    property var scannerCaps: null
    property string selectedScannerDevice: ""
    property string scanError: ""
    property string lastScanPath: ""
    property var batchScanPages: []
    property string errorMessage: ""
    property string toastMessage: ""
    property bool toastIsError: false

    property var health: ({
        cupsRunning: false,
        cupsPkHelper: false,
        avahiAvailable: false,
        scanimageAvailable: false,
        scannerApp: "",
        scansDir: "",
        usbInkTool: "",
        ocrAvailable: false,
        ocrLangs: [],
        pdfCompressAvailable: false,
        notifyAvailable: false,
        distroFamily: "debian",
        distroPretty: "Linux",
        optionalHints: ({}),
        wlPasteAvailable: false,
        lpAvailable: false,
        lpmoveAvailable: false,
        host: "localhost",
        port: 631
    })
    property string defaultPrinter: ""
    property var printers: []
    property var classes: []
    property var activeJobs: []
    property var completedJobs: []

    property string selectedPrinterName: ""
    readonly property var selectedPrinter: {
        const list = root.printers ?? []
        if (list.length === 0) return null
        if (root.selectedPrinterName.length > 0) {
            const match = list.find(p => p.name === root.selectedPrinterName)
            if (match) return match
        }
        return list.find(p => p.isDefault) ?? list[0]
    }
    readonly property bool selectedPrinterReady: root.selectedPrinter !== null
        && root.selectedPrinter.connected !== false
        && root.selectedPrinter.state !== "stopped"
        && Boolean(root.selectedPrinter.acceptingJobs)
    readonly property int activeJobCount: (root.activeJobs ?? []).length
    readonly property int completedJobCount: (root.completedJobs ?? []).length

    // Per-printer PPD options (auto-synced for quick defaults bar + OptionsSheet)
    property bool optionsLoading: false
    property var printerOptions: []
    property string optionsForPrinter: ""

    readonly property var paperOption: (root.printerOptions ?? []).find(o => o.key === "PageSize" || o.key === "media") ?? null
    readonly property var colorOption: (root.printerOptions ?? []).find(o => o.key === "Ink" || o.key === "ColorModel" || o.key === "print-color-mode" || o.key === "BRMonoColor" || o.key === "CNGrayscale" || o.key === "ColorMode") ?? null
    readonly property var qualityOption: (root.printerOptions ?? []).find(o => o.key === "MediaType" || o.key === "PrintQuality" || o.key === "print-quality" || o.key === "OutputMode" || o.key === "BRMediaType" || o.key === "Resolution" || o.key === "BRResolution") ?? null
    readonly property var duplexOption: (root.printerOptions ?? []).find(o => o.key === "Duplex" || o.key === "sides" || o.key === "BRDuplex" || o.key === "KMDuplex") ?? null

    // Discovery, drivers, scanners, CUPS server settings & logs
    property bool discovering: false
    property var discoveredDevices: []
    property bool driversLoading: false
    property var availableDrivers: []
    property bool advisingDriver: false
    property var driverAdvice: null
    property bool testingHost: false
    property var hostTestResult: null
    property bool scanningDevices: false
    property var scanners: []
    property bool logsLoading: false
    property var cupsLogs: []
    property bool serverSettingsLoading: false
    property var serverSettings: ({
        sharePrinters: false,
        remoteAdmin: false,
        remoteAny: false,
        userCancelAny: false,
        debugLogging: false,
        webInterface: true,
        defaultShared: false
    })

    readonly property int panelTargetWidth: Math.round(880 * PrinterStyle.baseDensity)
    readonly property string backendScript: Plugins.path("inirprint", "scripts/cups_backend.py")

    FileView {
        id: optionsFile
        path: Directories.pluginFile("inirprint")
        watchChanges: true
        atomicWrites: false
        onFileChanged: optionsFile.reload()
        onAdapterUpdated: optionsFile.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) optionsFile.writeAdapter() }
        JsonAdapter {
            id: adapter
            property bool windowed: false
            property bool pinned: false
            property string ippHost: ""
            property int ippPort: 631
            property string preferredPrinter: ""
            property bool filterJobsByPrinter: false
            property string optionScope: "user"
            property bool autoOpenScan: true
            property bool autoWatchDevices: true
            property bool desktopNotifications: true
            property bool scanOcr: false
            property string scanOcrLang: "eng"
            property bool scanCompactPdf: false
            property bool barIndicatorEnabled: false
            property bool barIndicatorAutoHide: false
            property string barIndicatorPosition: "top-right"
            property string panelPosition: "auto"
            property string savedPresetsJson: "[]"
            property list<string> recentFiles: []
        }
    }

    PrinterActions {
        id: actions
        store: root
    }

    ScannerActions {
        id: scannerActions
        store: root
    }

    Timer {
        id: toastTimer
        interval: 3800
        repeat: false
        onTriggered: {
            root.toastMessage = ""
            root.toastIsError = false
        }
    }

    Timer {
        id: pollTimer
        interval: root.activeJobCount > 0 ? 3000 : (root.open ? 10000 : 15000)
        repeat: true
        running: root.open || root.barIndicatorEnabled
        onTriggered: root.refresh()
    }

    onBarIndicatorEnabledChanged: {
        if (root.barIndicatorEnabled && !root.open) root.refresh()
    }

    onOpenChanged: {
        if (root.open) {
            actions.resetNotificationBaseline()
            root.refresh()
        }
    }

    function sendDesktopNotification(title: string, body: string, urgency: string): void {
        if (!root.desktopNotifications || !Boolean(root.health?.notifyAvailable)) return
        const u = (urgency === "critical" || urgency === "low") ? urgency : "normal"
        Quickshell.execDetached(["notify-send", "-a", "iNiRPrint", "-i", "printer", "-u", u, title, body])
    }

    function alertIcon(code: string): string {
        if (code === "paper_empty" || code === "paper_low" || code === "paper_jam") return "description"
        if (code === "ink_empty" || code === "ink_low" || code === "waste_full") return "water_drop"
        if (code === "offline") return "wifi_off"
        if (code === "tray_full") return "inbox"
        if (code === "driver_error") return "build"
        if (code === "paused") return "pause_circle"
        return "warning"
    }

    function alertShortLabel(alert: var): string {
        const c = String(alert?.code ?? "")
        if (c === "paper_empty") return Translation.tr("Out of paper")
        if (c === "paper_low") return Translation.tr("Low paper")
        if (c === "paper_jam") return Translation.tr("Paper jam")
        if (c === "ink_empty") return Translation.tr("Ink empty")
        if (c === "ink_low") return Translation.tr("Low ink")
        if (c === "waste_full") return Translation.tr("Waste ink full")
        if (c === "door_open") return Translation.tr("Cover open")
        if (c === "tray_full") return Translation.tr("Tray full")
        if (c === "offline") return Translation.tr("Disconnected")
        if (c === "driver_error") return Translation.tr("Driver error")
        if (c === "paused") return Translation.tr("Paused")
        return Translation.tr("Printer alert")
    }

    function alertText(alert: var): string {
        const c = String(alert?.code ?? "")
        const d = String(alert?.detail ?? "")
        if (c === "paper_empty") return Translation.tr("Out of paper — load paper in the input tray")
        if (c === "paper_low") return Translation.tr("Paper tray is running low")
        if (c === "paper_jam") return Translation.tr("Paper jam detected — clear the paper path")
        if (c === "ink_empty") return d.length > 0 ? Translation.tr("Ink / toner empty: %1").arg(d) : Translation.tr("Ink or toner cartridge is empty")
        if (c === "ink_low") return d.length > 0 ? Translation.tr("Low ink / toner: %1").arg(d) : Translation.tr("Ink or toner is running low")
        if (c === "waste_full") return Translation.tr("Waste ink pad or toner container is full")
        if (c === "door_open") return Translation.tr("Printer cover or door is open")
        if (c === "tray_full") return Translation.tr("Output tray is full")
        if (c === "offline") return Translation.tr("Printer is disconnected or turned off — reconnect via USB or network")
        if (c === "driver_error") return Translation.tr("CUPS driver or filter error")
        if (c === "paused") return d.length > 0 ? d : Translation.tr("Printer is paused")
        return d.length > 0 ? d : Translation.tr("Printer needs attention")
    }

    onSelectedPrinterNameChanged: {
        if (root.open && root.selectedPrinterName.length > 0 && root.optionsForPrinter !== root.selectedPrinterName) {
            root.loadOptions(root.selectedPrinterName)
        }
    }

    readonly property var customPresets: {
        try {
            const parsed = JSON.parse(root.savedPresetsJson || "[]")
            return Array.isArray(parsed) ? parsed : []
        } catch (e) {
            return []
        }
    }

    function savePrintPreset(preset: var): void {
        const list = Array.from(root.customPresets).filter(p => p.name !== preset.name)
        list.push(preset)
        root.savedPresetsJson = JSON.stringify(list.slice(-8))
        root.showToast(Translation.tr("Preset saved: %1").arg(String(preset.name)), false)
    }

    function deletePrintPreset(presetId: string): void {
        const list = Array.from(root.customPresets).filter(p => String(p.id) !== presetId)
        root.savedPresetsJson = JSON.stringify(list)
    }

    function showToast(msg: string, isErr: bool): void {
        root.toastMessage = msg
        root.toastIsError = isErr
        toastTimer.restart()
    }

    function recordRecentFile(filePath: string): void {
        const clean = String(filePath || "").trim()
        if (clean.length === 0) return
        const next = [clean]
        for (const f of Array.from(root.recentFiles ?? [])) {
            if (f !== clean && next.length < 5) next.push(f)
        }
        root.recentFiles = next
    }

    function setPage(name: string): void {
        const aliasMap = ({
            add: "connect",
            printFile: "print",
            edit: "admin",
            server: "admin"
        })
        const validPages = ["overview", "queue", "print", "options", "scan", "admin", "connect"]
        const mapped = aliasMap[name] ?? name
        const page = validPages.indexOf(mapped) >= 0 ? mapped : "overview"
        root.activePage = page
        if (page === "options" && root.selectedPrinter) {
            root.loadOptions(root.selectedPrinter.name)
        } else if (page === "connect") {
            root.discoverDevices()
            if ((root.availableDrivers ?? []).length === 0) root.searchDrivers("")
        } else if (page === "scan") {
            if ((root.scanners ?? []).length === 0) root.detectScanners()
        } else if (page === "admin") {
            root.loadServerSettings()
            root.loadCupsLogs()
        }
    }

    function toggleSheet(name: string): void {
        root.setPage(name)
    }

    function selectPrinter(name: string): void {
        root.selectedPrinterName = name
        root.preferredPrinter = name
        root.loadOptions(name)
    }

    function cycleOption(opt: var): void {
        if (!opt || !root.selectedPrinter) return
        const vals = opt.values ?? []
        if (vals.length < 2) return
        const idx = vals.indexOf(opt.current)
        const next = vals[(idx + 1) % vals.length]
        root.setPrinterOption(root.selectedPrinter.name, String(opt.key), String(next))
    }

    function baseArgs(): var {
        const cmd = ["python3", root.backendScript]
        if (root.ippHost.trim().length > 0) cmd.push("--host", root.ippHost.trim())
        if (root.ippPort > 0 && root.ippPort !== 631) cmd.push("--port", String(root.ippPort))
        return cmd
    }

    // Delegates to PrinterActions
    function refresh(): void { actions.runProbe() }
    function loadOptions(printerName: string): void { actions.loadOptions(printerName) }
    function setPrinterOption(printerName: string, key: string, val: string): void { actions.setPrinterOption(printerName, key, val, root.optionScope) }
    function resetPrinterOptions(printerName: string): void { actions.runAction("reset-options", [printerName], Translation.tr("User print defaults reset")) }
    function discoverDevices(): void { actions.discoverDevices() }
    function searchDrivers(query: string): void { actions.searchDrivers(query) }
    function adviseDriver(modelText: string, uri: string): void { actions.adviseDriver(modelText, uri) }
    function testNetworkHost(target: string): void { actions.testNetworkHost(target) }
    function setPrinterDriver(name: string, uri: string, ppd: string, info: string, loc: string): void { actions.runAction("set-driver", [name, uri, ppd, info, loc], Translation.tr("Printer driver updated")) }
    function copyText(text: string): void {
        if (!text || text.length === 0) return
        Quickshell.execDetached(["wl-copy", text])
        root.showToast(Translation.tr("Copied to clipboard"), false)
    }
    function openUrl(url: string): void {
        if (url && url.length > 0) Quickshell.execDetached(["xdg-open", url])
    }
    function pickPpdFile(callback: var): void { actions.pickPpdFile(callback) }
    function setPrinterEnabled(name: string, enabled: bool): void { actions.runAction(enabled ? "enable" : "disable", [name], enabled ? Translation.tr("Printer resumed") : Translation.tr("Printer paused")) }
    function setAcceptJobs(name: string, accept: bool): void { actions.runAction(accept ? "accept" : "reject", [name], accept ? Translation.tr("Accepting jobs") : Translation.tr("Rejecting jobs")) }
    function setDefaultPrinter(name: string): void { actions.runAction("default", [name], Translation.tr("Default printer updated")) }
    function setShared(name: string, shared: bool): void { actions.runAction("share", [name, shared ? "true" : "false"], shared ? Translation.tr("Printer sharing enabled") : Translation.tr("Printer sharing disabled")) }
    function renamePrinter(oldName: string, newName: string): void { actions.renamePrinter(oldName, newName) }
    function setPrinterDevice(name: string, uri: string): void { actions.runAction("set-device", [name, uri], Translation.tr("Device URI updated")) }
    function setPrinterMeta(name: string, info: string, loc: string, policy: string): void { actions.setPrinterMeta(name, info, loc, policy) }
    function setPrinterBanners(name: string, startSheet: string, endSheet: string): void { actions.runAction("set-banners", [name, startSheet, endSheet], Translation.tr("Banner sheets updated")) }
    function setPrinterUsers(name: string, mode: string, usersCsv: string): void { actions.runAction("set-users", [name, mode, usersCsv], Translation.tr("Access policy updated")) }
    function deletePrinter(name: string): void { actions.runAction("delete", [name], Translation.tr("Printer removed")) }
    function addPrinter(name: string, uri: string, ppd: string, info: string, loc: string, autoTest: bool): void { actions.addPrinter(name, uri, ppd, info, loc, autoTest) }
    function printTestPage(name: string): void { actions.runAction("test-page", [name], Translation.tr("iNiR test PDF sent to printer")) }
    function previewTestPdf(): void { actions.previewTestPdf(root.selectedPrinter ? root.selectedPrinter.name : "") }
    function printNozzleCheck(name: string): void { actions.runAction("nozzle-check", [name], Translation.tr("Nozzle & color check sent")) }
    function checkInkLevels(name: string): void { actions.runAction("check-ink", [name], Translation.tr("Ink & supply status refreshed")) }
    function cleanPrintHead(name: string): void { actions.runAction("head-clean", [name], Translation.tr("Printhead cleaning started")) }
    function alignPrintHead(name: string): void { actions.runAction("head-align", [name], Translation.tr("Printhead alignment started")) }
    function printClipboard(name: string): void { actions.runAction("print-clipboard", [name], Translation.tr("Clipboard sent to printer")) }
    function printFile(name: string, filePath: string, copies: int, pages: string, extraOptions: var): void { actions.printFile(name, filePath, copies, pages, extraOptions) }
    function printFiles(name: string, filePaths: var, copies: int, pages: string, extraOptions: var): void { actions.printFiles(name, filePaths, copies, pages, extraOptions) }
    function cancelJob(jobId: int): void { actions.runAction("job-cancel", [String(jobId)], Translation.tr("Job canceled")) }
    function holdJob(jobId: int): void { actions.runAction("job-hold", [String(jobId)], Translation.tr("Job held")) }
    function releaseJob(jobId: int): void { actions.runAction("job-release", [String(jobId)], Translation.tr("Job resumed")) }
    function restartJob(jobId: int): void { actions.runAction("job-restart", [String(jobId)], Translation.tr("Job restarted")) }
    function moveJob(jobId: int, destPrinter: string): void { actions.runAction("job-move", [String(jobId), destPrinter], Translation.tr("Job moved to %1").arg(destPrinter)) }
    function purgeJobs(name: string): void { actions.runAction("purge", [name], Translation.tr("Print queue cleared")) }
    function loadServerSettings(): void { actions.loadServerSettings() }
    function saveServerSetting(key: string, val: string): void { actions.saveServerSetting(key, val) }
    function openCupsWeb(): void {
        const h = root.ippHost.trim().length > 0 ? root.ippHost.trim() : "localhost"
        const p = root.ippPort > 0 ? root.ippPort : 631
        Quickshell.execDetached(["xdg-open", `http://${h}:${p}/printers/`])
    }
    function openCupsAdmin(): void {
        const h = root.ippHost.trim().length > 0 ? root.ippHost.trim() : "localhost"
        const p = root.ippPort > 0 ? root.ippPort : 631
        Quickshell.execDetached(["xdg-open", `http://${h}:${p}/admin`])
    }
    function openScannerApp(): void {
        const app = String(root.health?.scannerApp ?? "")
        if (app.length > 0) {
            Quickshell.execDetached([app])
            root.showToast(Translation.tr("Opening scanner app"), false)
        } else {
            root.showToast(Translation.tr("No scanner app found (install simple-scan)"), true)
        }
    }
    function openPath(p: string): void {
        if (p && p.length > 0) Quickshell.execDetached(["xdg-open", p])
    }
    function detectScanners(): void { scannerActions.detectScanners() }
    function cancelScan(): void { scannerActions.cancelScan() }
    function loadScannerCaps(dev: string): void { scannerActions.loadScannerCaps(dev) }
    function runScanPreview(mode: string, brightness: int, contrast: int, dev: string): void { scannerActions.runScanPreview(mode, brightness, contrast, dev) }
    function clearScanPreview(): void { root.scanPreviewPath = "" }
    function runQuickScan(dpi: string, mode: string, fmt: string, paper: string, source: string, dev: string, brightness: int, contrast: int): void {
        scannerActions.runQuickScan(dpi, mode, fmt, paper, source, dev, brightness, contrast, root.scanOcr, root.scanOcrLang, root.scanCompactPdf)
    }
    function scanAddPage(dpi: string, mode: string, paper: string, source: string, dev: string, brightness: int, contrast: int): void {
        scannerActions.scanAddPage(dpi, mode, paper, source, dev, brightness, contrast)
    }
    function saveBatchPdf(paper: string): void {
        scannerActions.saveBatchPdf(paper, root.scanOcr, root.scanOcrLang, root.scanCompactPdf)
    }
    function clearBatchPages(): void { root.batchScanPages = [] }
    function classAddPrinter(className: string, printerName: string): void { actions.runAction("class-add", [className, printerName], Translation.tr("Added %1 to pool %2").arg(printerName).arg(className)) }
    function classRemovePrinter(className: string, printerName: string): void { actions.runAction("class-remove", [className, printerName], Translation.tr("Removed %1 from pool %2").arg(printerName).arg(className)) }
    function classDelete(className: string): void { actions.runAction("class-delete", [className], Translation.tr("Printer pool removed")) }
    function loadCupsLogs(): void { actions.loadCupsLogs() }
    function pickFileForPrint(callback: var): void { actions.pickFileForPrint(callback) }
}
