pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "HistoryMath.js" as H

ColumnLayout {
    id: root
    required property var model
    readonly property var values: H.series(root.model.journalDays, root.model.endDay, root.model.period)
    readonly property var summary: H.stats(values, root.model.goalMl)
    readonly property var prior: H.stats(H.series(root.model.journalDays, H.shift(root.model.endDay, -root.model.period), root.model.period), root.model.goalMl)
    readonly property var moving: H.rolling(root.model.journalDays, root.values)
    readonly property int ceiling: H.chartCeiling(root.moving, root.model.goalMl)
    readonly property var slots: H.slots(root.model.journalDays, root.values)
    readonly property real change: prior.total > 0 ? (summary.total - prior.total) * 100 / prior.total : 0
    spacing: 9

    GridLayout {
        Layout.fillWidth: true
        columns: root.width < 540 ? 1 : 3
        uniformCellWidths: true
        columnSpacing: 8
        rowSpacing: 8
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Consistency")
            value: Math.round(root.summary.logged * 100 / root.model.period) + "%"
            description: Translation.tr("%1/%2 days logged").arg(root.summary.logged).arg(root.model.period)
            glyph: "calendar_month"
            accent: root.model.violet
        }
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Current streak")
            value: String(H.streak(root.model.journalDays, root.model.todayKey, root.model.goalMl))
            description: Translation.tr("Consecutive days at current goal, through today or yesterday")
            glyph: "local_fire_department"
            accent: root.model.amber
        }
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Comparison")
            value: root.prior.total > 0 ? (root.change >= 0 ? "+" : "") + Math.round(root.change) + "%" : "—"
            description: root.prior.total > 0 ? Translation.tr("%1 vs %2 in the previous period").arg(H.amount(root.summary.total, Qt.locale())).arg(H.amount(root.prior.total, Qt.locale())) : Translation.tr("No intakes in previous period")
            glyph: "compare_arrows"
            accent: root.prior.total > 0 && root.change < 0 ? root.model.negative : root.model.water
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width < 690 ? 1 : 2
        columnSpacing: 10
        rowSpacing: 10
        HistoryPanel {
            theme: root.model
            Layout.fillWidth: true
            Layout.preferredWidth: 450
            Layout.alignment: Qt.AlignTop
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Weekly trend"); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.Bold; color: root.model.ink }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("7-day moving average; days without logs count as zero."); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 180
                spacing: 5
                Column {
                    Layout.alignment: Qt.AlignTop
                    height: plot.height
                    StyledText { font.family: Appearance.font.family.reading; text: H.amount(root.ceiling, Qt.locale()); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller }
                    Item { width: 1; height: Math.max(0, plot.height - 2 * Appearance.font.pixelSize.small - 8) }
                    StyledText { font.family: Appearance.font.family.reading; text: "0 ml"; color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller }
                }
                Item {
                    id: chartArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Item {
                        id: plot
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Appearance.font.pixelSize.small + 5
                        clip: true
                        Rectangle { anchors.fill: parent; radius: Appearance.rounding.small; color: root.model.plotBase }
                        Repeater {
                            model: 4
                            delegate: Rectangle {
                                required property int index
                                y: plot.height * index / 4
                                width: plot.width
                                height: 1
                                color: ColorUtils.applyAlpha(root.model.readable(root.model.ink, root.model.plotBase), 0.15)
                            }
                        }
                        Repeater {
                            model: Math.ceil(plot.width / 12)
                            delegate: Rectangle {
                                required property int index
                                x: index * 12; width: 7; height: 1.5
                                y: Math.min(plot.height - height, Math.max(0, plot.height * (1 - root.model.goalMl / root.ceiling)))
                                color: root.model.amber; z: 2
                            }
                        }
                        Repeater {
                            model: Math.max(0, root.moving.length - 1)
                            delegate: Rectangle {
                                id: segment
                                visible: !root.moving.every(v => v.ml === 0)
                                required property int index
                                readonly property real dx: plot.width / Math.max(1, root.moving.length - 1)
                                readonly property real dy: plot.height * (Math.min(root.moving[index].ml, root.ceiling) - Math.min(root.moving[index + 1].ml, root.ceiling)) / root.ceiling
                                x: index * dx
                                y: Math.max(1, Math.min(plot.height - 1, plot.height * (1 - Math.min(root.moving[index].ml, root.ceiling) / root.ceiling)))
                                width: Math.sqrt(dx * dx + dy * dy)
                                height: 2
                                radius: 1
                                color: root.model.violet
                                rotation: Math.atan2(dy, dx) * 180 / Math.PI
                                transformOrigin: Item.Left
                            }
                        }
                        Repeater {
                            model: root.moving
                            delegate: Rectangle {
                                required property int index
                                required property var modelData
                                visible: modelData.ml > root.ceiling
                                x: Math.max(0, Math.min(plot.width - width, plot.width * index / Math.max(1, root.moving.length - 1) - width / 2))
                                y: 1
                                width: 5; height: 5; radius: 2
                                color: root.model.good
                            }
                        }
                        StyledText { anchors.centerIn: parent; visible: root.moving.every(v => v.ml === 0); text: Translation.tr("No records for this trend"); color: root.model.readable(root.model.muted, root.model.plotBase); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; z: 3 }
                    }
                    Repeater {
                        model: root.moving
                        delegate: StyledText { font.family: Appearance.font.family.reading;
                            required property int index
                            required property var modelData
                            visible: index === root.moving.length - 1 || index % Math.ceil(root.moving.length / 5) === 0
                            x: Math.max(0, Math.min(chartArea.width - width, plot.width * index / Math.max(1, root.moving.length - 1) - width / 2))
                            anchors.bottom: chartArea.bottom
                            text: H.dateLabel(modelData.day, Qt.locale(), true)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: root.model.muted
                        }
                    }
                }
            }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; visible: H.capped(root.moving, root.ceiling); text: Translation.tr("Chart capped at %1; higher values are marked. Totals remain exact.").arg(H.amount(root.ceiling, Qt.locale())); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            RowLayout {
                Layout.fillWidth: true
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("━ Moving average"); color: root.model.violet; font.pixelSize: Appearance.font.pixelSize.smaller }
                StyledText { font.family: Appearance.font.family.reading; text: Translation.tr("┄ Current goal"); color: root.model.amber; font.pixelSize: Appearance.font.pixelSize.smaller }
            }
        }
        HistoryPanel {
            theme: root.model
            Layout.fillWidth: true
            Layout.preferredWidth: 270
            Layout.alignment: Qt.AlignTop
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Intake by time of day"); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.Bold; color: root.model.ink }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Volume logged by local time slot."); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            Repeater {
                model: [Translation.tr("Early morning · 00–06"), Translation.tr("Morning · 06–12"), Translation.tr("Afternoon · 12–18"), Translation.tr("Evening · 18–24")]
                delegate: ColumnLayout {
                    id: timeRow
                    required property int index
                    required property string modelData
                    readonly property real ratio: root.slots.total > 0 ? root.slots.amounts[index] / root.slots.total : 0
                    readonly property color ink: [root.model.violet, root.model.good, root.model.water, root.model.amber][index]
                    Layout.fillWidth: true
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: timeRow.modelData; color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
                        StyledText { font.family: Appearance.font.family.reading; text: H.amount(root.slots.amounts[timeRow.index], Qt.locale()) + " · " + Math.round(timeRow.ratio * 100) + "%"; color: timeRow.ink; font.pixelSize: Appearance.font.pixelSize.small }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        color: root.model.tint(root.model.plotBase, root.model.ink, 0.08)
                        radius: Appearance.rounding.full
                        Rectangle { anchors.left: parent.left; visible: timeRow.ratio > 0; height: parent.height; width: parent.width * timeRow.ratio; color: timeRow.ink; radius: parent.radius }
                    }
                }
            }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: root.slots.invalid > 0 ? Translation.tr("%1 intakes with invalid times excluded.").arg(root.slots.invalid) : root.slots.total === 0 ? Translation.tr("No records in this period.") : Translation.tr("Based on local times saved in the journal."); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller; wrapMode: Text.WordWrap }
        }
    }
}
