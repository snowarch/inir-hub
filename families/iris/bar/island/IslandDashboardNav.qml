pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.components
import qs.modules.iris.style

ColumnLayout {
    id: root
    required property var island
    spacing: Math.round(6 * IrisStyle.density)
    readonly property bool compact: width < Math.round(600 * IrisStyle.density)
    readonly property var tabs: [
        { page: "desktop", label: Translation.tr("Dashboard"), glyph: "space_dashboard" },
        { page: "calendar", label: Translation.tr("Calendar"), glyph: "calendar_month" },
        { page: "media", label: Translation.tr("Media"), glyph: "queue_music" },
        { page: "vitals", label: Translation.tr("Performance"), glyph: "monitoring" },
        { page: "weather", label: Translation.tr("Weather"), glyph: "partly_cloudy_day" }
    ]

    readonly property var primaryPages: root.tabs.map(tab => tab.page)
    readonly property var auxiliaryEntries: (root.island.navEntries ?? []).filter(entry =>
        entry.kind !== "|" && entry.kind !== "settings" && !root.primaryPages.includes(entry.page))

    function step(delta: int): void {
        if (root.island.stepPage(delta)) {
            const index = root.primaryPages.indexOf(root.island.effectivePage)
            if (index >= 0) tabRepeater.itemAt(index)?.forceActiveFocus(Qt.TabFocusReason)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(4 * IrisStyle.density)
        Repeater {
            id: tabRepeater
            model: root.tabs
            IrisButton {
                id: tab
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: root.compact && selected ? 2 : 1
                implicitWidth: 0
                implicitHeight: Math.round((root.compact ? 48 : 58) * IrisStyle.density)
                selected: root.island.effectivePage === modelData.page
                quiet: !selected
                Accessible.name: modelData.label
                Accessible.role: Accessible.PageTab
                Accessible.selected: selected
                onClicked: { root.island.page = modelData.page; root.island.pinned = true }
                activeFocusOnTab: selected || (!root.primaryPages.includes(root.island.effectivePage) && modelData.page === "desktop")
                Keys.onRightPressed: root.step(1)
                Keys.onLeftPressed: root.step(-1)
                Loader {
                    anchors.fill: parent
                    sourceComponent: StyledToolTip {
                        text: tab.modelData.label
                        extraVisibleCondition: tab.buttonHovered
                    }
                }
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - Math.round(8 * IrisStyle.density)
                    spacing: Math.round(4 * IrisStyle.density)
                    Glyph {
                        Layout.alignment: Qt.AlignHCenter
                        text: tab.modelData.glyph
                        iconSize: IrisStyle.typeTitle
                        color: tab.selected ? IrisStyle.accent : IrisStyle.textSecondary
                    }
                    IrisText {
                        visible: !root.compact || tab.selected
                        Layout.fillWidth: true
                        text: tab.modelData.label
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.pixelSize: IrisStyle.typeMeta
                        color: tab.selected ? IrisStyle.accent : IrisStyle.textSecondary
                    }
                }
            }
        }
        IrisIconButton {
            id: moreButton
            objectName: "islandDashboardMore"
            visible: root.auxiliaryEntries.length > 0
            materialIcon: "more_horiz"
            selected: moreMenu.active || root.auxiliaryEntries.some(entry => entry.page && entry.page === root.island.effectivePage)
            Accessible.name: Translation.tr("More actions")
            tooltip: Accessible.name
            onClicked: { root.island.pinned = true; moreMenu.requestOpen() }
        }
        IrisDesktopMenu {
            id: moreMenu
            anchorItem: moreButton
            opensToward: root.island.bottomEdge ? "up" : "down"
            model: root.auxiliaryEntries.map(entry => ({
                text: Translation.tr(entry.label), iconName: entry.glyph,
                checked: !!entry.page && entry.page === root.island.effectivePage,
                action: () => root.island.activateNav(entry.kind)
            }))
        }
        IrisIconButton {
            materialIcon: "settings"
            Accessible.name: Translation.tr("Settings")
            tooltip: Accessible.name
            onClicked: root.island.openSettingsFrom(root)
        }
    }
    Connections {
        target: root.island
        function onExpandedChanged(): void { if (!root.island.expanded) moreMenu.close() }
    }
    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: IrisStyle.hairline }
}
