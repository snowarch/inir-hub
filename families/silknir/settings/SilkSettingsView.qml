pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.frame
import "SilkSettingsIndex.js" as SettingsIndex

// Full SiLKNiR Settings workspace: left sidebar + live search + lazy-loaded category page host.
// Only the active category page is compiled/instantiated in pageLoader (zero cost at rest).
Item {
    id: root

    signal closeRequested()

    property string searchQuery: ""
    property string statusBanner: ""

    readonly property var allPages: SettingsIndex.pages
    readonly property var searchMatches: SettingsIndex.search(root.searchQuery)
    readonly property bool searching: root.searchQuery.trim().length > 0

    readonly property string activePageId: SettingsIndex.findPage(String(SilkState.settingsPage ?? "look")).id
    readonly property var currentPage: SettingsIndex.findPage(root.activePageId)
    readonly property url activePageUrl: Qt.resolvedUrl(root.currentPage.file)
    readonly property bool currentPageModified: SilkConfig.isSectionModified(root.currentPage.keys)

    readonly property var matchCounts: {
        const counts = ({})
        if (!root.searching) return counts
        for (let i = 0; i < root.searchMatches.length; i++) {
            const pid = root.searchMatches[i].pageId
            counts[pid] = (counts[pid] ?? 0) + 1
        }
        return counts
    }

    readonly property var visiblePages: root.searching
        ? root.allPages.filter(p => Number(root.matchCounts[p.id] ?? 0) > 0)
        : root.allPages

    function selectPage(pageId: string): void {
        SilkState.settingsPage = SettingsIndex.findPage(pageId).id
        root.searchQuery = ""
        sidebar.clearSearchInput()
        pageFlick.contentY = 0
    }

    function showNotice(msg: string): void {
        root.statusBanner = msg
        bannerTimer.restart()
    }

    function handleEscape(): void {
        if (root.searching) {
            root.searchQuery = ""
            sidebar.clearSearchInput()
            return
        }
        root.closeRequested()
    }

    Timer {
        id: bannerTimer
        interval: 2600
        repeat: false
        onTriggered: root.statusBanner = ""
    }

    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.visible
        onActivated: sidebar.focusSearch()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        SilkSettingsSidebar {
            id: sidebar
            Layout.preferredWidth: 224
            Layout.fillHeight: true
            pages: root.visiblePages
            activePageId: root.activePageId
            searching: root.searching
            searchQuery: root.searchQuery
            matchCounts: root.matchCounts
            onSearchTextEdited: txt => { root.searchQuery = txt }
            onPagePicked: pid => root.selectPage(pid)
            onEscapePressed: root.handleEscape()
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Top content header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: root.searching ? "search" : String(root.currentPage.icon)
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeTitle
                    color: SilkStyle.colorAmber
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.searching
                            ? (Translation.tr("Search results") + " (" + root.searchMatches.length + ")")
                            : Translation.tr(String(root.currentPage.label))
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeTitle
                        color: SilkStyle.colorSilk
                    }

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.statusBanner.length > 0
                            ? root.statusBanner
                            : (root.searching
                                ? Translation.tr("Select a result to open its settings section")
                                : Translation.tr(String(root.currentPage.subtitle)))
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: root.statusBanner.length > 0 ? SilkStyle.colorMoss : SilkStyle.colorMute
                    }
                }

                Rectangle {
                    visible: !root.searching && root.currentPageModified
                    implicitWidth: pgRstLbl.implicitWidth + 16
                    implicitHeight: 26
                    radius: SilkStyle.radiusChip
                    color: pgRstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: pgRstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Text {
                        id: pgRstLbl
                        anchors.centerIn: parent
                        text: Translation.tr("Reset section")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorAmber
                    }

                    MouseArea {
                        id: pgRstMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            SilkConfig.resetSection(root.currentPage.keys)
                            root.showNotice(Translation.tr("Section restored to defaults"))
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: closeMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: SilkStyle.colorThread

                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorBone
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeRequested()
                    }
                }
            }

            SilkOrnamentBar {
                Layout.fillWidth: true
                variant: "top"
                strokeColor: SilkStyle.colorSilk
            }

            // Search results view (zero inactive pages instantiated)
            Flickable {
                visible: root.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: searchResultsCol.implicitHeight + 8

                ColumnLayout {
                    id: searchResultsCol
                    width: parent.width
                    spacing: 6

                    Text {
                        visible: root.searchMatches.length === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 28
                        horizontalAlignment: Text.AlignHCenter
                        text: Translation.tr("No matching settings found")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorMute
                    }

                    Repeater {
                        model: root.searchMatches

                        Rectangle {
                            id: hitCard
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: SilkStyle.radiusRow
                            color: hitMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                            border.width: 1
                            border.color: hitMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                Text {
                                    text: String(hitCard.modelData.pageIcon)
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeLabel
                                    color: SilkStyle.colorAmber
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: Translation.tr(String(hitCard.modelData.label))
                                        elide: Text.ElideRight
                                        font.family: SilkStyle.fontBody
                                        font.pixelSize: SilkStyle.typeMeta
                                        font.weight: Font.DemiBold
                                        color: SilkStyle.colorSilk
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: Translation.tr(String(hitCard.modelData.pageLabel))
                                        elide: Text.ElideRight
                                        font.family: SilkStyle.fontMono
                                        font.pixelSize: SilkStyle.typeMicro
                                        color: SilkStyle.colorMute
                                    }
                                }

                                Text {
                                    text: "chevron_right"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeLabel
                                    color: SilkStyle.colorMute
                                }
                            }

                            MouseArea {
                                id: hitMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectPage(String(hitCard.modelData.pageId))
                            }
                        }
                    }
                }
            }

            // Lazy-loaded scrollable active category page
            Flickable {
                id: pageFlick
                visible: !root.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: (pageLoader.item ? pageLoader.item.implicitHeight : 0) + 12

                Loader {
                    id: pageLoader
                    width: pageFlick.width
                    active: root.visible && !root.searching
                    source: root.activePageUrl
                }
            }

            SilkOrnamentBar {
                Layout.fillWidth: true
                variant: "bottom"
                strokeColor: SilkStyle.colorSilk
            }

            // Footer keyboard hints
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: "Ctrl+F " + Translation.tr("Search")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.searching
                        ? ("Esc " + Translation.tr("Clear"))
                        : ("Esc " + Translation.tr("Close"))
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }
        }
    }
}
