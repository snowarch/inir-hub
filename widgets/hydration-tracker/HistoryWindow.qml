pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import "I18n.js" as T
import "HistoryMath.js" as H

FloatingWindow {
    id: root
    required property var journalDays
    required property int goalMl
    required property string language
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
    title: T.tr("Hydration · History", language)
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
                StyledText { Layout.fillWidth: true; text: T.tr("Your hydration", root.language); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; color: root.readable(root.ink, root.backdrop); elide: Text.ElideRight }
                StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: T.tr("Wellbeing · Personal history", root.language); color: root.readable(root.muted, root.backdrop); font.pixelSize: Appearance.font.pixelSize.small; elide: Text.ElideRight }
            }
            HistoryAction { theme: root; variant: "quiet"; accent: root.water; iconName: "close"; Accessible.name: T.tr("Close", root.language); onClicked: dismissTimer.restart() }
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
                    model: ["Overview", "Calendar", "Trends"]
                    delegate: HistoryAction {
                        theme: root
                        variant: "segment"
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 120
                        caption: T.tr(modelData, root.language)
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
                            caption: T.tr("{count} days", root.language, { count: modelData })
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
                    HistoryAction { theme: root; variant: "navigation"; iconName: "chevron_left"; Accessible.name: T.tr("Previous period", root.language); enabled: H.shift(root.endDay, 1 - root.period) > root.earliest; onClicked: root.navigate(-1) }
                    HistoryAction { theme: root; variant: "navigation"; caption: T.tr("Today", root.language); iconName: root.width > 650 ? "today" : ""; onClicked: { root.endDay = root.todayKey; root.selectedDay = root.todayKey } }
                    HistoryAction { theme: root; variant: "navigation"; iconName: "chevron_right"; Accessible.name: T.tr("Next period", root.language); enabled: root.endDay < root.todayKey; onClicked: root.navigate(1) }
                }
            }
        }
        StyledText { font.family: Appearance.font.family.reading;
            Layout.fillWidth: true
            visible: root.page !== 1
            text: H.dateLabel(H.shift(root.endDay, 1 - root.period), root.language, false) + " — " + H.dateLabel(root.endDay, root.language, false)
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
