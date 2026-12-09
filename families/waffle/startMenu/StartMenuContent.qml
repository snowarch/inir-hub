pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.waffle.looks

WBarAttachedPanelContent {
    id: root
    nativeBackdrop: true
    blurPieces: [startPane.blurRegion]

    property bool searching: false
    property string searchText: LauncherSearch.query
    property bool showAllApps: false
    readonly property string sizePreset: Config.options?.waffles?.startMenu?.sizePreset ?? "normal"
    readonly property int bodyWidth: Math.min(Math.max(240, root._screenW - Looks.dp(48)),
        Looks.dp(({ mini: 360, compact: 460, normal: 600, large: 680, wide: 780 })[root.sizePreset] ?? 600))
    readonly property int bodyHeight: Math.min(Math.max(180, root._screenH - Looks.dp(180)),
        Looks.dp(({ mini: 340, compact: 420, normal: 520, large: 600, wide: 520 })[root.sizePreset] ?? 520))

    function applyDevDestination(): void {
        const view = DevNavigation.requestedView || "start"
        showAllApps = view === "all-apps" || (view === "start" && (Config.options?.waffles?.startMenu?.layout ?? "balanced") === "apps")
        if (view === "search" && LauncherSearch.query.length === 0)
            LauncherSearch.query = "a"
        else if (view !== "search")
            LauncherSearch.query = ""
    }

    Component.onCompleted: applyDevDestination()

    Connections {
        target: DevNavigation
        function onRequestedViewChanged() { root.applyDevDestination() }
    }

    StartMenuContext { id: context }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) return;

        if (event.key === Qt.Key_Backspace) {
            searchBar.forceFocus();
            const text = searchBar.text;
            const pos = searchBar.searchInput?.cursorPosition ?? text.length;
            if (pos > 0) {
                if (event.modifiers & Qt.ControlModifier) {
                    const left = text.slice(0, pos);
                    const match = left.match(/(\s*\S+)\s*$/);
                    const deleteLen = match ? match[0].length : 1;
                    searchBar.text = text.slice(0, pos - deleteLen) + text.slice(pos);
                } else {
                    searchBar.text = text.slice(0, pos - 1) + text.slice(pos);
                }
            }
            event.accepted = true;
            return;
        }

        if (event.text && event.text.length === 1 && 
            event.key !== Qt.Key_Enter && event.key !== Qt.Key_Return && 
            event.key !== Qt.Key_Delete && event.text.charCodeAt(0) >= 0x20) {
            if (!searchBar.searchInput?.activeFocus) {
                searchBar.forceFocus();
                searchBar.text += event.text;
                event.accepted = true;
                context.setCurrentIndex(0);
            }
        }

        if (root.searching && event.key === Qt.Key_Down) {
            const maxIndex = Math.max(0, LauncherSearch.results.length - 1);
            const next = Math.min(context.currentIndex + 1, maxIndex);
            if (next !== context.currentIndex) Audio.playEvent("navigate");
            context.setCurrentIndex(next);
            event.accepted = true;
        } else if (root.searching && event.key === Qt.Key_Up) {
            if (context.currentIndex > 0) Audio.playEvent("navigate");
            context.setCurrentIndex(Math.max(context.currentIndex - 1, 0));
            event.accepted = true;
        }
    }

    contentItem: WPane {
            id: startPane
            nativeBackdrop: root.nativeBackdrop
        screenX: root.panelScreenX + root.visualMargin
        screenY: root.panelScreenY + root.visualMargin
        screenWidth: root._screenW
        screenHeight: root._screenH
        contentItem: WPanelPageColumn {
            spacing: 0

            SearchBar {
                id: searchBar
                Layout.fillWidth: true
                implicitWidth: root.bodyWidth
                horizontalPadding: root.searching
                    ? Looks.dp(16)
                    : Looks.dp(24)
                verticalPadding: root.searching ? Looks.dp(14) : Looks.dp(18)
                // searching is read-only in SearchBar (bound to text length), so we only listen to changes
                onSearchingChanged: if (searching !== root.searching) root.searching = searching
                focus: true
                text: root.searchText
                onTextChanged: LauncherSearch.query = text
                onAccepted: {
                    Audio.playEvent("select")
                    context.accepted()
                }
            }
            
            Item {
                implicitHeight: root.bodyHeight
                implicitWidth: root.bodyWidth
                Layout.fillWidth: true
                clip: true

                WPageLoader {
                    id: startPageLoader
                    anchors.fill: parent
                    shown: !root.searching && !root.showAllApps
                    sourceComponent: StartPageContent {
                        onAllAppsClicked: root.showAllApps = true
                    }
                }

                WPageLoader {
                    id: searchPageLoader
                    anchors.fill: parent
                    shown: root.searching
                    sourceComponent: SearchPageContent { context: context }
                }

                WPageLoader {
                    id: allAppsLoader
                    anchors.fill: parent
                    shown: root.showAllApps && !root.searching
                    sourceComponent: AllAppsContent { onBack: root.showAllApps = false }
                }
            }
        }
    }

    Keys.onEscapePressed: {
        if (root.showAllApps && !root.searching)
            allAppsLoader.item?.leave()
        else
            root.close()
    }
}
