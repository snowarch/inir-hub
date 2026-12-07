pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

QtObject {
    id: sc

    required property var store

    property var scanProc: Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                sc.store.scanningDevices = false
                try {
                    const data = JSON.parse(text)
                    sc.store.scanners = data.scanners ?? []
                    if (!data.ok && data.error) {
                        sc.store.scanError = String(data.error)
                    } else {
                        sc.store.scanError = ""
                    }
                    if (sc.store.scanners.length > 0) {
                        const cur = sc.store.selectedScannerDevice
                        const stillThere = cur && sc.store.scanners.some(s => String(s.device) === cur)
                        const chosen = stillThere ? cur : String(sc.store.scanners[0].device || "")
                        sc.store.selectedScannerDevice = chosen
                        if (chosen.length > 0) sc.loadScannerCaps(chosen)
                    } else {
                        sc.store.selectedScannerDevice = ""
                        sc.store.scannerCaps = null
                    }
                } catch (e) {
                    sc.store.scanners = []
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) sc.store.scanningDevices = false }
    }

    property var scannerCapsProc: Process {
        id: scannerCapsProc
        stdout: StdioCollector {
            onStreamFinished: {
                sc.store.loadingScannerCaps = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.caps) sc.store.scannerCaps = data.caps
                } catch (e) {}
            }
        }
        onExited: (code, status) => { if (code !== 0) sc.store.loadingScannerCaps = false }
    }

    property var scanPreviewProc: Process {
        id: scanPreviewProc
        stdout: StdioCollector {
            onStreamFinished: {
                sc.store.previewingScan = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.previewPath) {
                        sc.store.scanError = ""
                        sc.store.scanPreviewPath = String(data.previewPath)
                        sc.store.showToast(Translation.tr("Quick preview ready"), false)
                    } else {
                        sc.store.scanError = String(data.error || Translation.tr("Preview failed"))
                    }
                } catch (e) {
                    sc.store.scanError = Translation.tr("Preview failed")
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) sc.store.previewingScan = false }
    }

    property var quickScanProc: Process {
        id: quickScanProc
        stdout: StdioCollector {
            onStreamFinished: {
                sc.store.scanningNow = false
                try {
                    const data = JSON.parse(text)
                    if (data.ok && data.pagePath) {
                        sc.store.scanError = ""
                        const next = Array.from(sc.store.batchScanPages ?? [])
                        next.push(String(data.pagePath))
                        sc.store.batchScanPages = next
                        sc.store.showToast(Translation.tr("Page %1 added to PDF batch").arg(next.length), false)
                    } else if (data.ok && data.path) {
                        sc.store.scanError = ""
                        sc.store.lastScanPath = String(data.path)
                        if (data.pageCount) sc.store.batchScanPages = []
                        const suffix = data.ocrApplied ? " (OCR)" : ""
                        const okMsg = Translation.tr("Scan saved successfully") + suffix
                        sc.store.showToast(okMsg, false)
                        sc.store.sendDesktopNotification(okMsg, String(data.path), "normal")
                        if (sc.store.autoOpenScan) sc.store.openPath(String(data.path))
                    } else {
                        sc.store.scanError = String(data.error || Translation.tr("Scan failed"))
                    }
                } catch (e) {
                    sc.store.scanError = Translation.tr("Scan failed")
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) sc.store.scanningNow = false }
    }

    function cancelScan(): void {
        if (quickScanProc.running) quickScanProc.running = false
        if (scanPreviewProc.running) scanPreviewProc.running = false
        sc.store.scanningNow = false
        sc.store.previewingScan = false
        sc.store.showToast(Translation.tr("Scan canceled"), false)
    }

    function detectScanners(): void {
        if (scanProc.running) return
        sc.store.scanningDevices = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "scan-devices")
        scanProc.command = cmd
        scanProc.running = true
    }

    function loadScannerCaps(dev: string): void {
        if (scannerCapsProc.running) return
        sc.store.loadingScannerCaps = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "scan-caps")
        if (dev && dev.length > 0) cmd.push(dev)
        scannerCapsProc.command = cmd
        scannerCapsProc.running = true
    }

    function runScanPreview(mode: string, brightness: int, contrast: int, dev: string): void {
        if (scanPreviewProc.running || quickScanProc.running) return
        sc.store.scanError = ""
        sc.store.previewingScan = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "scan-preview", mode || "Color", String(brightness || 0), String(contrast || 0))
        if (dev && dev.length > 0) cmd.push(dev)
        scanPreviewProc.command = cmd
        scanPreviewProc.running = true
    }

    function runQuickScan(dpi: string, mode: string, fmt: string, paper: string, source: string, dev: string, brightness: int, contrast: int, ocr: bool, ocrLang: string, compact: bool): void {
        if (quickScanProc.running) return
        sc.store.scanError = ""
        sc.store.scanningNow = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "quick-scan", dpi, mode, fmt, paper || "full", source || "auto")
        if (dev && dev.length > 0) cmd.push("--device", dev)
        if (brightness !== 0) cmd.push("--brightness", String(brightness))
        if (contrast !== 0) cmd.push("--contrast", String(contrast))
        if (fmt === "pdf" && ocr) cmd.push("--ocr", "--ocr-lang", ocrLang || "eng")
        if (fmt === "pdf" && compact) cmd.push("--compact")
        quickScanProc.command = cmd
        quickScanProc.running = true
    }

    function scanAddPage(dpi: string, mode: string, paper: string, source: string, dev: string, brightness: int, contrast: int): void {
        if (quickScanProc.running) return
        sc.store.scanningNow = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "scan-add-page", dpi, mode, paper || "full", source || "auto")
        if (dev && dev.length > 0) cmd.push("--device", dev)
        if (brightness !== 0) cmd.push("--brightness", String(brightness))
        if (contrast !== 0) cmd.push("--contrast", String(contrast))
        quickScanProc.command = cmd
        quickScanProc.running = true
    }

    function saveBatchPdf(paper: string, ocr: bool, ocrLang: string, compact: bool): void {
        const pages = Array.from(sc.store.batchScanPages ?? [])
        if (pages.length === 0 || quickScanProc.running) return
        sc.store.scanningNow = true
        const cmd = sc.store.baseArgs()
        cmd.push("action", "scan-build-pdf", paper || "full")
        if (ocr) cmd.push("--ocr", "--ocr-lang", ocrLang || "eng")
        if (compact) cmd.push("--compact")
        for (const p of pages) cmd.push(String(p))
        quickScanProc.command = cmd
        quickScanProc.running = true
    }
}
