pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style

// The same compact control vocabulary as the ordinary Island: a segmented
// destination picker and its adjacent utility controls, never full-width tabs.
Item {
    id: root
    required property var island
    readonly property real d: IrisStyle.density
    readonly property var tabs: [
        { value: "desktop", label: "Dashboard", glyph: "space_dashboard" },
        { value: "calendar", label: "Calendar", glyph: "calendar_month" },
        { value: "media", label: "Media", glyph: "music_note" },
        { value: "vitals", label: "Performance", glyph: "monitor_heart" },
        { value: "weather", label: "Weather", glyph: "partly_cloudy_day" }
    ]
    readonly property var primaryPages: root.tabs.map(tab => tab.value)
    readonly property var auxiliaryEntries: (root.island.navEntries ?? []).filter(entry =>
        entry.kind !== "|" && !root.primaryPages.includes(entry.page))
    implicitHeight: Math.ceil(rail.implicitHeight)
    implicitWidth: Math.ceil(rail.implicitWidth)

    Flickable {
        id: strip
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.width, rail.implicitWidth)
        height: root.implicitHeight
        contentWidth: rail.implicitWidth
        contentHeight: height
        interactive: contentWidth > width
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: interactive
        RowLayout {
            id: rail
            height: parent.height
            spacing: Math.round(8 * root.d)
            IrisSegmented {
                id: tabs
                objectName: "islandDashboardTabs"
                glyphOnly: true
                accessibleName: Translation.tr("Dashboard")
                Layout.preferredWidth: implicitWidth
                options: root.tabs
                current: root.island.effectivePage
                onPicked: value => { root.island.page = value; root.island.pinned = true }
            }
            IrisControlPlate {
                id: utilities
                visible: root.auxiliaryEntries.length > 0
                material: root.island.pagePlate ?? IrisStyle.controlPlate
                controlHeight: Math.round(30 * root.d)
                RowLayout {
                    spacing: Math.round(3 * root.d)
                    Repeater {
                        model: root.auxiliaryEntries
                        IrisIconButton {
                            id: action
                            required property var modelData
                            objectName: "islandDashboardAction_" + modelData.kind
                            materialIcon: modelData.glyph ?? "settings"
                            implicitWidth: utilities.controlHeight
                            implicitHeight: implicitWidth
                            buttonRadius: utilities.controlRadius
                            buttonRadiusPressed: buttonRadius
                            Accessible.name: Translation.tr(modelData.label)
                            selected: !!modelData.page && root.island.effectivePage === modelData.page
                            quiet: !selected
                            onClicked: {
                                root.island.pinned = true
                                if (modelData.kind === "settings") root.island.openSettingsFrom(action)
                                else root.island.activateNav(modelData.kind)
                            }
                            onActiveFocusChanged: if (activeFocus) {
                                const at = action.mapToItem(rail, 0, 0).x
                                if (at < strip.contentX) strip.contentX = at
                                else if (at + width > strip.contentX + strip.width)
                                    strip.contentX = Math.min(strip.contentWidth - strip.width, at + width - strip.width)
                            }
                        }
                    }
                }
            }
        }
    }
}
