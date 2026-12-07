pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root
    readonly property real d: PrinterStyle.density
    readonly property bool showingActive: PrinterState.jobTab === "active"
    readonly property var rawJobs: root.showingActive ? (PrinterState.activeJobs ?? []) : (PrinterState.completedJobs ?? [])
    readonly property var jobs: {
        if (!PrinterState.filterJobsByPrinter || !PrinterState.selectedPrinter) return root.rawJobs
        return root.rawJobs.filter(j => j.printer === PrinterState.selectedPrinter.name)
    }

    spacing: Math.round(10 * root.d)

    function jobStateLabel(st: string): string {
        if (st === "processing") return Translation.tr("Printing")
        if (st === "held") return Translation.tr("Held")
        if (st === "pending") return Translation.tr("Queued")
        if (st === "completed") return Translation.tr("Completed")
        if (st === "canceled") return Translation.tr("Canceled")
        if (st === "aborted") return Translation.tr("Aborted")
        return st
    }

    function jobStateIcon(st: string): string {
        if (st === "processing") return "print"
        if (st === "held") return "pause_circle"
        if (st === "pending") return "schedule"
        if (st === "completed") return "check_circle"
        return "cancel"
    }

    function jobStateColor(st: string): color {
        if (st === "processing") return PrinterStyle.accent
        if (st === "held" || st === "pending") return PrinterStyle.warning
        if (st === "completed") return PrinterStyle.success
        return PrinterStyle.danger
    }

    function formatSize(kb: int): string {
        if (kb <= 0) return ""
        if (kb >= 1024) return `${(kb / 1024).toFixed(1)} MB`
        return `${kb} KB`
    }

    function formatTime(ts: int): string {
        if (ts <= 0) return ""
        const dt = new Date(ts * 1000)
        const hh = String(dt.getHours()).padStart(2, "0")
        const mm = String(dt.getMinutes()).padStart(2, "0")
        const dd = String(dt.getDate()).padStart(2, "0")
        const mo = String(dt.getMonth() + 1).padStart(2, "0")
        return `${dd}/${mo} ${hh}:${mm}`
    }

    // Top filter & tab bar
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        PrintButton {
            implicitHeight: Math.round(32 * root.d)
            selected: root.showingActive
            text: `${Translation.tr("Active")} (${(PrinterState.activeJobs ?? []).length})`
            onClicked: PrinterState.jobTab = "active"
        }

        PrintButton {
            implicitHeight: Math.round(32 * root.d)
            selected: !root.showingActive
            text: `${Translation.tr("History")} (${(PrinterState.completedJobs ?? []).length})`
            onClicked: PrinterState.jobTab = "completed"
        }

        Item { Layout.fillWidth: true }

        PrintButton {
            visible: (PrinterState.printers ?? []).length > 1
            implicitHeight: Math.round(30 * root.d)
            selected: PrinterState.filterJobsByPrinter
            text: PrinterState.filterJobsByPrinter ? Translation.tr("This printer") : Translation.tr("All")
            onClicked: PrinterState.filterJobsByPrinter = !PrinterState.filterJobsByPrinter
        }

        PrintButton {
            visible: root.showingActive && (PrinterState.activeJobs ?? []).length > 0 && PrinterState.selectedPrinter !== null
            implicitHeight: Math.round(30 * root.d)
            destructive: true
            text: Translation.tr("Clear queue")
            onClicked: PrinterState.purgeJobs(PrinterState.selectedPrinter.name)
        }
    }

    // Empty state
    PrintPlate {
        visible: root.jobs.length === 0
        Layout.fillWidth: true
        implicitHeight: Math.round(140 * root.d)
        radius: PrinterStyle.radiusCard
        color: PrinterStyle.formPlate

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Math.round(8 * root.d)

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: root.showingActive ? "check_circle" : "history"
                iconSize: Math.round(28 * root.d)
                color: PrinterStyle.muted
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: root.showingActive ? Translation.tr("No active print jobs") : Translation.tr("No completed jobs yet")
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: PrinterStyle.weight(Font.Medium)
            }
        }
    }

    // Spacious Job Cards
    ColumnLayout {
        visible: root.jobs.length > 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.d)

        Repeater {
            model: root.jobs

            delegate: PrintPlate {
                id: jobRow
                required property var modelData
                readonly property string jState: String(jobRow.modelData.state ?? "pending")
                readonly property color jColor: root.jobStateColor(jobRow.jState)

                Layout.fillWidth: true
                implicitHeight: Math.round(54 * root.d)
                radius: PrinterStyle.radiusTile
                color: PrinterStyle.formPlate

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(12 * root.d)
                    anchors.rightMargin: Math.round(10 * root.d)
                    spacing: Math.round(10 * root.d)

                    PrintSquircle {
                        Layout.preferredWidth: Math.round(30 * root.d)
                        Layout.preferredHeight: Math.round(30 * root.d)
                        glyph: root.jobStateIcon(jobRow.jState)
                        tint: jobRow.jColor
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(2 * root.d)

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: String(jobRow.modelData.name ?? `#${jobRow.modelData.id}`)
                            color: PrinterStyle.text
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeMeta
                            font.weight: PrinterStyle.weight(Font.DemiBold)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: {
                                const parts = [`#${jobRow.modelData.id}`, root.jobStateLabel(jobRow.jState)]
                                if (jobRow.modelData.printer) parts.push(String(jobRow.modelData.printer))
                                const sz = root.formatSize(Number(jobRow.modelData.sizeKb ?? 0))
                                if (sz) parts.push(sz)
                                const ts = root.formatTime(Number(jobRow.modelData.completedAt || jobRow.modelData.createdAt || 0))
                                if (ts) parts.push(ts)
                                return parts.join(" • ")
                            }
                            color: PrinterStyle.subtext
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeCaption
                        }
                    }

                    Row {
                        spacing: Math.round(4 * root.d)

                        PrintIconButton {
                            visible: root.showingActive && (PrinterState.printers ?? []).length > 1 && Boolean(PrinterState.health?.lpmoveAvailable)
                            implicitWidth: Math.round(28 * root.d)
                            implicitHeight: Math.round(28 * root.d)
                            iconSize: Math.round(16 * root.d)
                            materialIcon: "drive_file_move"
                            Accessible.name: Translation.tr("Move to another printer")
                            onClicked: {
                                const others = (PrinterState.printers ?? []).filter(p => p.name !== jobRow.modelData.printer)
                                if (others.length > 0) PrinterState.moveJob(Number(jobRow.modelData.id), others[0].name)
                            }
                        }

                        PrintIconButton {
                            visible: root.showingActive
                            implicitWidth: Math.round(28 * root.d)
                            implicitHeight: Math.round(28 * root.d)
                            iconSize: Math.round(16 * root.d)
                            materialIcon: jobRow.jState === "held" ? "play_arrow" : "pause"
                            Accessible.name: jobRow.jState === "held" ? Translation.tr("Resume job") : Translation.tr("Hold job")
                            onClicked: {
                                if (jobRow.jState === "held") PrinterState.releaseJob(Number(jobRow.modelData.id))
                                else PrinterState.holdJob(Number(jobRow.modelData.id))
                            }
                        }

                        PrintIconButton {
                            visible: root.showingActive
                            implicitWidth: Math.round(28 * root.d)
                            implicitHeight: Math.round(28 * root.d)
                            iconSize: Math.round(16 * root.d)
                            materialIcon: "close"
                            destructive: true
                            Accessible.name: Translation.tr("Cancel job")
                            onClicked: PrinterState.cancelJob(Number(jobRow.modelData.id))
                        }

                        PrintIconButton {
                            visible: !root.showingActive
                            implicitWidth: Math.round(28 * root.d)
                            implicitHeight: Math.round(28 * root.d)
                            iconSize: Math.round(16 * root.d)
                            materialIcon: "replay"
                            Accessible.name: Translation.tr("Reprint job")
                            onClicked: PrinterState.restartJob(Number(jobRow.modelData.id))
                        }
                    }
                }
            }
        }
    }
}
