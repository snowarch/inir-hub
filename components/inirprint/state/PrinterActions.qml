pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

QtObject {
    id: ctrl

    required property var store
    property string pendingToast: ""
    property bool closeSheetOnOk: false
    property bool refreshServerOnOk: false
    property var filePickerCallback: null
    property bool _hasBaseline: false
    property var _prevActiveJobs: ({})
    property var _prevPrinterStates: ({})
    property var _prevAlerts: ({})

    function resetNotificationBaseline(): void {
        ctrl._hasBaseline = false
        ctrl._prevActiveJobs = ({})
        ctrl._prevPrinterStates = ({})
        ctrl._prevAlerts = ({})
    }

    function checkTransitions(printers: var, activeJobs: var, completedJobs: var): void {
        const nextJobs = ({})
        for (const j of (activeJobs ?? [])) nextJobs[String(j.id)] = { title: String(j.name || j.title || ("#" + j.id)), printer: String(j.printer || ""), state: String(j.state || "") }
        const nextPrinters = ({})
        const nextAlerts = ({})
        for (const p of (printers ?? [])) {
            const pname = String(p.name)
            nextPrinters[pname] = { state: String(p.state || ""), msg: String(p.stateMessage || "") }
            for (const a of (p.alerts ?? [])) {
                const key = `${pname}:${a.code}`
                nextAlerts[key] = { printer: String(p.info || pname), alert: a }
            }
        }

        if (ctrl._hasBaseline && (ctrl.store.open || ctrl.store.barIndicatorEnabled)) {
            const compMap = ({})
            for (const c of (completedJobs ?? [])) compMap[String(c.id)] = c
            for (const jid in ctrl._prevActiveJobs) {
                if (nextJobs[jid]) continue
                const prev = ctrl._prevActiveJobs[jid]
                const done = compMap[jid]
                if (!done || done.state === "completed") {
                    ctrl.store.sendDesktopNotification(Translation.tr("Print job completed"), `${prev.title} (${prev.printer})`, "normal")
                } else if (done.state === "aborted" || done.state === "stopped") {
                    ctrl.store.sendDesktopNotification(Translation.tr("Print job failed"), `${prev.title} (${prev.printer})`, "critical")
                }
            }
            for (const akey in nextAlerts) {
                if (ctrl._prevAlerts[akey]) continue
                const entry = nextAlerts[akey]
                const a = entry.alert
                const urg = a.severity === "critical" ? "critical" : "normal"
                ctrl.store.sendDesktopNotification(
                    `${entry.printer}: ${ctrl.store.alertShortLabel(a)}`,
                    ctrl.store.alertText(a),
                    urg
                )
            }
        }
        ctrl._prevActiveJobs = nextJobs
        ctrl._prevPrinterStates = nextPrinters
        ctrl._prevAlerts = nextAlerts
        ctrl._hasBaseline = true
    }

    property var probeProc: Process {
        id: probeProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.loading = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.health = data.health ?? ctrl.store.health
                    if (!data.ok) {
                        ctrl.store.errorMessage = String(data.error ?? Translation.tr("CUPS service unavailable"))
                        ctrl.store.printers = []
                        ctrl.store.activeJobs = []
                        ctrl.store.completedJobs = []
                        return
                    }
                    ctrl.store.errorMessage = ""
                    ctrl.store.defaultPrinter = String(data.defaultPrinter ?? "")
                    ctrl.store.printers = data.printers ?? []
                    ctrl.store.classes = data.classes ?? []
                    ctrl.store.activeJobs = data.activeJobs ?? []
                    ctrl.store.completedJobs = data.completedJobs ?? []
                    ctrl.checkTransitions(ctrl.store.printers, ctrl.store.activeJobs, ctrl.store.completedJobs)

                    const list = ctrl.store.printers
                    if (list.length > 0) {
                        const cur = ctrl.store.selectedPrinterName || ctrl.store.preferredPrinter
                        const chosen = (cur && list.some(p => p.name === cur))
                            ? cur
                            : (list.find(p => p.isDefault) ?? list[0]).name
                        ctrl.store.selectedPrinterName = chosen
                        if (ctrl.store.optionsForPrinter !== chosen && !optionsProc.running)
                            ctrl.loadOptions(chosen)
                    } else {
                        ctrl.store.selectedPrinterName = ""
                        ctrl.store.printerOptions = []
                    }
                } catch (e) {
                    ctrl.store.errorMessage = Translation.tr("Failed to parse CUPS response")
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.loading = false }
    }

    property var optionsProc: Process {
        id: optionsProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.optionsLoading = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok) {
                        ctrl.store.optionsForPrinter = String(data.printer ?? "")
                        ctrl.store.printerOptions = data.options ?? []
                    } else {
                        ctrl.store.printerOptions = []
                    }
                } catch (e) {
                    ctrl.store.printerOptions = []
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.optionsLoading = false }
    }

    property var discoverProc: Process {
        id: discoverProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.discovering = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.discoveredDevices = data.devices ?? []
                } catch (e) {
                    ctrl.store.discoveredDevices = []
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.discovering = false }
    }

    property var driversProc: Process {
        id: driversProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.driversLoading = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.availableDrivers = data.drivers ?? []
                } catch (e) {
                    ctrl.store.availableDrivers = []
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.driversLoading = false }
    }

    property var actionProc: Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.busyAction = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok) {
                        if (data.newName) {
                            ctrl.store.selectedPrinterName = String(data.newName)
                            ctrl.store.preferredPrinter = String(data.newName)
                        }
                        if (data.addedName) {
                            ctrl.store.selectedPrinterName = String(data.addedName)
                            ctrl.store.preferredPrinter = String(data.addedName)
                            ctrl.store.driverAdvice = null
                            ctrl.store.hostTestResult = null
                        }
                        if (data.autoTested) {
                            ctrl.store.showToast(Translation.tr("Printer connected and iNiR test PDF sent"), false)
                        } else if (ctrl.pendingToast.length > 0) {
                            ctrl.store.showToast(ctrl.pendingToast, false)
                        }
                        if (ctrl.closeSheetOnOk) {
                            ctrl.closeSheetOnOk = false
                            ctrl.store.activePage = "overview"
                        }
                        if (ctrl.refreshServerOnOk) {
                            ctrl.refreshServerOnOk = false
                            ctrl.loadServerSettings()
                        }
                        ctrl.runProbe()
                        if (ctrl.store.selectedPrinter)
                            ctrl.loadOptions(ctrl.store.selectedPrinter.name)
                    } else {
                        ctrl.closeSheetOnOk = false
                        ctrl.refreshServerOnOk = false
                        ctrl.store.showToast(String(data.error || data.message || Translation.tr("Action failed")), true)
                    }
                } catch (e) {
                    ctrl.closeSheetOnOk = false
                    ctrl.refreshServerOnOk = false
                    ctrl.store.showToast(Translation.tr("Action failed"), true)
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.busyAction = false }
    }

    property var serverSettingsProc: Process {
        id: serverSettingsProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.serverSettingsLoading = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.settings) ctrl.store.serverSettings = data.settings
                } catch (e) {}
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.serverSettingsLoading = false }
    }

    property var logsProc: Process {
        id: logsProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.logsLoading = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.cupsLogs = data.lines ?? []
                } catch (e) {
                    ctrl.store.cupsLogs = []
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.logsLoading = false }
    }

    property var pdfPreviewProc: Process {
        id: pdfPreviewProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.busyAction = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.path) {
                        ctrl.store.openPath(String(data.path))
                        ctrl.store.showToast(Translation.tr("Opening iNiR test PDF"), false)
                    } else {
                        ctrl.store.showToast(String(data.error || Translation.tr("Failed to generate PDF")), true)
                    }
                } catch (e) {
                    ctrl.store.showToast(Translation.tr("Failed to generate PDF"), true)
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.busyAction = false }
    }

    property var filePickProc: Process {
        id: filePickProc
        stdout: StdioCollector {
            onStreamFinished: {
                const picked = text.trim()
                if (picked.length > 0 && ctrl.filePickerCallback) ctrl.filePickerCallback(picked)
                ctrl.filePickerCallback = null
            }
        }
    }

    function runProbe(): void {
        if (probeProc.running) return
        ctrl.store.loading = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("probe")
        probeProc.command = cmd
        probeProc.running = true
    }

    function loadOptions(printerName: string): void {
        if (!printerName || optionsProc.running) return
        ctrl.store.optionsLoading = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("options", printerName)
        optionsProc.command = cmd
        optionsProc.running = true
    }

    function setPrinterOption(printerName: string, key: string, val: string, scope: string): void {
        ctrl.runAction("set-option", [printerName, key, val, scope || "user"], `${key}: ${val}`)
    }

    function discoverDevices(): void {
        if (discoverProc.running) return
        ctrl.store.discovering = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("discover")
        discoverProc.command = cmd
        discoverProc.running = true
    }

    function searchDrivers(query: string): void {
        if (driversProc.running) driversProc.running = false
        ctrl.store.driversLoading = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("drivers", query)
        driversProc.command = cmd
        driversProc.running = true
    }

    function runAction(op: string, args: var, okToast: string): void {
        if (actionProc.running) return
        ctrl.store.busyAction = true
        ctrl.pendingToast = okToast
        const cmd = ctrl.store.baseArgs()
        cmd.push("action", op)
        for (const a of (args ?? [])) cmd.push(String(a))
        actionProc.command = cmd
        actionProc.running = true
    }

    function addPrinter(name: string, uri: string, ppd: string, info: string, loc: string, autoTest: bool): void {
        ctrl.closeSheetOnOk = true
        ctrl.runAction("add", [name, uri, ppd, info, loc, autoTest ? "true" : "false"], Translation.tr("Printer added"))
    }

    function renamePrinter(oldName: string, newName: string): void {
        ctrl.runAction("rename", [oldName, newName], Translation.tr("Printer renamed"))
    }

    function setPrinterMeta(name: string, info: string, loc: string, policy: string): void {
        ctrl.runAction("set-meta", [name, info, loc, policy], Translation.tr("Printer details saved"))
    }

    function printFile(name: string, filePath: string, copies: int, pages: string, extraOptions: var): void {
        ctrl.printFiles(name, [filePath], copies, pages, extraOptions)
    }

    function printFiles(name: string, filePaths: var, copies: int, pages: string, extraOptions: var): void {
        const list = Array.from(filePaths ?? []).map(p => String(p || "").trim()).filter(p => p.length > 0)
        if (list.length === 0) return
        for (const f of list) ctrl.store.recordRecentFile(f)
        const args = [name]
        for (const f of list) args.push("--file", f)
        args.push("--copies", String(Math.max(1, copies)))
        if (pages && pages.trim().length > 0) args.push("--pages", pages.trim())
        for (const opt of (extraOptions ?? [])) args.push("--option", String(opt))
        const msg = list.length > 1
            ? Translation.tr("%1 documents sent to printer").arg(list.length)
            : Translation.tr("Document sent to printer")
        ctrl.runAction("print-file", args, msg)
    }

    function loadServerSettings(): void {
        if (serverSettingsProc.running) return
        ctrl.store.serverSettingsLoading = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("action", "server-get")
        serverSettingsProc.command = cmd
        serverSettingsProc.running = true
    }

    function saveServerSetting(key: string, val: string): void {
        ctrl.refreshServerOnOk = true
        ctrl.runAction("server-set", [key, val], Translation.tr("CUPS server settings updated"))
    }

    function loadCupsLogs(): void {
        if (logsProc.running) return
        ctrl.store.logsLoading = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("action", "cups-logs")
        logsProc.command = cmd
        logsProc.running = true
    }

    function previewTestPdf(printerName: string): void {
        if (pdfPreviewProc.running) return
        ctrl.store.busyAction = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("action", "preview-pdf")
        if (printerName && printerName.length > 0) cmd.push(printerName)
        pdfPreviewProc.command = cmd
        pdfPreviewProc.running = true
    }

    property var adviseProc: Process {
        id: adviseProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.advisingDriver = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.driverAdvice = data.ok ? data : null
                    if (data.ok && (data.matches ?? []).length > 0)
                        ctrl.store.availableDrivers = data.matches
                } catch (e) {
                    ctrl.store.driverAdvice = null
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.advisingDriver = false }
    }

    property var hostTestProc: Process {
        id: hostTestProc
        stdout: StdioCollector {
            onStreamFinished: {
                ctrl.store.testingHost = false
                try {
                    const data = JSON.parse(text)
                    ctrl.store.hostTestResult = data
                    if (!data.ok && data.error)
                        ctrl.store.showToast(String(data.error), true)
                } catch (e) {
                    ctrl.store.hostTestResult = null
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) ctrl.store.testingHost = false }
    }

    function adviseDriver(modelText: string, uri: string): void {
        if (adviseProc.running) adviseProc.running = false
        ctrl.store.advisingDriver = true
        const cmd = ctrl.store.baseArgs()
        cmd.push("advise", modelText || "", uri || "")
        adviseProc.command = cmd
        adviseProc.running = true
    }

    function testNetworkHost(target: string): void {
        if (hostTestProc.running) hostTestProc.running = false
        ctrl.store.testingHost = true
        ctrl.store.hostTestResult = null
        const cmd = ctrl.store.baseArgs()
        cmd.push("action", "test-host", target || "")
        hostTestProc.command = cmd
        hostTestProc.running = true
    }

    function pickPpdFile(callback: var): void {
        if (filePickProc.running) return
        ctrl.filePickerCallback = callback
        filePickProc.command = [
            "python3", "-c",
            "import shutil, subprocess, sys\n" +
            "for cmd in (['zenity','--file-selection','--title=Select PPD driver file','--file-filter=PPD drivers (*.ppd *.ppd.gz)|*.ppd *.ppd.gz','--file-filter=All files|*'], ['kdialog','--getopenfilename','.','*.ppd *.ppd.gz|PPD drivers']):\n" +
            "    if shutil.which(cmd[0]):\n" +
            "        r = subprocess.run(cmd, capture_output=True, text=True)\n" +
            "        if r.returncode == 0: print(r.stdout.strip())\n" +
            "        sys.exit(0)\n"
        ]
        filePickProc.running = true
    }

    function pickFileForPrint(callback: var): void {
        if (filePickProc.running) return
        ctrl.filePickerCallback = callback
        filePickProc.command = [
            "python3", "-c",
            "import shutil, subprocess, sys\n" +
            "for cmd in (['zenity','--file-selection','--title=Select document to print'], ['kdialog','--getopenfilename','.']):\n" +
            "    if shutil.which(cmd[0]):\n" +
            "        r = subprocess.run(cmd, capture_output=True, text=True)\n" +
            "        if r.returncode == 0: print(r.stdout.strip())\n" +
            "        sys.exit(0)\n"
        ]
        filePickProc.running = true
    }
}
