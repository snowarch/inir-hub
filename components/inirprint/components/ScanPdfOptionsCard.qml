pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    required property string fmt
    readonly property real d: PrinterStyle.density
    readonly property bool ocrReady: Boolean(PrinterState.health?.ocrAvailable)
    readonly property bool compressReady: Boolean(PrinterState.health?.pdfCompressAvailable)
    readonly property var ocrLangPresets: {
        const installed = Array.from(PrinterState.health?.ocrLangs ?? [])
        const out = []
        if (installed.indexOf("eng") >= 0 && installed.indexOf("spa") >= 0) out.push("eng+spa")
        for (const l of ["eng", "spa", "fra", "deu", "por", "ita"]) {
            if (installed.indexOf(l) >= 0 && out.indexOf(l) < 0) out.push(l)
        }
        for (const l of installed) {
            if (out.length >= 6) break
            if (out.indexOf(l) < 0 && l.indexOf("_vert") < 0) out.push(l)
        }
        return out.length > 0 ? out : ["eng"]
    }

    Layout.fillWidth: true
    spacing: Math.round(10 * root.d)

    // Quick 75 DPI Scan Preview Image Card
    PrintPlate {
        visible: PrinterState.scanPreviewPath.length > 0
        Layout.fillWidth: true
        implicitHeight: prevCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        lit: true
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: prevCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(8 * root.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("QUICK PREVIEW (75 DPI)")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontLabel
                    font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                    font.weight: PrinterStyle.weight(Font.Bold)
                    font.letterSpacing: 0.7
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    text: Translation.tr("Open")
                    onClicked: PrinterState.openPath(PrinterState.scanPreviewPath)
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    text: Translation.tr("Clear")
                    onClicked: PrinterState.clearScanPreview()
                }
            }

            PrintPlate {
                Layout.fillWidth: true
                implicitHeight: Math.round(180 * root.d)
                radius: PrinterStyle.radiusRow
                color: PrinterStyle.fill

                Image {
                    anchors.fill: parent
                    anchors.margins: Math.round(6 * root.d)
                    source: PrinterState.scanPreviewPath.length > 0 ? ("file://" + PrinterState.scanPreviewPath) : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }
            }
        }
    }

    // PDF Enhancements: Searchable OCR + Compact PDF
    PrintPlate {
        visible: root.fmt === "pdf"
        Layout.fillWidth: true
        implicitHeight: pdfCol.implicitHeight + Math.round(24 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            id: pdfCol
            width: parent.width - Math.round(28 * root.d)
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                text: Translation.tr("PDF ENHANCEMENTS")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontLabel
                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                font.weight: PrinterStyle.weight(Font.Bold)
                font.letterSpacing: 0.7
            }

            PrintSettingRow {
                glyph: "document_scanner"
                title: Translation.tr("Searchable PDF (OCR)")
                subtitle: root.ocrReady
                    ? Translation.tr("Embed selectable text layer using Tesseract OCR")
                    : Translation.tr("Install Tesseract to enable searchable PDF text")
                checked: root.ocrReady && PrinterState.scanOcr
                switchEnabled: root.ocrReady
                onToggled: PrinterState.scanOcr = !PrinterState.scanOcr
            }

            Flow {
                visible: root.ocrReady && PrinterState.scanOcr
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: root.ocrLangPresets
                    delegate: PrintButton {
                        required property string modelData
                        implicitHeight: Math.round(26 * root.d)
                        selected: PrinterState.scanOcrLang === modelData
                        text: modelData.toUpperCase()
                        onClicked: PrinterState.scanOcrLang = modelData
                    }
                }
            }

            // Copyable distro hint when OCR is not installed
            RowLayout {
                visible: !root.ocrReady && Boolean(PrinterState.health?.optionalHints?.ocr)
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: String(PrinterState.health?.optionalHints?.ocr ?? "")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    text: Translation.tr("Copy")
                    onClicked: PrinterState.copyText(String(PrinterState.health?.optionalHints?.ocr ?? ""))
                }
            }

            PrintSettingRow {
                glyph: "compress"
                title: Translation.tr("Compact PDF")
                subtitle: root.compressReady
                    ? Translation.tr("Reduce PDF file size using Ghostscript optimization")
                    : Translation.tr("Install Ghostscript to enable smaller PDF output")
                checked: root.compressReady && PrinterState.scanCompactPdf
                switchEnabled: root.compressReady
                onToggled: PrinterState.scanCompactPdf = !PrinterState.scanCompactPdf
            }

            RowLayout {
                visible: !root.compressReady && Boolean(PrinterState.health?.optionalHints?.pdfCompress)
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: String(PrinterState.health?.optionalHints?.pdfCompress ?? "")
                    color: PrinterStyle.subtext
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                }

                PrintButton {
                    implicitHeight: Math.round(26 * root.d)
                    text: Translation.tr("Copy")
                    onClicked: PrinterState.copyText(String(PrinterState.health?.optionalHints?.pdfCompress ?? ""))
                }
            }
        }
    }
}
