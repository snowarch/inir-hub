pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.widgets

// The Island’s daybook: a material Bento, with a typographic clock, forecast,
// calendar and live playback. Each tile uses the same plate/light/ink as Iris.
Flickable {
    id: root
    required property var island
    readonly property real d: IrisStyle.density
    readonly property var kinds: ["weather", "profile", "clock", "calendar", "resources", "media"]
    readonly property var cards: {
        const chosen = Array.from(root.island.options?.dashboardCards ?? root.kinds)
            .filter((kind, index, all) => root.kinds.includes(kind) && all.indexOf(kind) === index)
        return chosen
    }
    readonly property bool wide: width >= Math.round(730 * root.d)
    readonly property bool composed: wide && root.cards.join() === root.kinds.join()
    readonly property var orderedCards: !root.composed && root.cards.join() === root.kinds.join() && root.columns === 2
        ? ["weather", "profile", "clock", "resources", "calendar", "media"] : root.cards
    readonly property int columns: root.composed ? 6 : width >= Math.round(540 * root.d) ? 2 : 1
    readonly property real gap: Math.round(8 * root.d)
    readonly property real cardPadding: Math.round(10 * root.d)
    readonly property real narrowPadding: Math.round(6 * root.d)
    readonly property real clockWidth: Math.ceil(Math.max(88 * root.d, 3 * IrisStyle.typeTitleLarge + 2 * root.narrowPadding))
    readonly property real maxHeight: root.island.dashboardViewportHeight ?? Math.max(160 * root.d, Math.min(440 * root.d,
        (root.island.targetScreen?.height ?? 900) - 226 * root.d))
    readonly property bool active: root.island.expanded && root.island.effectivePage === "desktop"
    property date selectedDate: root.island.dashboardSelectedDate ?? DateTime.clock.date
    function selectDate(value): void {
        if (root.island.dashboardSelectedDate !== undefined) root.island.dashboardSelectedDate = value
        else root.selectedDate = value
    }
    implicitHeight: Math.min(maxHeight, contentHeight)
    contentHeight: root.cards.length ? board.implicitHeight : Math.round(136 * root.d)
    contentWidth: width
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    IrisButton {
        visible: root.cards.length === 0
        anchors.centerIn: parent
        text: Translation.tr("Customize dashboard")
        onClicked: GlobalStates.openSettingsAt("iris", "bar/Dashboard")
    }

    function cell(kind: string, index: int): var {
        if (!root.composed) return { row: Math.floor(index / root.columns), column: index % root.columns, rows: 1, span: 1 }
        return ({ weather: { row: 0, column: 0, rows: 1, span: 2 },
            profile: { row: 0, column: 2, rows: 1, span: 3 },
            clock: { row: 1, column: 0, rows: 1, span: 1 },
            calendar: { row: 1, column: 1, rows: 1, span: 3 },
            resources: { row: 1, column: 4, rows: 1, span: 1 },
            media: { row: 0, column: 5, rows: 2, span: 1 } })[kind]
    }

    GridLayout {
        id: board
        width: root.width
        columns: root.columns
        rowSpacing: root.gap
        columnSpacing: root.gap
        Repeater {
            model: root.orderedCards
            IrisPlate {
                id: card
                required property string modelData
                required property int index
                readonly property var place: root.cell(modelData, index)
                Layout.row: place.row
                Layout.column: place.column
                Layout.rowSpan: place.rows
                Layout.columnSpan: place.span
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: !root.composed ? 1 : modelData === "media" ? 240 * root.d
                    : modelData === "clock" ? root.clockWidth : modelData === "resources" ? 82 * root.d
                    : modelData === "weather" ? 290 * root.d : modelData === "profile" ? 390 * root.d : 340 * root.d
                Layout.minimumWidth: root.composed && modelData === "clock" ? root.clockWidth
                    : root.composed && modelData === "media" ? Math.round(180 * root.d) : 0
                Layout.maximumWidth: root.composed && modelData === "clock" ? root.clockWidth
                    : root.composed && modelData === "resources" ? Math.round(96 * root.d)
                    : root.composed && modelData === "media" ? Math.round(220 * root.d) : Infinity
                implicitHeight: (content.item?.implicitHeight ?? 0) + 2 * root.cardPadding
                radius: IrisStyle.radiusCard
                color: IrisStyle.islandPlate
                // The light and edge follow the selected Iris material, rather than a new grey overlay.
                IrisBodyLight { anchors.fill: parent; radius: card.radius }
                Loader {
                    anchors.fill: parent
                    active: IrisStyle.edgeLit && root.active
                    sourceComponent: IrisGlassEdge { radius: card.radius }
                }
                Loader {
                    id: content
                    anchors.fill: parent
                    anchors.margins: card.modelData === "media" ? 0 : root.cardPadding
                    anchors.leftMargin: root.composed && (card.modelData === "clock" || card.modelData === "resources") ? root.narrowPadding : card.modelData === "media" ? 0 : root.cardPadding
                    anchors.rightMargin: anchors.leftMargin
                    sourceComponent: card.modelData === "weather" ? weather
                        : card.modelData === "profile" ? profile
                        : card.modelData === "clock" ? clock
                        : card.modelData === "calendar" ? calendar
                        : card.modelData === "resources" ? resources : media
                }
            }
        }
    }

    Component {
        id: weather
        ColumnLayout {
            id: sky
            readonly property bool ready: Weather.enabled && !String(Weather.data?.temp ?? "--").startsWith("--")
            readonly property string glyph: Weather.enabled ? Icons.getWeatherIcon(Weather.data?.wCode, Weather.isNightNow()) ?? "partly_cloudy_day" : "cloud_off"
            spacing: Math.round(4 * root.d)
            RowLayout {
                Layout.fillWidth: true
                IrisSquircle {
                    Layout.preferredWidth: Math.round(26 * root.d)
                    Layout.preferredHeight: Layout.preferredWidth
                    tint: IrisStyle.identity.sky
                    glyph: sky.glyph
                }
                IrisText {
                    Layout.fillWidth: true
                    text: Weather.enabled && Weather.showVisibleCity ? Weather.visibleCity : Translation.tr("Weather")
                    role: IrisText.Name
                    font.weight: IrisStyle.weight(Font.DemiBold)
                    elide: Text.ElideRight
                }
                IrisIconButton {
                    visible: Weather.enabled
                    implicitWidth: Math.round(26 * root.d)
                    implicitHeight: implicitWidth
                    materialIcon: "arrow_outward"
                    Accessible.name: Weather.enabled ? Translation.tr("Forecast") : Translation.tr("Set up weather")
                    onClicked: {
                        if (Weather.enabled) { root.island.page = "weather"; root.island.pinned = true }
                        else GlobalStates.openSettingsAt("iris", "sources/Weather")
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(10 * root.d)
                IrisNumber {
                    visible: sky.ready
                    text: String(Weather.data?.temp ?? "")
                    pixelSize: Math.round(IrisStyle.typeTitleLarge * 1.5)
                    weight: IrisStyle.figureWeight
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IrisText {
                        Layout.fillWidth: true
                        text: !Weather.enabled ? Translation.tr("Disabled") : sky.ready ? String(Weather.data?.description ?? "") : Translation.tr("Weather")
                        role: IrisText.Name
                        elide: Text.ElideRight
                    }
                    IrisText {
                        visible: sky.ready
                        Layout.fillWidth: true
                        text: Translation.tr("Feels like %1").arg(Weather.data?.tempFeelsLike ?? "—")
                        role: IrisText.Meta
                        elide: Text.ElideRight
                    }
                }
                IrisChip {
                    visible: !Weather.enabled
                    glyph: "settings"
                    label: Translation.tr("Set up weather")
                    labelCap: Math.max(0, Math.round(sky.width * 0.48))
                    onClicked: GlobalStates.openSettingsAt("iris", "sources/Weather")
                }
                MaterialSymbol {
                    visible: sky.ready
                    text: sky.glyph
                    fill: 1
                    iconSize: Math.round(IrisStyle.typeTitleLarge * 1.8)
                    color: IrisStyle.skyLight(sky.glyph)
                }
            }
        }
    }
    Component {
        id: profile
        RowLayout {
            spacing: Math.round(10 * root.d)
            FaceAvatar { Layout.preferredWidth: Math.round(52 * root.d); Layout.preferredHeight: Layout.preferredWidth }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(2 * root.d)
                IrisText {
                    Layout.fillWidth: true
                    text: SystemInfo.displayName || SystemInfo.username
                    role: IrisText.Title
                    elide: Text.ElideRight
                }
                IrisText {
                    Layout.fillWidth: true
                    text: Translation.tr("On for %1").arg(DateTime.uptime || "--")
                    role: IrisText.Meta
                    elide: Text.ElideRight
                }
                RowLayout {
                    IrisIconButton {
                        quiet: false
                        implicitWidth: Math.round(26 * root.d)
                        implicitHeight: implicitWidth
                        materialIcon: "tune"
                        Accessible.name: Translation.tr("Quick controls")
                        onClicked: root.island.activateNav("controls")
                    }
                    IrisIconButton {
                        quiet: false
                        implicitWidth: Math.round(26 * root.d)
                        implicitHeight: implicitWidth
                        materialIcon: "palette"
                        Accessible.name: Translation.tr("Customize dashboard")
                        onClicked: GlobalStates.openSettingsAt("iris", "bar/Dashboard")
                    }
                    IrisIconButton {
                        quiet: false
                        implicitWidth: Math.round(26 * root.d)
                        implicitHeight: implicitWidth
                        materialIcon: "power_settings_new"
                        Accessible.name: Translation.tr("Session")
                        onClicked: { root.island.expanded = false; GlobalStates.sessionOpen = true }
                    }
                }
            }
        }
    }
    Component {
        id: clock
        ColumnLayout {
            id: clockFace
            spacing: Math.round(4 * root.d)
            Item { Layout.fillHeight: true }
            IrisText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Translation.locale.toString(DateTime.clock.date, "ddd")
                role: IrisText.Meta
                elide: Text.ElideRight
            }
            IrisNumber {
                Layout.alignment: Qt.AlignHCenter
                text: Translation.locale.toString(DateTime.clock.date, "d")
                pixelSize: Math.round(IrisStyle.typeTitleLarge * (root.composed ? 1.6 : 1.2))
                color: IrisStyle.accent
            }
            Item { Layout.preferredHeight: Math.round(4 * root.d) }
            IslandStackedClock {
                visible: root.composed
                Layout.alignment: Qt.AlignHCenter
                pixelSize: Math.round(IrisStyle.typeTitleLarge * 1.35)
                color: IrisStyle.text
            }
            IrisClock {
                visible: !root.composed
                Layout.alignment: Qt.AlignHCenter
                pixelSize: Math.round(IrisStyle.typeTitleLarge * 1.4)
            }
            IrisText {
                visible: root.composed && IrisFaceData.clockParts(DateTime.timeDisplay).period.length > 0
                Layout.alignment: Qt.AlignHCenter
                text: IrisFaceData.clockParts(DateTime.timeDisplay).period
                role: IrisText.Meta
            }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: calendar
        ColumnLayout {
            spacing: Math.round(4 * root.d)
            RowLayout {
                Layout.fillWidth: true
                IrisIconButton {
                    implicitWidth: Math.round(26 * root.d)
                    implicitHeight: implicitWidth
                    materialIcon: "chevron_left"
                    Accessible.name: Translation.tr("Previous month")
                    onClicked: root.selectDate(new Date(root.selectedDate.getFullYear(), root.selectedDate.getMonth() - 1, 1))
                }
                IrisButton {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * root.d)
                    quiet: true
                    text: Translation.locale.toString(root.selectedDate, "MMMM yyyy")
                    Accessible.name: Translation.tr("Calendar") + ": " + text
                    onClicked: { root.island.page = "calendar"; root.island.pinned = true }
                }
                IrisIconButton {
                    implicitWidth: Math.round(26 * root.d)
                    implicitHeight: implicitWidth
                    materialIcon: "today"
                    Accessible.name: Translation.tr("Today")
                    onClicked: root.selectDate(DateTime.clock.date)
                }
                IrisIconButton {
                    implicitWidth: Math.round(26 * root.d)
                    implicitHeight: implicitWidth
                    materialIcon: "chevron_right"
                    Accessible.name: Translation.tr("Next month")
                    onClicked: root.selectDate(new Date(root.selectedDate.getFullYear(), root.selectedDate.getMonth() + 1, 1))
                }
            }
            IrisMonthGrid {
                Layout.fillWidth: true
                selectedDate: root.selectedDate
                cellHeight: Math.round(21 * root.d)
                onDateSelected: value => root.selectDate(value)
            }

        }
    }
    Component {
        id: resources
        GridLayout {
            id: meters
            columns: root.composed ? 1 : 3
            rowSpacing: Math.round(5 * root.d)
            columnSpacing: rowSpacing
            ResourceUsageMonitor { target: meters; active: root.active }
            Repeater {
                model: ["cpu", "memory", "disk"]
                ColumnLayout {
                    id: meter
                    required property string modelData
                    readonly property real value: modelData === "cpu" ? ResourceUsage.cpuUsage
                        : modelData === "memory" ? ResourceUsage.memoryUsedPercentage : ResourceUsage.diskUsedPercentage
                    readonly property string label: modelData === "cpu" ? Translation.tr("CPU")
                        : modelData === "memory" ? Translation.tr("RAM") : Translation.tr("Disk")
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Math.round(2 * root.d)
                    ProgressRing {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(38 * root.d)
                        Layout.preferredHeight: Layout.preferredWidth
                        progress: meter.value
                        tint: meter.value >= 0.85 ? IrisStyle.danger : IrisStyle.accent
                        stroke: Math.max(2, Math.round(3 * root.d))
                        IrisText {
                            anchors.centerIn: parent
                            text: Math.round(meter.value * 100) + "%"
                            font.pixelSize: IrisStyle.typeFootnote
                            font.family: IrisStyle.fontNumbers
                            font.weight: IrisStyle.weight(Font.DemiBold)
                            font.features: ({ "tnum": 1 })
                        }
                    }
                    IrisText { Layout.alignment: Qt.AlignHCenter; text: meter.label; role: IrisText.Meta }
                    TapHandler { cursorShape: Qt.PointingHandCursor; onTapped: { root.island.page = "vitals"; root.island.pinned = true } }
                }
            }
        }
    }
    Component {
        id: media
        Item {
            id: mediaTile
            implicitHeight: player.implicitHeight + 2 * root.cardPadding
            readonly property bool artwork: root.active && (Config.options?.iris?.player?.artworkBackground ?? true)
                && player.hasPlayer && player.playback.displayedArtFilePath.length > 0
            Loader {
                anchors.fill: parent
                active: mediaTile.artwork
                sourceComponent: IrisMediaBackdrop {
                    source: player.playback.displayedArtFilePath
                    radius: IrisStyle.radiusCard
                    strength: 0.72
                }
            }
            IrisMediaCard {
                id: player
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: root.cardPadding
                height: implicitHeight
                active: root.active
                portrait: true
                contentPadding: 0
                showBackground: false
                showPlayers: false
                overMedia: mediaTile.artwork && !IrisStyle.light
            }
        }
    }
    ScrollBar.vertical: IrisScrollBar { showWhileActive: true }
}
