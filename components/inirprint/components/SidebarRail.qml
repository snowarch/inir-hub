pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    property bool compact: false
    readonly property real d: PrinterStyle.density
    readonly property bool hasPrinter: PrinterState.selectedPrinter !== null

    readonly property var navItems: [
        { id: "overview", glyph: "print", label: Translation.tr("Printers"), badge: (PrinterState.printers ?? []).length, showBadge: (PrinterState.printers ?? []).length > 0 },
        { id: "queue", glyph: "queue_play_next", label: Translation.tr("Queue"), badge: PrinterState.activeJobCount, showBadge: PrinterState.activeJobCount > 0 },
        { id: "print", glyph: "upload_file", label: Translation.tr("Print"), badge: 0, showBadge: false },
        { id: "options", glyph: "tune", label: Translation.tr("Options"), badge: 0, showBadge: false },
        { id: "scan", glyph: "document_scanner", label: Translation.tr("Scanner"), badge: 0, showBadge: false },
        { id: "admin", glyph: "admin_panel_settings", label: Translation.tr("Admin & CUPS"), badge: 0, showBadge: false }
    ]

    implicitWidth: Math.round((root.compact ? 58 : 194) * root.d)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(6 * root.d)
        spacing: Math.round(6 * root.d)

        // Brand Header (hidden in ANSi where outer AnsiPrintFrame shows title/CUPS status)
        RowLayout {
            visible: !PrinterStyle.isAnsi
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(root.compact ? 4 : 6 * root.d)
            Layout.rightMargin: Math.round(4 * root.d)
            Layout.topMargin: Math.round(4 * root.d)
            Layout.bottomMargin: Math.round(6 * root.d)
            spacing: Math.round(9 * root.d)

            PrintSquircle {
                visible: !PrinterStyle.isAnsi
                Layout.preferredWidth: Math.round(32 * root.d)
                Layout.preferredHeight: Math.round(32 * root.d)
                glyph: "print"
                tint: PrinterState.health?.cupsRunning ? PrinterStyle.accent : PrinterStyle.danger
            }

            ColumnLayout {
                visible: !root.compact
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: PrinterStyle.say("iNiRPrint")
                    color: PrinterStyle.isAnsi ? PrinterStyle.accent : PrinterStyle.text
                    font.family: PrinterStyle.fontTitle
                    font.pixelSize: PrinterStyle.typeBody
                    font.weight: PrinterStyle.weight(Font.Bold)
                }

                RowLayout {
                    spacing: Math.round(4 * root.d)

                    Rectangle {
                        width: Math.round(6 * root.d)
                        height: width
                        radius: PrinterStyle.pillRadius(width)
                        color: PrinterState.health?.cupsRunning ? PrinterStyle.success : PrinterStyle.danger
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: PrinterStyle.say(PrinterState.health?.cupsRunning ? Translation.tr("CUPS online") : Translation.tr("CUPS offline"))
                        color: PrinterStyle.subtext
                        font.family: PrinterStyle.fontMain
                        font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    }
                }
            }
        }

        // Primary Navigation Rail
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(3 * root.d)

            Repeater {
                model: root.navItems

                delegate: MouseArea {
                    id: navItem
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: PrinterState.activePage === navItem.modelData.id

                    Layout.fillWidth: true
                    implicitHeight: Math.round((PrinterStyle.isAnsi ? 30 : 38) * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PrinterState.setPage(navItem.modelData.id)

                    Rectangle {
                        anchors.fill: parent
                        radius: PrinterStyle.isAnsi ? 0 : (PrinterStyle.isNihil ? Math.round(height / 2) : PrinterStyle.radiusTile)
                        color: navItem.isCurrent
                            ? PrinterStyle.accentFill
                            : (navItem.containsMouse ? PrinterStyle.fillHover : "transparent")
                        Behavior on color { ColorAnimation { duration: PrinterStyle.feedbackDuration } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round((root.compact ? 0 : (PrinterStyle.isAnsi ? 8 : 12)) * root.d)
                        anchors.rightMargin: Math.round((root.compact ? 0 : (PrinterStyle.isAnsi ? 8 : 10)) * root.d)
                        spacing: Math.round((PrinterStyle.isAnsi ? 6 : 10) * root.d)

                        Text {
                            visible: PrinterStyle.isAnsi
                            Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                            Layout.fillWidth: root.compact
                            horizontalAlignment: Text.AlignHCenter
                            text: `[${navItem.index + 1}]`
                            textFormat: Text.PlainText
                            color: navItem.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.accent
                            font.family: PrinterStyle.fontMono
                            font.pixelSize: PrinterStyle.typeCaption
                            font.weight: navItem.isCurrent ? Font.Bold : Font.Normal
                            renderType: Text.NativeRendering
                        }

                        MaterialSymbol {
                            visible: !PrinterStyle.isAnsi
                            Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                            Layout.fillWidth: root.compact
                            horizontalAlignment: Text.AlignHCenter
                            text: navItem.modelData.glyph
                            iconSize: Math.round(18 * root.d)
                            fill: navItem.isCurrent ? 1 : 0
                            color: navItem.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.subtext
                        }

                        StyledText {
                            visible: !root.compact
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: PrinterStyle.say(navItem.modelData.label)
                            color: navItem.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.text
                            font.family: PrinterStyle.fontMain
                            font.pixelSize: PrinterStyle.typeMeta
                            font.weight: PrinterStyle.weight(navItem.isCurrent ? Font.Bold : Font.Medium)
                        }

                        Rectangle {
                            visible: !root.compact && Boolean(navItem.modelData.showBadge)
                            implicitWidth: badgeTxt.implicitWidth + Math.round(10 * root.d)
                            implicitHeight: Math.round(18 * root.d)
                            radius: PrinterStyle.pillRadius(height)
                            color: navItem.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.fillHover

                            StyledText {
                                id: badgeTxt
                                anchors.centerIn: parent
                                text: String(navItem.modelData.badge)
                                color: navItem.isCurrent ? PrinterStyle.accentFill : PrinterStyle.subtext
                                font.family: PrinterStyle.fontNumbers
                                font.pixelSize: Math.max(9, Math.round(9.5 * root.d))
                                font.weight: PrinterStyle.weight(Font.Bold)
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // Bottom CTA: Connect / Add Printer
        MouseArea {
            id: addBtn
            readonly property bool isCurrent: PrinterState.activePage === "connect"
            Layout.fillWidth: true
            implicitHeight: Math.round(38 * root.d)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: PrinterState.setPage("connect")

            Rectangle {
                anchors.fill: parent
                radius: PrinterStyle.isAnsi ? 0 : (PrinterStyle.isNihil ? Math.round(height / 2) : PrinterStyle.radiusTile)
                color: addBtn.isCurrent
                    ? PrinterStyle.accentFill
                    : (addBtn.containsMouse ? PrinterStyle.fillHover : (PrinterStyle.isAnsi ? "transparent" : PrinterStyle.formPlate))
                border.width: addBtn.isCurrent ? 0 : 1
                border.color: PrinterStyle.plateEdge
                Behavior on color { ColorAnimation { duration: PrinterStyle.feedbackDuration } }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round((root.compact ? 0 : (PrinterStyle.isAnsi ? 8 : 12)) * root.d)
                anchors.rightMargin: Math.round((root.compact ? 0 : (PrinterStyle.isAnsi ? 8 : 12)) * root.d)
                spacing: Math.round((PrinterStyle.isAnsi ? 6 : 8) * root.d)

                Text {
                    visible: PrinterStyle.isAnsi
                    Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                    Layout.fillWidth: root.compact
                    horizontalAlignment: Text.AlignHCenter
                    text: "[+]"
                    textFormat: Text.PlainText
                    color: addBtn.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.accent
                    font.family: PrinterStyle.fontMono
                    font.pixelSize: PrinterStyle.typeCaption
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }

                MaterialSymbol {
                    visible: !PrinterStyle.isAnsi
                    Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                    Layout.fillWidth: root.compact
                    horizontalAlignment: Text.AlignHCenter
                    text: "add"
                    iconSize: Math.round(18 * root.d)
                    color: addBtn.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.accent
                }

                StyledText {
                    visible: !root.compact
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: PrinterStyle.say(Translation.tr("Connect printer"))
                    color: addBtn.isCurrent ? PrinterStyle.inkOnAccentFill : PrinterStyle.text
                    font.family: PrinterStyle.fontMain
                    font.pixelSize: PrinterStyle.typeMeta
                    font.weight: PrinterStyle.weight(Font.DemiBold)
                }
            }
        }
    }
}
