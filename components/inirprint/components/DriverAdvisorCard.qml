pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

PrintPlate {
    id: root
    property bool alreadyConnected: false
    readonly property real d: PrinterStyle.density
    readonly property var advice: PrinterState.driverAdvice
    readonly property bool exactOk: Boolean(root.advice?.installedExact)
    readonly property string brandName: String(root.advice?.brand ?? "CUPS")
    readonly property string distroName: String(root.advice?.distro?.pretty || root.advice?.distro?.id || "Linux")

    visible: root.advice !== null && !root.alreadyConnected
    Layout.fillWidth: true
    implicitHeight: advCol.implicitHeight + Math.round((root.exactOk ? 18 : 24) * root.d)
    radius: PrinterStyle.radiusCard
    color: root.exactOk ? PrinterStyle.tintFill(PrinterStyle.success) : PrinterStyle.tintFill(PrinterStyle.warning)

    ColumnLayout {
        id: advCol
        width: parent.width - Math.round(26 * root.d)
        x: Math.round(13 * root.d)
        y: Math.round((root.exactOk ? 9 : 12) * root.d)
        spacing: Math.round(7 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * root.d)

            MaterialSymbol {
                text: root.exactOk ? "verified" : "download"
                iconSize: Math.round(17 * root.d)
                fill: 1
                color: root.exactOk ? PrinterStyle.success : PrinterStyle.warning
            }

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.exactOk
                    ? Translation.tr("Driver ready (%1) — exact local driver installed").arg(root.brandName)
                    : Translation.tr("Driver recommended (%1 • %2)").arg(root.brandName).arg(root.distroName)
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: PrinterStyle.weight(Font.DemiBold)
            }
        }

        // Only show explanation, package install snippet, and download links when the driver is NOT installed yet
        StyledText {
            visible: !root.exactOk
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("No exact local driver found for %1. Install the recommended package below, or switch to IPP Everywhere / a custom .ppd file.").arg(root.brandName)
            color: PrinterStyle.text
            font.family: PrinterStyle.fontMain
            font.pixelSize: PrinterStyle.typeCaption
        }

        PrintPlate {
            visible: !root.exactOk && String(root.advice?.installCommand ?? "").length > 0
            Layout.fillWidth: true
            implicitHeight: cmdTxt.implicitHeight + Math.round(14 * root.d)
            radius: PrinterStyle.radiusRow
            color: PrinterStyle.fill

            StyledText {
                id: cmdTxt
                width: parent.width - Math.round(18 * root.d)
                x: Math.round(9 * root.d)
                y: Math.round(7 * root.d)
                wrapMode: Text.WrapAnywhere
                text: String(root.advice?.installCommand ?? "")
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMono
                font.pixelSize: Math.max(8.5, Math.round(9.5 * root.d))
            }
        }

        RowLayout {
            visible: !root.exactOk
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            PrintButton {
                glyph: "content_copy"
                implicitHeight: Math.round(28 * root.d)
                text: Translation.tr("Copy install snippet")
                onClicked: PrinterState.copyText(String(root.advice?.installCommand ?? ""))
            }

            PrintButton {
                visible: String(root.advice?.downloadUrl ?? "").length > 0
                glyph: "open_in_new"
                implicitHeight: Math.round(28 * root.d)
                text: Translation.tr("Official drivers")
                onClicked: PrinterState.openUrl(String(root.advice?.downloadUrl ?? ""))
            }
        }
    }
}
