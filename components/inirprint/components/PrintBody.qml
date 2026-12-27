pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "ansi"

Item {
    id: root

    property bool open: false
    property color scrollColor: PrinterStyle.subtext
    readonly property real d: PrinterStyle.density
    readonly property bool compactRail: root.width > 0 && root.width < Math.round(640 * root.d)
    readonly property real naturalHeight: Math.round(600 * root.d)

    implicitWidth: Math.round(860 * root.d)
    implicitHeight: root.naturalHeight

    Connections {
        target: PrinterState
        function onActivePageChanged(): void {
            pageScroll.contentY = 0
        }
    }

    readonly property var pageMeta: ({
        overview: { title: Translation.tr("Printers"), sub: PrinterState.selectedPrinter ? (PrinterState.selectedPrinter.info || PrinterState.selectedPrinter.name) : Translation.tr("Device overview and quick controls"), url: PrinterStyle.isAnsi ? "ansi/AnsiOverviewPage.qml" : "OverviewPage.qml" },
        queue: { title: Translation.tr("Print queue"), sub: Translation.tr("Active jobs and print history"), url: "QueuePage.qml" },
        print: { title: Translation.tr("Print document"), sub: Translation.tr("Files, clipboard text, and layout options"), url: "PrintFilePage.qml" },
        options: { title: Translation.tr("Print options"), sub: Translation.tr("Paper, quality, color tuning, and PPD defaults"), url: "OptionsPage.qml" },
        scan: { title: Translation.tr("Scanner"), sub: Translation.tr("Quick SANE scan and photocopy workflow"), url: "ScanPage.qml" },
        admin: { title: Translation.tr("Admin & CUPS"), sub: Translation.tr("Printer policies, access control, and CUPS server"), url: "AdminPage.qml" },
        connect: { title: Translation.tr("Connect printer"), sub: Translation.tr("Auto-discover USB/network printers or add by URI"), url: "ConnectPrinterPage.qml" }
    })

    readonly property var currentMeta: root.pageMeta[PrinterState.activePage] ?? root.pageMeta.overview

    // Alt+1..6 keyboard navigation matching NiHiL Dashboard
    Repeater {
        model: root.open ? ["overview", "queue", "print", "options", "scan", "admin"] : []
        delegate: Item {
            required property string modelData
            required property int index
            Shortcut {
                sequence: `Alt+${index + 1}`
                onActivated: PrinterState.setPage(modelData)
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: PrinterStyle.isAnsi ? 8 : 0

        Item {
            Layout.fillHeight: true
            Layout.preferredWidth: PrinterStyle.isAnsi ? (rail.implicitWidth + 16) : rail.implicitWidth

            AnsiPrintFrame {
                visible: PrinterStyle.isAnsi
                anchors.fill: parent
                title: Translation.tr("Printers")
                status: PrinterStyle.say(PrinterState.health?.cupsRunning ? Translation.tr("CUPS online") : Translation.tr("CUPS offline"))
                padX: 4
                padY: 2
            }

            SidebarRail {
                id: rail
                anchors.fill: parent
                anchors.leftMargin: PrinterStyle.isAnsi ? 8 : 0
                anchors.rightMargin: PrinterStyle.isAnsi ? 8 : 0
                anchors.topMargin: PrinterStyle.isAnsi ? 18 : 0
                anchors.bottomMargin: PrinterStyle.isAnsi ? 14 : 0
                compact: root.compactRail
            }
        }

        Rectangle {
            visible: !PrinterStyle.isAnsi
            Layout.fillHeight: true
            Layout.topMargin: Math.round(8 * root.d)
            Layout.bottomMargin: Math.round(8 * root.d)
            implicitWidth: 1
            color: PrinterStyle.hairline
            opacity: 0.65
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: Math.round(16 * root.d)
            Layout.rightMargin: Math.round(6 * root.d)
            Layout.topMargin: Math.round(6 * root.d)
            Layout.bottomMargin: Math.round(6 * root.d)
            spacing: Math.round(12 * root.d)

            // Calm page header + window actions
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(1 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: PrinterStyle.say(root.currentMeta.title)
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontTitle
                        font.pixelSize: Math.round((PrinterStyle.isAnsi ? 15 : 18) * root.d)
                        font.weight: PrinterStyle.weight(Font.Bold)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: PrinterStyle.say(root.currentMeta.sub)
                        color: PrinterStyle.subtext
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                    }
                }

                Row {
                    Layout.alignment: Qt.AlignTop
                    spacing: Math.round(3 * root.d)

                    PrintIconButton {
                        implicitWidth: Math.round(30 * root.d)
                        implicitHeight: Math.round(30 * root.d)
                        iconSize: Math.round(16 * root.d)
                        materialIcon: "refresh"
                        Accessible.name: Translation.tr("Refresh")
                        onClicked: PrinterState.refresh()
                    }

                    PrintIconButton {
                        implicitWidth: Math.round(30 * root.d)
                        implicitHeight: Math.round(30 * root.d)
                        iconSize: Math.round(16 * root.d)
                        materialIcon: PrinterState.windowed ? "close_fullscreen" : "open_in_new"
                        selected: PrinterState.windowed
                        Accessible.name: PrinterState.windowed ? Translation.tr("Open over desktop") : Translation.tr("Open in window")
                        onClicked: PrinterState.windowed = !PrinterState.windowed
                    }

                    PrintIconButton {
                        visible: !PrinterState.windowed
                        implicitWidth: Math.round(30 * root.d)
                        implicitHeight: Math.round(30 * root.d)
                        iconSize: Math.round(16 * root.d)
                        materialIcon: "keep"
                        selected: PrinterState.pinned
                        Accessible.name: PrinterState.pinned ? Translation.tr("Unpin panel") : Translation.tr("Keep open")
                        onClicked: PrinterState.pinned = !PrinterState.pinned
                    }

                    PrintIconButton {
                        visible: !PrinterState.windowed
                        implicitWidth: Math.round(30 * root.d)
                        implicitHeight: Math.round(30 * root.d)
                        iconSize: Math.round(16 * root.d)
                        materialIcon: "close"
                        Accessible.name: Translation.tr("Close")
                        onClicked: PrinterState.open = false
                    }
                }
            }

            // Global multi-printer switcher bar (visible on printer-scoped pages when 2+ printers exist)
            Flow {
                visible: (PrinterState.printers ?? []).length > 1
                    && PrinterState.activePage !== "connect"
                    && PrinterState.activePage !== "scan"
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: PrinterState.printers ?? []
                    delegate: PrintButton {
                        required property var modelData
                        readonly property bool picked: PrinterState.selectedPrinter?.name === modelData.name
                        implicitHeight: Math.round(28 * root.d)
                        selected: picked
                        text: modelData.isDefault ? `★ ${modelData.info || modelData.name}` : (modelData.info || modelData.name)
                        onClicked: PrinterState.selectPrinter(modelData.name)
                    }
                }
            }

            // Toast banner
            PrintPlate {
                visible: PrinterState.toastMessage.length > 0
                Layout.fillWidth: true
                implicitHeight: Math.round(36 * root.d)
                radius: PrinterStyle.radiusTile
                lit: true
                color: PrinterState.toastIsError
                    ? PrinterStyle.tintFill(PrinterStyle.danger)
                    : PrinterStyle.tintFill(PrinterStyle.success)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(12 * root.d)
                    anchors.rightMargin: Math.round(12 * root.d)
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        text: PrinterState.toastIsError ? "error" : "check_circle"
                        iconSize: Math.round(16 * root.d)
                        color: PrinterState.toastIsError ? PrinterStyle.danger : PrinterStyle.success
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: PrinterState.toastMessage
                        color: PrinterStyle.text
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: PrinterStyle.typeCaption
                        font.weight: PrinterStyle.weight(Font.Medium)
                    }
                }
            }

            // Main scrollable page container
            Flickable {
                id: pageScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: pageLoader.item ? pageLoader.item.implicitHeight + Math.round(14 * root.d) : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: pageLoader
                    width: pageScroll.width - Math.round(8 * root.d)
                    source: Qt.resolvedUrl(root.currentMeta.url)
                }

                Rectangle {
                    visible: pageScroll.contentHeight > pageScroll.height + 2
                    anchors.right: parent.right
                    y: pageScroll.visibleArea.yPosition * pageScroll.height
                    width: PrinterStyle.isAnsi ? 2 : Math.round(4 * root.d)
                    height: Math.max(Math.round(28 * root.d), pageScroll.visibleArea.heightRatio * pageScroll.height)
                    radius: PrinterStyle.pillRadius(width)
                    color: PrinterStyle.isAnsi ? PrinterStyle.accent : root.scrollColor
                    opacity: PrinterStyle.isAnsi ? 0.7 : 0.4
                }
            }
        }
    }
}
