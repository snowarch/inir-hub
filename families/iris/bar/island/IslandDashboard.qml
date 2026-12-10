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

// Caelestia's six-part composition, on the Island's existing body and services.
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
    readonly property bool wide: width >= Math.round(500 * root.d)
    readonly property int columns: root.wide ? 2 : 1
    readonly property real gap: Math.round(10 * root.d)
    readonly property real maxHeight: Math.max(160 * root.d, Math.min(510 * root.d,
        (root.island.targetScreen?.height ?? 900) - 180 * root.d))
    readonly property bool active: root.island.expanded && root.island.effectivePage === "desktop"
    property date selectedDate: DateTime.clock.date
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

    // The default pairs the small glance cards and the two detailed cards.
    // A custom order is respected exactly at every width.
    readonly property var orderedCards: root.cards.join() === root.kinds.join()
        ? ["weather", "profile", "clock", "resources", "calendar", "media"] : root.cards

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
                Layout.row: Math.floor(index / root.columns)
                Layout.column: index % root.columns
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                implicitHeight: (content.item?.implicitHeight ?? 0) + Math.round(28 * root.d)
                radius: IrisStyle.radiusCard
                color: IrisStyle.fillQuiet
                Loader {
                    id: content
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * root.d)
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
            spacing: Math.round(6 * root.d)
            RowLayout {
                Layout.fillWidth: true
                Glyph {
                    text: Weather.enabled ? Icons.getWeatherIcon(Weather.data?.wCode, Weather.isNightNow()) ?? "partly_cloudy_day" : "cloud_off"
                    iconSize: IrisStyle.typeTitleLarge * 1.5
                    color: IrisStyle.accent
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IrisText {
                        Layout.fillWidth: true
                        text: Weather.enabled ? String(Weather.data?.temp ?? "--") : Translation.tr("Weather")
                        font.pixelSize: IrisStyle.typeTitleLarge
                        font.family: IrisStyle.fontNumbers
                    }
                    IrisText {
                        Layout.fillWidth: true
                        text: !Weather.enabled ? Translation.tr("Disabled") : Weather.showVisibleCity ? Weather.visibleCity : Translation.tr("Weather")
                        role: IrisText.Meta
                        elide: Text.ElideRight
                    }
                }
            }
            IrisButton {
                Layout.fillWidth: true
                quiet: true
                text: Weather.enabled ? Translation.tr("Forecast") : Translation.tr("Set up weather")
                onClicked: {
                    if (Weather.enabled) { root.island.page = "weather"; root.island.pinned = true }
                    else GlobalStates.openSettingsAt("iris", "sources/Weather")
                }
            }
        }
    }
    Component {
        id: profile
        RowLayout {
            spacing: Math.round(14 * root.d)
            FaceAvatar { Layout.preferredWidth: Math.round(64 * root.d); Layout.preferredHeight: Layout.preferredWidth }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * root.d)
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
                        materialIcon: "tune"
                        Accessible.name: Translation.tr("Quick controls")
                        tooltip: Accessible.name
                        onClicked: root.island.activateNav("controls")
                    }
                    IrisIconButton {
                        materialIcon: "palette"
                        Accessible.name: Translation.tr("Customize dashboard")
                        tooltip: Accessible.name
                        onClicked: GlobalStates.openSettingsAt("iris", "bar/Dashboard")
                    }
                    IrisIconButton {
                        materialIcon: "power_settings_new"
                        Accessible.name: Translation.tr("Session")
                        tooltip: Accessible.name
                        onClicked: { root.island.expanded = false; GlobalStates.sessionOpen = true }
                    }
                }
            }
        }
    }
    Component {
        id: clock
        ColumnLayout {
            spacing: Math.round(4 * root.d)
            Item { Layout.fillHeight: true }
            IrisText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: DateTime.timeDisplay
                font.pixelSize: Math.round(IrisStyle.typeTitleLarge * 1.5)
                font.family: IrisStyle.fontNumbers
                elide: Text.ElideRight
            }
            IrisText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Translation.locale.toString(DateTime.clock.date, "dddd d MMMM")
                role: IrisText.Meta
                elide: Text.ElideRight
            }
            Item { Layout.fillHeight: true }
        }
    }
    Component {
        id: calendar
        ColumnLayout {
            spacing: Math.round(6 * root.d)
            RowLayout {
                Layout.fillWidth: true
                IrisIconButton {
                    materialIcon: "chevron_left"
                    Accessible.name: Translation.tr("Previous month")
                    onClicked: root.selectedDate = new Date(root.selectedDate.getFullYear(), root.selectedDate.getMonth() - 1, 1)
                }
                IrisButton {
                    Layout.fillWidth: true
                    quiet: true
                    text: Translation.locale.toString(root.selectedDate, "MMMM yyyy")
                    onClicked: root.selectedDate = DateTime.clock.date
                }
                IrisIconButton {
                    materialIcon: "chevron_right"
                    Accessible.name: Translation.tr("Next month")
                    onClicked: root.selectedDate = new Date(root.selectedDate.getFullYear(), root.selectedDate.getMonth() + 1, 1)
                }
            }
            IrisMonthGrid {
                Layout.fillWidth: true
                selectedDate: root.selectedDate
                cellHeight: Math.round(28 * root.d)
                onDateSelected: value => root.selectedDate = value
            }
            IrisButton {
                Layout.fillWidth: true
                quiet: true
                text: Translation.tr("Calendar")
                onClicked: { root.island.page = "calendar"; root.island.pinned = true }
            }
        }
    }
    Component {
        id: resources
        RowLayout {
            id: meters
            spacing: Math.round(8 * root.d)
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
                    spacing: Math.round(4 * root.d)
                    ProgressRing {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.round(44 * root.d)
                        Layout.preferredHeight: Layout.preferredWidth
                        progress: meter.value
                        tint: IrisStyle.accent
                        IrisText {
                            anchors.centerIn: parent
                            text: Math.round(meter.value * 100)
                            font.pixelSize: IrisStyle.typeFootnote
                            font.family: IrisStyle.fontNumbers
                        }
                    }
                    IrisText { Layout.alignment: Qt.AlignHCenter; text: meter.label; role: IrisText.Meta }
                }
            }
        }
    }
    Component {
        id: media
        IrisMediaCard { active: root.active; portrait: true; contentPadding: 0; showBackground: false; showPlayers: false }
    }
    ScrollBar.vertical: IrisScrollBar {}
}
