pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import "HistoryMath.js" as H

FloatingWindow {
    id: root
    required property var journalDays
    required property int goalMl
    property string sourceOutput: ""
    required property date today
    readonly property string todayKey: H.key(today)
    property int period: 7
    property int page: 0
    property string endDay: todayKey
    property string selectedDay: todayKey
    property string monthDay: H.monthStart(todayKey)
    property string calendarDay: todayKey
    readonly property string earliest: Object.keys(journalDays).filter(key => H.total(journalDays, key) > 0).sort()[0] ?? todayKey
    property bool waterPalette: false
    // Manual Water mode is explicitly opt-in. The default derives every role from native tokens.
    function opaque(value: color): color { return Qt.rgba(value.r, value.g, value.b, 1) }
    function readable(value: color, surface: color): color { return ColorUtils.ensureReadable(opaque(value), surface, 4.5) }
    function tint(surface: color, accent: color, strength: real): color { return opaque(ColorUtils.mix(surface, accent, 1 - strength)) }
    // Base tokens represent the intended opaque surfaces; Layer1/2 are solved overlay RGB
    // and may be intensely saturated when transparency is high. Never strip their alpha.
    readonly property color neutralBase: opaque(Appearance.colors.colLayer0Base.a > 0 ? Appearance.colors.colLayer0Base : Appearance.m3colors.m3background)
    readonly property color backdrop: waterPalette ? tint(neutralBase, water, 0.025) : neutralBase
    readonly property color panelBase: tint(opaque(Appearance.colors.colLayer1Base), opaque(Appearance.colors.colLayer2Base), 0.46)
    readonly property color plotBase: opaque(Appearance.colors.colLayer2Base)
    readonly property color controlBase: tint(panelBase, plotBase, 0.60)
    readonly property color water: readable(waterPalette ? "#65cce7" : Appearance.colors.colPrimary, panelBase) // literal: opt-in manual Water palette
    readonly property color good: readable(waterPalette ? "#65d2a3" : Appearance.colors.colSuccess, panelBase) // literal: opt-in manual Water palette
    readonly property color amber: readable(waterPalette ? "#f5b879" : Appearance.colors.colWarning, panelBase) // literal: opt-in manual Water palette
    readonly property color violet: readable(waterPalette ? "#b0a0ff" : Appearance.colors.colTertiary, panelBase) // literal: opt-in manual Water palette
    readonly property color negative: readable(Appearance.colors.colError, panelBase)
    readonly property color ink: readable(Appearance.m3colors.m3onSurface, panelBase)
    readonly property color muted: readable(tint(ink, panelBase, 0.31), panelBase)
    property bool historyBusy: false
    property string historyNotice: ""
    signal removeRequested(string day, int index, string timestamp, int ml, string entryId)
    signal dismissed()
    title: Translation.tr("Hydration · History") + (root.sourceOutput.length ? " · " + root.sourceOutput : "")
    // Match the native surface, not another app or another output's widget.
    readonly property var niriWindow: (NiriService.windows ?? []).find(w => w.title === root.title && Number(w.pid) === Quickshell.processId) ?? null
    readonly property bool historyVisible: root.visible && (!root.niriWindow || (!root.niriWindow.is_minimized &&
        (NiriService.allWorkspaces ?? []).some(ws => ws.id === root.niriWindow.workspace_id && ws.is_active)))
    property bool activationPending: true
    function bringToCurrentWorkspace(): void {
        const target = (NiriService.allWorkspaces ?? []).find(ws => ws.is_active && ws.output === root.sourceOutput)
            ?? (NiriService.allWorkspaces ?? []).find(ws => ws.is_focused)
        const surface = root.niriWindow
        if (!surface) { root.activationPending = true; return }
        root.activationPending = false
        if (target && surface.workspace_id !== target.id)
            NiriService.moveWindowToWorkspaceById(surface.id, target.id, true)
        NiriService.focusWindow(surface.id)
    }
    onNiriWindowChanged: if (root.niriWindow && root.activationPending) root.bringToCurrentWorkspace()
    visible: true
    implicitWidth: 850
    implicitHeight: Object.keys(journalDays).some(day => H.total(journalDays, day) > 0) ? 650 : 630
    minimumSize: Qt.size(420, 400)
    color: root.backdrop
    onClosed: dismissTimer.restart()

    // Unloading the LazyLoader inside a close-button handler destroys its sender.
    Timer {
        id: dismissTimer
        interval: 0
        repeat: false
        onTriggered: root.dismissed()
    }

    function changePeriod(size: int): void {
        root.period = size
        root.endDay = root.todayKey
        root.selectedDay = root.todayKey
    }
    function navigate(step: int): void {
        const newEnd = H.shift(root.endDay, step * root.period)
        root.endDay = newEnd > root.todayKey ? root.todayKey : newEnd
        root.selectedDay = root.endDay
    }

    // Escape first cancels the visible page's pending removal, then closes the window.
    Shortcut {
        sequence: "Escape"
        enabled: root.visible
        onActivated: {
            if (pageLoader.item?.cancelPendingRemoval?.()) return
            dismissTimer.restart()
        }
    }
    onPageChanged: scroll.contentY = 0

    ColumnLayout {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        height: implicitHeight
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.preferredWidth: 42; Layout.preferredHeight: 42
                radius: Appearance.rounding.large
                color: root.tint(root.panelBase, root.water, 0.14)
                MaterialSymbol { anchors.centerIn: parent; text: "water_drop"; fill: 1; iconSize: Appearance.font.pixelSize.huge; color: root.readable(root.water, parent.color) }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText { Layout.fillWidth: true; text: Translation.tr("Your hydration"); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; color: root.readable(root.ink, root.backdrop); elide: Text.ElideRight }
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: Translation.tr("Wellbeing · Personal history"); color: root.readable(root.muted, root.backdrop); font.pixelSize: Appearance.font.pixelSize.small; elide: Text.ElideRight }
            }
            HistoryAction { theme: root; variant: "quiet"; accent: root.water; iconName: "close"; Accessible.name: Translation.tr("Close"); onClicked: dismissTimer.restart() }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: tabs.implicitHeight + 10
            radius: Appearance.rounding.large
            border.width: 1
            border.color: root.tint(root.panelBase, root.ink, 0.12)
            color: root.panelBase
            RowLayout {
                id: tabs
                anchors.fill: parent
                anchors.margins: 5
                spacing: 3
                Repeater {
                    model: [Translation.tr("Overview"), Translation.tr("Calendar"), Translation.tr("Trends")]
                    delegate: HistoryAction {
                        theme: root
                        variant: "segment"
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 120
                        caption: modelData
                        accent: root.water
                        iconName: root.width > 540 ? ["dashboard", "calendar_month", "monitoring"][index] : ""
                        selected: root.page === index
                        onClicked: root.page = index
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.page !== 1
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: periods.implicitHeight + 8
                radius: Appearance.rounding.large
                color: root.panelBase
                border.width: 1
                border.color: root.tint(root.panelBase, root.ink, 0.12)
                RowLayout {
                    id: periods
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 2
                    Repeater {
                        model: [7, 30, 90]
                        delegate: HistoryAction {
                            theme: root
                            variant: "segment"
                            required property int modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 80
                            caption: Translation.tr("%1 days").arg(modelData)
                            accent: root.water
                            selected: root.period === modelData
                            onClicked: root.changePeriod(modelData)
                        }
                    }
                }
            }
            Rectangle {
                Layout.preferredWidth: dates.implicitWidth + 8
                implicitHeight: dates.implicitHeight + 8
                radius: Appearance.rounding.large
                color: root.panelBase
                border.width: 1
                border.color: root.tint(root.panelBase, root.ink, 0.12)
                RowLayout {
                    id: dates
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 2
                    HistoryAction { theme: root; variant: "navigation"; iconName: "chevron_left"; Accessible.name: Translation.tr("Previous period"); enabled: H.shift(root.endDay, 1 - root.period) > root.earliest; onClicked: root.navigate(-1) }
                    HistoryAction { theme: root; variant: "navigation"; caption: Translation.tr("Today"); iconName: root.width > 650 ? "today" : ""; onClicked: { root.endDay = root.todayKey; root.selectedDay = root.todayKey } }
                    HistoryAction { theme: root; variant: "navigation"; iconName: "chevron_right"; Accessible.name: Translation.tr("Next period"); enabled: root.endDay < root.todayKey; onClicked: root.navigate(1) }
                }
            }
        }
        StyledText { font.family: Appearance.font.family.reading;
            Layout.fillWidth: true
            visible: root.page !== 1
            text: H.dateLabel(H.shift(root.endDay, 1 - root.period), Qt.locale(), false) + " — " + H.dateLabel(root.endDay, Qt.locale(), false)
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.readable(root.muted, root.backdrop)
        }
    }
    Flickable {
        id: scroll
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 10
        anchors.bottomMargin: 16
        clip: true
        contentWidth: width
        contentHeight: pageLoader.height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        Loader {
            id: pageLoader
            width: Math.max(0, scroll.width - 14)
            height: item ? item.implicitHeight : 0
            sourceComponent: root.page === 0 ? overview : root.page === 1 ? calendar : trends
        }
    }
    Component { id: overview; HistoryOverview { model: root } }
    Component { id: calendar; HistoryCalendar { model: root } }
    Component { id: trends; HistoryTrends { model: root } }
}
