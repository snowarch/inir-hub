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
    function cancelPendingRemoval(): bool { return dayDetail.cancelPendingRemoval() }
    readonly property var values: H.series(root.model.journalDays, root.model.endDay, root.model.period)
    readonly property var summary: H.stats(values, root.model.goalMl)
    readonly property int ceiling: H.chartCeiling(root.values, root.model.goalMl)
    spacing: 9

    GridLayout {
        Layout.fillWidth: true
        columns: root.width < 540 ? 1 : 3
        uniformCellWidths: true
        columnSpacing: 8
        rowSpacing: 8
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Period total")
            value: H.amount(root.summary.total, Qt.locale())
            description: Translation.tr("%1 days logged").arg(root.summary.logged)
            glyph: "water_drop"
            accent: root.model.water
        }
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Daily average")
            value: H.amount(root.summary.average, Qt.locale())
            description: Translation.tr("Includes days without intakes")
            glyph: "bar_chart"
            accent: root.model.violet
        }
        HistoryMetric {
            theme: root.model
            label: Translation.tr("Goal days")
            value: root.summary.completed + "/" + root.model.period
            description: Translation.tr("Out of %1 days").arg(root.model.period)
            glyph: "check_circle"
            accent: root.model.good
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
            RowLayout {
                Layout.fillWidth: true
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Daily water intake"); font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.DemiBold; color: root.model.ink }
                StyledText { font.family: Appearance.font.family.reading; text: H.dateLabel(root.model.selectedDay, Qt.locale(), true); color: root.model.water; font.pixelSize: Appearance.font.pixelSize.small }
            }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Select a bar to explore your intakes."); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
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
                        activeFocusOnTab: true
                        Keys.onLeftPressed: root.model.selectedDay = H.shift(root.model.selectedDay, -1) < root.values[0].day ? root.values[0].day : H.shift(root.model.selectedDay, -1)
                        Keys.onRightPressed: root.model.selectedDay = H.shift(root.model.selectedDay, 1) > root.model.endDay ? root.model.endDay : H.shift(root.model.selectedDay, 1)
                        Accessible.role: Accessible.Pane
                        Accessible.name: Translation.tr("Daily water intake")
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Appearance.font.pixelSize.small + 5
                        clip: true
                        Rectangle { anchors.fill: parent; radius: Appearance.rounding.small; color: root.model.plotBase; border.width: plot.activeFocus ? 2 : 0; border.color: root.model.water }
                        Repeater {
                            model: 4
                            delegate: Rectangle {
                                required property int index
                                x: 0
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
                            model: root.values
                            delegate: Item {
                                id: dayBar
                                required property int index
                                required property var modelData
                                x: plot.width * index / root.values.length
                                width: plot.width / root.values.length
                                height: plot.height
                                Rectangle {
                                    anchors.fill: parent
                                    visible: dayBar.modelData.day === root.model.selectedDay && root.summary.logged > 0
                                    color: ColorUtils.applyAlpha(root.model.water, 0.07)
                                }
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    width: Math.max(1, Math.min(42, parent.width * 0.66))
                                    visible: dayBar.modelData.ml > 0
                                    height: Math.max(2, parent.height * Math.min(dayBar.modelData.ml, root.ceiling) / root.ceiling)
                                    radius: Math.min(Appearance.rounding.verysmall, width / 2)
                                    color: dayBar.modelData.ml >= root.model.goalMl ? root.model.good : root.model.water
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: dayBar.modelData.ml >= root.model.goalMl ? root.model.good : root.model.water }
                                        GradientStop { position: 1; color: root.model.tint(root.model.plotBase, dayBar.modelData.ml >= root.model.goalMl ? root.model.good : root.model.water, 0.45) }
                                    }
                                }
                                Rectangle {
                                    visible: dayBar.modelData.ml > root.ceiling
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.topMargin: 3
                                    width: Math.max(2, Math.min(20, parent.width * 0.8))
                                    height: 4
                                    radius: 1
                                    color: root.model.readable(root.model.ink, root.model.good)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { plot.forceActiveFocus(); root.model.selectedDay = dayBar.modelData.day }
                                }
                                Accessible.role: Accessible.Button
                                Accessible.name: H.dateLabel(dayBar.modelData.day, Qt.locale(), false) + " · " + H.amount(dayBar.modelData.ml, Qt.locale())
                                Accessible.onPressAction: root.model.selectedDay = dayBar.modelData.day
                            }
                        }
                        StyledText { anchors.centerIn: parent; visible: root.summary.logged === 0; text: Translation.tr("No intakes in this period"); color: root.model.readable(root.model.muted, root.model.plotBase); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; z: 3 }
                    }
                    Repeater {
                        model: root.values
                        delegate: StyledText { font.family: Appearance.font.family.reading;
                            required property int index
                            required property var modelData
                            visible: index === root.values.length - 1 || index % Math.ceil(root.values.length / 5) === 0
                            x: Math.max(0, Math.min(chartArea.width - width, plot.width * (index + 0.5) / root.values.length - width / 2))
                            anchors.bottom: chartArea.bottom
                            text: H.dateLabel(modelData.day, Qt.locale(), true)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: root.model.muted
                        }
                    }
                }
            }
            StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; visible: H.capped(root.values, root.ceiling); text: Translation.tr("Chart capped at %1; higher values are marked. Totals remain exact.").arg(H.amount(root.ceiling, Qt.locale())); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
            RowLayout {
                Layout.fillWidth: true
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("● Water"); color: root.model.water; font.pixelSize: Appearance.font.pixelSize.smaller }
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("● Goal reached"); color: root.model.good; font.pixelSize: Appearance.font.pixelSize.smaller }
                StyledText { font.family: Appearance.font.family.reading; text: Translation.tr("┄ Current goal"); color: root.model.amber; font.pixelSize: Appearance.font.pixelSize.smaller }
            }
        }
        HistoryDayDetail { id: dayDetail; model: root.model; Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 270 }
    }
}
