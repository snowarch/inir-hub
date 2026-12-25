pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets
import "I18n.js" as T
import "HistoryMath.js" as H

HistoryPanel {
    id: root
    required property var model
    theme: root.model
    accent: root.totalMl >= root.model.goalMl ? root.model.good : root.model.water
    property string selectedDay: root.model.selectedDay
    readonly property var rows: H.entries(root.model.journalDays, root.selectedDay).map((entry, index) => ({ index, ml: Number(entry.ml), time: String(entry.time), entryId: String(entry.id ?? "") })).reverse()
    readonly property int totalMl: H.total(root.model.journalDays, root.selectedDay)
    property var pending: null
    onSelectedDayChanged: { pending = null; if (intakeList) intakeList.positionViewAtBeginning() }
    onRowsChanged: pending = null
    Layout.fillWidth: true

    Text { Layout.fillWidth: true; text: H.dateLabel(root.selectedDay, root.model.language, false); color: root.model.ink; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.DemiBold; renderType: Text.NativeRendering }
    StyledText { Layout.fillWidth: true; text: H.amount(root.totalMl, root.model.language); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; color: root.accent }
    StyledText { font.family: Appearance.font.family.reading;
        Layout.fillWidth: true
        text: T.tr("{count} intakes · {percent}% of current goal", root.model.language, { count: root.rows.length, percent: Math.round(root.totalMl * 100 / Math.max(1, root.model.goalMl)) })
        color: root.model.muted
        font.pixelSize: Appearance.font.pixelSize.small
        wrapMode: Text.WordWrap
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 6
        radius: Appearance.rounding.full
        color: root.model.tint(root.model.plotBase, root.model.ink, 0.08)
        Rectangle { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; visible: root.totalMl > 0; height: parent.height; width: parent.width * Math.min(1, root.totalMl / Math.max(1, root.model.goalMl)); radius: parent.radius; color: root.accent }
    }
    StyledText { font.family: Appearance.font.family.reading;
        Layout.fillWidth: true
        visible: root.rows.length === 0
        text: T.tr("No intakes this day", root.model.language)
        color: root.model.muted
        font.pixelSize: Appearance.font.pixelSize.normal
        wrapMode: Text.WordWrap
    }
    Rectangle {
        Layout.fillWidth: true
        visible: root.pending !== null
        implicitHeight: confirmContent.implicitHeight + 16
        color: root.model.plotBase
        radius: Appearance.rounding.small
        ColumnLayout {
            id: confirmContent
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6
            StyledText { font.family: Appearance.font.family.reading;
                Layout.fillWidth: true
                text: root.pending ? T.tr("Remove {amount} at {time}?", root.model.language, { amount: H.amount(root.pending.ml, root.model.language), time: H.timeLabel(root.pending.time) }) : ""
                wrapMode: Text.WordWrap
                color: root.model.readable(root.model.ink, root.model.plotBase)
            }
            RowLayout {
                Layout.fillWidth: true
                HistoryAction { theme: root.model; variant: "quiet"; Layout.fillWidth: true; caption: T.tr("Cancel", root.model.language); onClicked: root.pending = null }
                HistoryAction {
                    theme: root.model
                    Layout.fillWidth: true
                    caption: T.tr("Remove", root.model.language)
                    variant: "destructive"
                    accent: root.model.negative
                    iconName: "delete_outline"
                    enabled: !root.model.historyBusy && root.pending !== null
                    onClicked: {
                        const entry = root.pending
                        if (!entry || entry.day !== root.selectedDay || root.model.historyBusy) return
                        const current = H.entries(root.model.journalDays, entry.day)[entry.index]
                        if (!current || Number(current.ml) !== entry.ml || String(current.time) !== entry.time || String(current.id ?? "") !== entry.entryId) {
                            root.pending = null
                            return
                        }
                        root.pending = null
                        root.model.removeRequested(entry.day, entry.index, entry.time, entry.ml, entry.entryId)
                    }
                }
            }
        }
    }
    StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; visible: root.model.historyNotice.length > 0; text: T.tr(root.model.historyNotice, root.model.language); color: root.model.muted; wrapMode: Text.WordWrap }
    ListView {
        id: intakeList
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(root.rows.length * 49, 245)
        visible: root.rows.length > 0
        clip: true
        spacing: 5
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: Rectangle {
            id: entryRow
            required property var modelData
            width: Math.max(0, intakeList.width - 12)
            height: 44
            radius: Appearance.rounding.small
            color: root.model.plotBase
            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 4
                MaterialSymbol { text: "schedule"; iconSize: Appearance.font.pixelSize.large; color: root.model.water }
                StyledText { Layout.fillWidth: true; text: H.timeLabel(entryRow.modelData.time); color: root.model.readable(root.model.ink, root.model.plotBase); font.family: Appearance.font.family.numbers; font.pixelSize: Appearance.font.pixelSize.normal }
                StyledText { text: "+" + H.amount(entryRow.modelData.ml, root.model.language); color: root.model.water; font.family: Appearance.font.family.numbers; font.pixelSize: Appearance.font.pixelSize.normal; font.weight: Font.DemiBold }
                HistoryAction {
                    theme: root.model
                    iconName: "delete_outline"
                    variant: "quiet"
                    accent: root.model.negative
                    Accessible.name: T.tr("Remove intake", root.model.language) + " · " + H.timeLabel(entryRow.modelData.time)
                    enabled: !root.model.historyBusy && root.pending === null
                    onClicked: root.pending = { day: root.selectedDay, index: entryRow.modelData.index, time: entryRow.modelData.time, ml: entryRow.modelData.ml, entryId: entryRow.modelData.entryId }
                }
            }
        }
    }
}
