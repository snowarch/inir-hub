pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "I18n.js" as T
import "HistoryMath.js" as H

GridLayout {
    id: root
    required property var model
    readonly property var days: H.monthGrid(root.model.monthDay, root.model.journalDays, root.model.todayKey)
    readonly property var visibleDays: root.days.filter(v => v.inMonth && !v.future)
    readonly property var summary: H.stats(root.visibleDays, root.model.goalMl)
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property date monthDate: H.date(root.model.monthDay)
    columns: width < 690 ? 1 : 2
    columnSpacing: 10
    rowSpacing: 10
    HistoryPanel {
            theme: root.model
        accent: root.model.good
        Layout.fillWidth: true
        Layout.preferredWidth: 450
        Layout.alignment: Qt.AlignTop
        RowLayout {
            Layout.fillWidth: true
            StyledText { font.family: Appearance.font.family.reading;
                Layout.fillWidth: true
                text: T.tr(root.monthNames[root.monthDate.getMonth()], root.model.language) + " " + root.monthDate.getFullYear()
                font.pixelSize: Appearance.font.pixelSize.large
                font.weight: Font.Bold
                color: root.model.ink
            }
            HistoryAction { theme: root.model; accent: root.model.water; variant: "navigation"; iconName: "chevron_left"; caption: ""; Accessible.name: T.tr("Previous month", root.model.language); enabled: root.model.monthDay > H.monthStart(root.model.earliest); onClicked: { root.model.monthDay = H.moveMonth(root.model.monthDay, -1); root.model.calendarDay = root.model.monthDay } }
            HistoryAction { theme: root.model; accent: root.model.water; variant: "navigation"; caption: T.tr("Today", root.model.language); onClicked: { root.model.monthDay = H.monthStart(root.model.todayKey); root.model.calendarDay = root.model.todayKey } }
            HistoryAction { theme: root.model; accent: root.model.water; variant: "navigation"; iconName: "chevron_right"; caption: ""; Accessible.name: T.tr("Next month", root.model.language); enabled: root.model.monthDay < H.monthStart(root.model.todayKey); onClicked: { root.model.monthDay = H.moveMonth(root.model.monthDay, 1); root.model.calendarDay = root.model.monthDay } }
        }
        StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("{total} logged · {count}/{elapsed} days logged · Current goal {goal}", root.model.language, { total: H.amount(root.summary.total, root.model.language), count: root.summary.logged, elapsed: root.visibleDays.length, goal: H.amount(root.model.goalMl, root.model.language) }); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
        GridLayout {
            id: calendarGrid
            Layout.fillWidth: true
            columns: 7
            columnSpacing: 3
            rowSpacing: 3
            Repeater {
                model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                delegate: StyledText { font.family: Appearance.font.family.reading;
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: T.tr(modelData, root.model.language)
                    color: root.model.muted
                    font.pixelSize: Appearance.font.pixelSize.small
                }
            }
            Repeater {
                model: root.days
                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    readonly property real ratio: Math.min(1, modelData.ml / Math.max(1, root.model.goalMl))
                    function opaque(value: color): color { return Qt.rgba(value.r, value.g, value.b, 1) }
                    readonly property color ink: ColorUtils.ensureReadable(opaque(root.model.readable(root.model.ink, root.model.plotBase)), color, 4.5)
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    Layout.preferredWidth: 48
                    radius: Appearance.rounding.small
                    color: !modelData.inMonth || modelData.future ? "transparent" : ratio === 0 ? cell.opaque(root.model.plotBase) : ColorUtils.mix(cell.opaque(root.model.plotBase), cell.opaque(ratio >= 1 ? root.model.good : root.model.water), 1 - Math.max(0.10, ratio * 0.50))
                    activeFocusOnTab: modelData.inMonth && !modelData.future
                    border.width: !modelData.inMonth || modelData.future ? 0 : modelData.day === root.model.calendarDay || activeFocus ? 2 : 1
                    border.color: modelData.day === root.model.calendarDay || activeFocus ? ColorUtils.ensureReadable(root.model.water, cell.color, 3.0) : root.model.tint(cell.color, root.model.ink, 0.12)
                    Accessible.role: Accessible.Button
                    Accessible.name: H.dateLabel(modelData.day, root.model.language, false) + " · " + H.amount(modelData.ml, root.model.language)
                    Accessible.onPressAction: if (cell.modelData.inMonth && !cell.modelData.future) root.model.calendarDay = cell.modelData.day
                    Keys.onReturnPressed: if (cell.modelData.inMonth && !cell.modelData.future) root.model.calendarDay = cell.modelData.day
                    Keys.onSpacePressed: if (cell.modelData.inMonth && !cell.modelData.future) root.model.calendarDay = cell.modelData.day
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 4
                        spacing: 1
                        StyledText { font.family: Appearance.font.family.reading;
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: H.date(cell.modelData.day).getDate()
                            color: cell.modelData.inMonth && !cell.modelData.future ? cell.ink : root.model.muted
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.weight: Font.DemiBold
                        }
                        StyledText { font.family: Appearance.font.family.reading;
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: cell.modelData.ml > 0 ? H.amount(cell.modelData.ml, root.model.language) : "—"
                            color: cell.ink
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            elide: Text.ElideRight
                            visible: cell.modelData.inMonth && !cell.modelData.future
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: cell.modelData.inMonth && !cell.modelData.future
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { cell.forceActiveFocus(); root.model.calendarDay = cell.modelData.day }
                    }
                }
            }
        }
        StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("Stronger color = higher share of your current personal goal.", root.model.language); color: root.model.muted; font.pixelSize: Appearance.font.pixelSize.smaller; wrapMode: Text.WordWrap }
    }
    HistoryDayDetail { model: root.model; selectedDay: root.model.calendarDay; Layout.alignment: Qt.AlignTop; Layout.preferredWidth: 270 }
}
