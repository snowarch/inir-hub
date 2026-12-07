pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    readonly property var printer: PrinterState.selectedPrinter

    property string filePath: ""
    property var droppedFiles: []
    property string pageRange: ""
    property int copies: 1
    property int nup: 1
    property bool landscape: false
    property bool fitToPage: true
    property string duplexMode: "one-sided"
    property string colorMode: "auto"

    readonly property int readyCount: root.droppedFiles.length > 0
        ? root.droppedFiles.length
        : (root.filePath.trim().length > 0 ? 1 : 0)

    spacing: Math.round(12 * root.d)

    function fileBaseName(p: string): string {
        const parts = String(p || "").split("/")
        return parts[parts.length - 1] || p
    }

    function decodeFileUrl(u: var): string {
        let s = String(u || "").trim()
        if (s.indexOf("file://") === 0) s = s.substring(7)
        try { s = decodeURIComponent(s) } catch (e) {}
        return s
    }

    function acceptDroppedUrls(urls: var): void {
        const next = []
        for (let i = 0; i < (urls ?? []).length; i++) {
            const p = root.decodeFileUrl(urls[i])
            if (p.length > 0 && next.indexOf(p) < 0) next.push(p)
        }
        if (next.length === 0) return
        if (next.length === 1 && root.droppedFiles.length === 0) {
            root.filePath = next[0]
            PrinterState.showToast(Translation.tr("Ready to print: %1").arg(root.fileBaseName(next[0])), false)
        } else {
            const merged = Array.from(root.droppedFiles ?? [])
            if (root.filePath.trim().length > 0 && merged.indexOf(root.filePath.trim()) < 0)
                merged.push(root.filePath.trim())
            for (const f of next) {
                if (merged.indexOf(f) < 0) merged.push(f)
            }
            root.droppedFiles = merged
            root.filePath = ""
            PrinterState.showToast(Translation.tr("%1 files queued for printing").arg(merged.length), false)
        }
    }

    function removeDroppedFile(pathToRemove: string): void {
        root.droppedFiles = Array.from(root.droppedFiles ?? []).filter(f => f !== pathToRemove)
    }

    // No printer notice
    PrintPlate {
        visible: root.printer === null
        Layout.fillWidth: true
        implicitHeight: Math.round(92 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(16 * root.d)
            spacing: Math.round(12 * root.d)

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("Connect a printer first to print documents or clipboard text.")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeMeta
            }

            PrintButton {
                emphasized: true
                text: Translation.tr("Connect printer")
                onClicked: PrinterState.setPage("connect")
            }
        }
    }

    // File Selection + Drag & Drop Card
    PrintPlate {
        id: fileCard
        visible: root.printer !== null
        Layout.fillWidth: true
        implicitHeight: fileCol.implicitHeight + Math.round(28 * root.d)
        radius: PrinterStyle.radiusCard
        lit: dropArea.containsDrag
        color: dropArea.containsDrag ? PrinterStyle.tintFill(PrinterStyle.accent) : PrinterStyle.formPlate

        DropArea {
            id: dropArea
            anchors.fill: parent
            onEntered: drag => {
                if (drag.hasUrls) drag.accept(Qt.CopyAction)
            }
            onDropped: drop => {
                if (drop.hasUrls) {
                    root.acceptDroppedUrls(drop.urls)
                    drop.acceptProposedAction()
                }
            }
        }

        ColumnLayout {
            id: fileCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(14 * root.d)
            spacing: Math.round(10 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: dropArea.containsDrag
                        ? Translation.tr("DROP FILES HERE TO PRINT")
                        : Translation.tr("DOCUMENT (DRAG & DROP OR BROWSE)")
                    color: dropArea.containsDrag ? PrinterStyle.accent : PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                PrintButton {
                    visible: root.droppedFiles.length > 0
                    implicitHeight: Math.round(24 * root.d)
                    destructive: true
                    text: Translation.tr("Clear list")
                    onClicked: root.droppedFiles = []
                }
            }

            // Drag & Drop visual target strip when empty or dragging
            PrintPlate {
                visible: dropArea.containsDrag || (root.filePath.length === 0 && root.droppedFiles.length === 0)
                Layout.fillWidth: true
                implicitHeight: Math.round(44 * root.d)
                radius: PrinterStyle.radiusRow
                lit: dropArea.containsDrag
                color: dropArea.containsDrag ? PrinterStyle.tintFill(PrinterStyle.accent) : PrinterStyle.fill

                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "upload_file"
                        iconSize: Math.round(18 * root.d)
                        color: dropArea.containsDrag ? PrinterStyle.accent : PrinterStyle.subtext
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: dropArea.containsDrag
                            ? Translation.tr("Release to queue files for printing")
                            : Translation.tr("Drag & drop PDF, image, or text files anywhere on this card")
                        color: dropArea.containsDrag ? PrinterStyle.accent : PrinterStyle.subtext
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        font.weight: PrinterStyle.weight(dropArea.containsDrag ? Font.Bold : Font.Medium)
                    }
                }
            }

            // Multi-file dropped queue chips
            Flow {
                visible: root.droppedFiles.length > 0
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: root.droppedFiles
                    delegate: PrintButton {
                        required property string modelData
                        implicitHeight: Math.round(28 * root.d)
                        selected: true
                        text: `${root.fileBaseName(modelData)}  ×`
                        onClicked: root.removeDroppedFile(modelData)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                PrintPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(36 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.filePath
                        onTextEdited: root.filePath = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Path to PDF, image, or text file...")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(36 * root.d)
                    text: Translation.tr("Browse")
                    onClicked: PrinterState.pickFileForPrint(p => { root.filePath = p })
                }
            }

            Flow {
                visible: (PrinterState.recentFiles ?? []).length > 0
                Layout.fillWidth: true
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: Array.from(PrinterState.recentFiles ?? [])
                    delegate: PrintButton {
                        required property string modelData
                        implicitHeight: Math.round(26 * root.d)
                        selected: root.filePath === modelData
                        text: root.fileBaseName(modelData)
                        onClicked: root.filePath = modelData
                    }
                }
            }

            // Copies + Page Range
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                StyledText {
                    text: Translation.tr("Copies:")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeMeta
                }

                PrintIconButton {
                    implicitWidth: Math.round(28 * root.d)
                    implicitHeight: Math.round(28 * root.d)
                    iconSize: Math.round(15 * root.d)
                    quiet: false
                    materialIcon: "remove"
                    enabled: root.copies > 1
                    onClicked: root.copies = Math.max(1, root.copies - 1)
                }

                StyledText {
                    Layout.preferredWidth: Math.round(24 * root.d)
                    horizontalAlignment: Text.AlignHCenter
                    text: String(root.copies)
                    color: PrinterStyle.text
                    font.family: PrinterStyle.fontNumbers
                    font.pixelSize: PrinterStyle.typeBody
                    font.weight: PrinterStyle.weight(Font.Bold)
                }

                PrintIconButton {
                    implicitWidth: Math.round(28 * root.d)
                    implicitHeight: Math.round(28 * root.d)
                    iconSize: Math.round(15 * root.d)
                    quiet: false
                    materialIcon: "add"
                    onClicked: root.copies = Math.min(99, root.copies + 1)
                }

                PrintPlate {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(32 * root.d)
                    radius: PrinterStyle.radiusRow
                    color: PrinterStyle.fill

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * root.d)
                        anchors.rightMargin: Math.round(10 * root.d)
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.pageRange
                        onTextEdited: root.pageRange = text
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMono
                        font.pixelSize: PrinterStyle.typeCaption
                        clip: true

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text.length === 0
                            text: Translation.tr("Pages (e.g. 1-3,5 — optional)")
                            color: PrinterStyle.muted
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }
                }
            }

            // Saved & built-in print presets
            PrintPresetsBar {
                currentCopies: root.copies
                currentDuplex: root.duplexMode
                currentColor: root.colorMode
                currentLandscape: root.landscape
                currentNup: root.nup
                currentFit: root.fitToPage
                onApplyPreset: preset => {
                    root.copies = Number(preset.copies ?? 1)
                    root.duplexMode = String(preset.duplexMode ?? "one-sided")
                    root.colorMode = String(preset.colorMode ?? "auto")
                    root.landscape = Boolean(preset.landscape)
                    root.nup = Number(preset.nup ?? 1)
                    root.fitToPage = Boolean(preset.fitToPage ?? true)
                }
            }

            // Layout options pills
            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.duplexMode !== "one-sided"
                    text: root.duplexMode === "two-sided-long-edge"
                        ? Translation.tr("Duplex (Long)")
                        : (root.duplexMode === "two-sided-short-edge" ? Translation.tr("Duplex (Short)") : Translation.tr("1-sided"))
                    onClicked: {
                        if (root.duplexMode === "one-sided") root.duplexMode = "two-sided-long-edge"
                        else if (root.duplexMode === "two-sided-long-edge") root.duplexMode = "two-sided-short-edge"
                        else root.duplexMode = "one-sided"
                    }
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.colorMode === "mono"
                    text: Translation.tr("Grayscale")
                    onClicked: root.colorMode = root.colorMode === "mono" ? "auto" : "mono"
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.landscape
                    text: root.landscape ? Translation.tr("Landscape") : Translation.tr("Portrait")
                    onClicked: root.landscape = !root.landscape
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.nup > 1
                    text: `${root.nup} / ${Translation.tr("sheet")}`
                    onClicked: root.nup = root.nup === 1 ? 2 : (root.nup === 2 ? 4 : 1)
                }

                PrintButton {
                    implicitHeight: Math.round(30 * root.d)
                    selected: root.fitToPage
                    text: Translation.tr("Fit page")
                    onClicked: root.fitToPage = !root.fitToPage
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }

                PrintButton {
                    implicitHeight: Math.round(36 * root.d)
                    emphasized: true
                    enabled: root.readyCount > 0 && !PrinterState.busyAction
                    text: root.readyCount > 1
                        ? Translation.tr("Print %1 files").arg(root.readyCount)
                        : Translation.tr("Print document")
                    onClicked: {
                        const opts = []
                        if (root.duplexMode !== "one-sided") opts.push(`sides=${root.duplexMode}`)
                        if (root.colorMode === "mono") opts.push("print-color-mode=monochrome")
                        if (root.landscape) opts.push("landscape")
                        if (root.nup > 1) opts.push(`number-up=${root.nup}`)
                        if (root.fitToPage) opts.push("fit-to-page")
                        const targets = root.droppedFiles.length > 0
                            ? Array.from(root.droppedFiles)
                            : [root.filePath.trim()]
                        if (root.droppedFiles.length > 0 && root.filePath.trim().length > 0)
                            targets.push(root.filePath.trim())
                        PrinterState.printFiles(root.printer.name, targets, root.copies, root.pageRange, opts)
                        root.filePath = ""
                        root.droppedFiles = []
                        root.pageRange = ""
                    }
                }
            }
        }
    }

    // Clipboard Quick Print Card
    PrintSettingRow {
        visible: root.printer !== null && Boolean(PrinterState.health?.wlPasteAvailable)
        glyph: "content_paste_go"
        title: Translation.tr("Print clipboard")
        subtitle: Translation.tr("Send current Wayland clipboard text directly to the active printer")
        showSwitch: false

        PrintButton {
            implicitHeight: Math.round(32 * root.d)
            enabled: !PrinterState.busyAction
            text: Translation.tr("Print now")
            onClicked: PrinterState.printClipboard(root.printer.name)
        }
    }
}
