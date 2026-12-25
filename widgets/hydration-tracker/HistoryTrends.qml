pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "I18n.js" as T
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
            label: T.tr("Consistency", root.model.language)
            value: Math.round(root.summary.logged * 100 / root.model.period) + "%"
            description: T.tr("{count}/{total} days logged", root.model.language, { count: root.summary.logged, total: root.model.period })
            glyph: "calendar_month"
            accent: root.model.violet
        }
        HistoryMetric {
            theme: root.model
            label: T.tr("Current streak", root.model.language)
            value: String(H.streak(root.model.journalDays, root.model.todayKey, root.model.goalMl))
            description: T.tr("Consecutive days at current goal, through today or yesterday", root.model.language)
            glyph: "local_fire_department"
            accent: root.model.amber
        }
        HistoryMetric {
            theme: root.model
            label: T.tr("Comparison", root.model.language)
            value: root.prior.total > 0 ? (root.change >= 0 ? "+" : "") + Math.round(root.change) + "%" : "—"
            description: root.prior.total > 0 ? T.tr("{total} vs {previous} in the previous period", root.model.language, { total: H.amount(root.summary.total, root.model.language), previous: H.amount(root.prior.total, root.model.language) }) : T.tr("No intakes in previous period", root.model.language)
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
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("Weekly trend", root.model.language); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.Bold; color: root.model.ink }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("7-day moving average; days without logs count as zero.", root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 180
                spacing: 5
                Column {
                    Layout.alignment: Qt.AlignTop
                    height: plot.height
                    StyledText { font.family: Appearance.font.family.reading; text: H.amount(root.ceiling, root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller }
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
                        StyledText { anchors.centerIn: parent; visible: root.moving.every(v => v.ml === 0); text: T.tr("No records for this trend", root.model.language); color: root.model.readable(root.model.muted, root.model.plotBase); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; z: 3 }
                    }
                    Repeater {
                        model: root.moving
                        delegate: StyledText { font.family: Appearance.font.family.reading;
                            required property int index
                            required property var modelData
                            visible: index === root.moving.length - 1 || index % Math.ceil(root.moving.length / 5) === 0
                            x: Math.max(0, Math.min(chartArea.width - width, plot.width * index / Math.max(1, root.moving.length - 1) - width / 2))
                            anchors.bottom: chartArea.bottom
                            text: H.dateLabel(modelData.day, root.model.language, true)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: root.model.muted
                        }
                    }
                }
            }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; visible: H.capped(root.moving, root.ceiling); text: T.tr("Chart capped at {amount}; higher values are marked. Totals remain exact.", root.model.language, { amount: H.amount(root.ceiling, root.model.language) }); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            RowLayout {
                Layout.fillWidth: true
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("━ Moving average", root.model.language); color: root.model.violet; font.pixelSize: Appearance.font.pixelSize.smaller }
                StyledText { font.family: Appearance.font.family.reading; text: T.tr("┄ Current goal", root.model.language); color: root.model.amber; font.pixelSize: Appearance.font.pixelSize.smaller }
            }
        }
        HistoryPanel {
            theme: root.model
            Layout.fillWidth: true
            Layout.preferredWidth: 270
            Layout.alignment: Qt.AlignTop
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("Intake by time of day", root.model.language); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.Bold; color: root.model.ink }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("Volume logged by local time slot.", root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            Repeater {
                model: ["Early morning · 00–06", "Morning · 06–12", "Afternoon · 12–18", "Evening · 18–24"]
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
                        StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr(timeRow.modelData, root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
                        StyledText { font.family: Appearance.font.family.reading; text: H.amount(root.slots.amounts[timeRow.index], root.model.language) + " · " + Math.round(timeRow.ratio * 100) + "%"; color: timeRow.ink; font.pixelSize: Appearance.font.pixelSize.small }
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
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: root.slots.invalid > 0 ? T.tr("{count} intakes with invalid times excluded.", root.model.language, { count: root.slots.invalid }) : root.slots.total === 0 ? T.tr("No records in this period.", root.model.language) : T.tr("Based on local times saved in the journal.", root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller; wrapMode: Text.WordWrap }
        }
    }
}
