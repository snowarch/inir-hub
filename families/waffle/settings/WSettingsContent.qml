pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import qs.modules.waffle.looks

Item {
    id: root
    
    signal closeRequested()
    
    property var pages: []
    property int currentPage: 0
    property bool loadEnabled: true
    property bool navigationReady: false
    property string searchText: ""
    property var searchResults: []
    property bool navExpanded: width > Lattice.s(760)

    Component.onCompleted: Qt.callLater(() => { root.navigationReady = true; keys.forceActiveFocus() })
    
    FileView {
        id: searchIndexFile
        path: Qt.resolvedUrl("search-index.generated.json")
        blockLoading: true
        printErrors: false
        watchChanges: false
    }
    readonly property var searchIndex: {
        if (!searchIndexFile.loaded)
            return []
        CompositorConfig.revision
        let raw = []
        try {
            raw = JSON.parse(searchIndexFile.text())
        } catch (e) {
            return []
        }
        return raw.filter(e => e.pageIndex >= 0 && e.pageIndex < root.pages.length && (!e.comp || CompositorConfig.has(e.comp, e.key))
                && (e.when ?? []).every(flag => Boolean(CompositorService[flag.replace("!", "")]) !== flag.startsWith("!"))).map(e => {
            const target = e.targetLabel !== undefined ? e.targetLabel : e.label
            return {
                pageIndex: e.pageIndex,
                pageName: root.pages[e.pageIndex]?.name ?? "",
                section: e.section ? Translation.tr(e.section) : "",
                label: Translation.tr(e.label),
                description: e.description ? Translation.tr(e.description) : "",
                targetLabel: target ? Translation.tr(target) : "",
                sectionSource: e.section || "",
                labelSource: e.label,
                english: [e.label, e.section || "", e.description || ""].join(" ").toLowerCase(),
                keywords: e.keywords ?? []
            }
        })
    }
    
    function highlightTerms(text: string, terms: list<string>): string {
        if (!text || !terms || terms.length === 0) return text;
        var result = text;
        for (var i = 0; i < terms.length; i++) {
            var term = terms[i];
            var idx = result.toLowerCase().indexOf(term.toLowerCase());
            if (idx >= 0) {
                var original = result.substring(idx, idx + term.length);
                result = result.substring(0, idx) + "<b>" + original + "</b>" + result.substring(idx + term.length);
            }
        }
        return result;
    }
    
    function recomputeSearchResults(): void {
        var q = String(searchText || "").toLowerCase().trim();
        if (!q.length) {
            searchResults = [];
            return;
        }
        
        var terms = q.split(/\s+/).filter(t => t.length > 0);
        var results = [];
        
        var clockEnabled = Config.options?.waffles?.background?.widgets?.clock?.enable ?? false
        var blurEnabled = Config.options?.waffles?.background?.effects?.enableBlur ?? false
        var backdropEnabled = Config.options?.waffles?.background?.backdrop?.enable ?? true
        var vignetteEnabled = Config.options?.waffles?.background?.backdrop?.vignetteEnabled ?? false
        
        for (var i = 0; i < searchIndex.length; i++) {
            var entry = searchIndex[i];
            
            if (entry.sectionSource === "Desktop Clock" && entry.labelSource !== "Enable clock" && !clockEnabled) {
                continue;
            }
            
            if (entry.sectionSource === "Wallpaper Effects" && entry.labelSource === "Blur radius" && !blurEnabled) {
                continue;
            }
            
            if (entry.sectionSource === "Backdrop (Overview)" && entry.labelSource !== "Enable backdrop" && !backdropEnabled) {
                continue;
            }
            
            if (entry.sectionSource === "Backdrop (Overview)" && (entry.labelSource === "Vignette intensity" || entry.labelSource === "Vignette radius") && !vignetteEnabled) {
                continue;
            }
            
            var label = (entry.label || "").toLowerCase();
            var section = (entry.section || "").toLowerCase();
            var page = (entry.pageName || "").toLowerCase();
            var kw = (entry.keywords || []).join(" ").toLowerCase();
            var about = (entry.description || "").toLowerCase().replace(/-/g, "");
            var english = (entry.english || "").replace(/-/g, "");
            
            var matchCount = 0;
            var score = 0;
            
            for (var j = 0; j < terms.length; j++) {
                var term = terms[j];
                if (label.indexOf(term) >= 0 || section.indexOf(term) >= 0 || page.indexOf(term) >= 0
                    || kw.indexOf(term) >= 0 || about.indexOf(term) >= 0 || english.indexOf(term) >= 0) {
                    matchCount++;
                    if (label.indexOf(term) === 0) score += 800;
                    else if (label.indexOf(term) > 0) score += 400;
                    if (kw.indexOf(term) >= 0) score += 300;
                    if (section.indexOf(term) >= 0) score += 200;
                    if (about.indexOf(term) >= 0) score += 60;
                }
            }
            if (label === q)
                score += 1500;
            else if (label.indexOf(q) >= 0)
                score += 600;
            if (!entry.targetLabel && !entry.section)
                score -= 100;
            
            if (matchCount === terms.length) {
                results.push({
                    pageIndex: entry.pageIndex,
                    pageName: entry.pageName,
                    section: entry.section,
                    label: entry.label,
                    labelHighlighted: highlightTerms(entry.label, terms),
                    targetLabel: entry.targetLabel || "",
                    score: score
                });
            }
        }
        
        if (typeof SettingsSearchRegistry !== "undefined") {
            var widgetResults = SettingsSearchRegistry.buildResults(searchText);
            results = results.concat(widgetResults);
        }
        
        results.sort((a, b) => b.score - a.score);
        
        var seen = {};
        var unique = [];
        for (var k = 0; k < results.length; k++) {
            var key = (results[k].label || "") + "|" + results[k].pageIndex;
            if (!seen[key]) {
                seen[key] = true;
                unique.push(results[k]);
            }
        }
        
        searchResults = unique.slice(0, 30);
    }
    
    function openSearchResult(entry: var): void {
        if (entry && entry.pageIndex !== undefined && entry.pageIndex >= 0) {
            if (root.landingCategory >= 0 || entry.pageIndex !== root.currentPage)
                root.remember();
            root.landingCategory = -1;
            currentPage = entry.pageIndex;
            
            if (typeof SettingsSearchRegistry !== "undefined") {
                if (entry.optionId !== undefined) {
                    const optionId = entry.optionId;
                    Qt.callLater(() => {
                        SettingsSearchRegistry.focusOption(optionId);
                    });
                } else if (entry.targetLabel) {
                    const targetLabel = entry.targetLabel;
                    spotlightTimer.targetLabel = targetLabel;
                    spotlightTimer.retries = 0;
                    spotlightTimer.restart();
                }
            }
        }
        
        root.leaveSearch();
    }
    
    Timer {
        id: spotlightTimer
        interval: 100
        repeat: true
        property string targetLabel: ""
        property int retries: 0
        property int maxRetries: 60
        
        onTriggered: {
            if (!targetLabel || typeof SettingsSearchRegistry === "undefined") {
                stop();
                return;
            }
            
            var entries = SettingsSearchRegistry.entries;
            
            for (var i = 0; i < entries.length; i++) {
                if (entries[i].label === targetLabel && entries[i].pageIndex === root.currentPage) {
                    SettingsSearchRegistry.focusOption(entries[i].id);
                    retries = 0;
                    stop();
                    return;
                }
            }
            
            retries++;
            if (retries >= maxRetries) {
                retries = 0;
                stop();
            }
        }
    }

    property var categories: []
    property int landingCategory: -1
    readonly property int aboutCategory: root.categories.findIndex(c => c.apart === true)
    function categoryOf(page: int): int {
        for (let i = 0; i < root.categories.length; ++i)
            if (root.categories[i].pages.indexOf(page) >= 0)
                return i
        return -1
    }
    readonly property int activeCategory: root.landingCategory >= 0 ? root.landingCategory : root.categoryOf(root.currentPage)

    property var history: []
    function remember(): void {
        root.history = root.history.concat([{ landing: root.landingCategory, page: root.currentPage }]).slice(-40)
    }
    function goBack(): void {
        if (root.history.length === 0)
            return
        const last = root.history[root.history.length - 1]
        root.history = root.history.slice(0, -1)
        root.landingCategory = last.landing
        root.currentPage = last.page
    }
    function openCategory(index: int): void {
        const cat = root.categories[index]
        if (!cat)
            return
        if (root.searching)
            root.leaveSearch()
        const landing = cat.pages.length === 1 ? -1 : index
        const page = cat.pages.length === 1 ? cat.pages[0] : root.currentPage
        if (landing === root.landingCategory && page === root.currentPage)
            return
        root.remember()
        root.landingCategory = landing
        root.currentPage = page
    }
    function stepCategory(delta: int, wrap: bool): void {
        const listed = root.categories.map((c, i) => i).filter(i => root.categories[i].apart !== true)
        if (listed.length === 0)
            return
        const at = listed.indexOf(root.activeCategory)
        let next = at < 0 ? (delta > 0 ? 0 : listed.length - 1) : at + delta
        next = wrap ? (next + listed.length) % listed.length : Math.max(0, Math.min(listed.length - 1, next))
        root.openCategory(listed[next])
    }
    function openPage(page: int): void {
        if (root.searching)
            root.leaveSearch()
        if (root.landingCategory < 0 && page === root.currentPage)
            return
        root.remember()
        root.landingCategory = -1
        root.currentPage = page
    }

    property bool searching: false
    function enterSearch(text: string): void {
        root.searching = true
        searchInput.text = text
        searchInput.forceActiveFocus()
    }
    function leaveSearch(): void {
        searchInput.text = ""
        root.searching = false
        keys.forceActiveFocus()
    }

    readonly property string titleKey: root.landingCategory + ":" + root.currentPage
    onTitleKeyChanged: {
        titleIn.restart()
        if (root.landingCategory >= 0)
            landingIn.restart()
    }

    component PageTile: Rectangle {
        id: tile
        property int page: -1
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Lattice.s(68)
        radius: Lattice.radiusCard
        color: tileMouse.pressed ? Looks.settings.cardPressed : tileMouse.hovered ? Looks.settings.cardHover : Looks.settings.card
        border.width: 1
        border.color: Looks.settings.cardStroke
        activeFocusOnTab: true
        Keys.onReturnPressed: root.openPage(tile.page)
        Keys.onEnterPressed: root.openPage(tile.page)
        Keys.onSpacePressed: root.openPage(tile.page)
        Accessible.role: Accessible.Link
        Accessible.name: root.pages[tile.page]?.name ?? ""
        Behavior on color {
            animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromeHover : 0 }
        }
        WFocusVisual { shown: tile.activeFocus; radius: tile.radius }
        RowLayout {
            anchors.fill: parent
            anchors.margins: Lattice.space5
            spacing: Lattice.space5
            FluentIcon {
                icon: root.pages[tile.page]?.icon ?? ""
                implicitSize: Lattice.s(22)
                color: Lattice.accent
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Lattice.space1
                LText {
                    Layout.fillWidth: true
                    text: root.pages[tile.page]?.name ?? ""
                    strong: true
                }
                LText {
                    Layout.fillWidth: true
                    text: root.pages[tile.page]?.desc ?? ""
                    kind: "caption"
                    color: Lattice.textSecondary
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                }
            }
            LIcon {
                name: "chevron-right"
                color: Lattice.textSecondary
                size: Lattice.s(16)
            }
        }
        LPointer {
            id: tileMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openPage(tile.page)
        }
    }

    component ModeHalf: Item {
        id: modeHalf
        property bool dark: false
        property string icon: ""
        property string label: ""
        readonly property bool chosen: Looks.dark === modeHalf.dark
        implicitWidth: modeLabel.implicitWidth + Looks.dp(42)
        implicitHeight: Looks.dp(26)
        RowLayout {
            anchors.centerIn: parent
            spacing: Looks.dp(6)
            FluentIcon {
                icon: modeHalf.icon
                implicitSize: Looks.dp(16)
                color: modeHalf.chosen ? Looks.colors.accentFg : Looks.colors.fg
            }
            WText {
                id: modeLabel
                text: modeHalf.label
                font.pixelSize: Looks.settings.body
                color: modeHalf.chosen ? Looks.colors.accentFg : Looks.colors.fg
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: MaterialThemeLoader.setDarkMode(modeHalf.dark)
        }
    }

    component PillButton: Rectangle {
        id: pb
        property string text: ""
        property string icon: ""
        property bool accent: false
        signal clicked()
        implicitWidth: pbRow.implicitWidth + Looks.dp(28)
        implicitHeight: Looks.dp(34)
        radius: height / 2
        color: pb.accent
            ? (pbMouse.pressed ? Looks.colors.accentActive : pbMouse.containsMouse ? Looks.colors.accentHover : Looks.colors.accent)
            : (pbMouse.pressed ? Looks.settings.tilePressed : pbMouse.containsMouse ? Looks.settings.tileHover : Looks.settings.tile)
        border.width: pb.accent ? 0 : 1
        border.color: Looks.settings.cardStroke
        Behavior on color {
            animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromeHover : 0 }
        }
        RowLayout {
            id: pbRow
            anchors.centerIn: parent
            spacing: Looks.dp(8)
            FluentIcon {
                visible: pb.icon !== ""
                icon: pb.icon
                implicitSize: Looks.dp(16)
                color: pb.accent ? Looks.colors.accentFg : Looks.colors.fg
            }
            WText {
                text: pb.text
                font.pixelSize: Looks.settings.body
                font.weight: pb.accent ? Looks.font.weight.strong : Looks.font.weight.regular
                color: pb.accent ? Looks.colors.accentFg : Looks.colors.fg
            }
        }
        MouseArea {
            id: pbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pb.clicked()
        }
    }

    component NavEntry: Item {
        id: entry
        property int category: -1
        property bool selected: false
        property alias hovered: entryMouse.hovered
        property bool ownPlate: false
        default property alias content: entryRow.data
        Layout.fillWidth: true
        implicitHeight: Looks.settings.navItemHeight
        activeFocusOnTab: visible
        Accessible.role: Accessible.Link
        Accessible.name: root.categories[entry.category]?.name ?? ""
        Keys.onReturnPressed: root.openCategory(entry.category)
        Keys.onEnterPressed: root.openCategory(entry.category)
        Keys.onSpacePressed: root.openCategory(entry.category)
        Rectangle {
            anchors.fill: parent
            radius: Looks.settings.radiusMedium
            color: entry.ownPlate && entry.selected ? Lattice.selected
                : entryMouse.pressed ? Looks.settings.tilePressed
                : entryMouse.hovered && !entry.selected ? Looks.settings.tile : "transparent"
            Rectangle {
                visible: entry.ownPlate && entry.selected
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Looks.dp(3)
                height: Looks.dp(16)
                radius: width / 2
                color: Looks.colors.accent
            }
            Behavior on color {
                animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromeHover : 0 }
            }
        }
        WFocusVisual {
            shown: entry.activeFocus || (navFlick.activeFocus && entry.selected)
            margin: 0
            radius: Looks.settings.radiusMedium
        }
        LPointer {
            id: entryMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openCategory(entry.category)
        }
        RowLayout {
            id: entryRow
            anchors.fill: parent
            anchors.leftMargin: Looks.dp(14)
            anchors.rightMargin: Looks.dp(10)
            spacing: Looks.dp(14)
        }
        WToolTip {
            visible: !root.navExpanded && entryMouse.hovered
            text: root.categories[entry.category]?.name ?? ""
        }
    }

    component Crumb: Item {
        id: crumbItem
        property string text: ""
        property bool last: false
        signal clicked()
        Layout.fillHeight: true
        implicitWidth: crumbText.implicitWidth + (crumbItem.last ? 0 : Looks.dp(12))
        Layout.maximumWidth: crumbText.implicitWidth + (crumbItem.last ? 0 : Looks.dp(12))
        Layout.fillWidth: crumbItem.last
        Rectangle {
            visible: !crumbItem.last
            anchors.centerIn: parent
            width: parent.width
            height: Looks.dp(28)
            radius: Looks.settings.radiusSmall
            color: crumbMouse.pressed ? Looks.settings.tilePressed : Looks.settings.tile
            opacity: crumbMouse.containsMouse ? 1 : 0
            Behavior on opacity {
                animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromeHover : 0 }
            }
        }
        WText {
            id: crumbText
            anchors.verticalCenter: parent.verticalCenter
            x: crumbItem.last ? 0 : Looks.dp(6)
            width: crumbItem.last ? parent.width : implicitWidth
            text: crumbItem.text
            font.pixelSize: Looks.settings.body
            font.weight: crumbItem.last ? Looks.font.weight.strong : Looks.font.weight.regular
            color: crumbItem.last || crumbMouse.containsMouse ? Looks.colors.fg : Looks.colors.subfg
            elide: Text.ElideRight
        }
        MouseArea {
            id: crumbMouse
            enabled: !crumbItem.last
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: crumbItem.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Looks.settings.canvas
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.BackButton
        onClicked: root.goBack()
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return
            if (event.key === Qt.Key_Backspace) {
                root.goBack()
                event.accepted = true
            } else if (event.text.length > 0 && event.text.trim().length > 0) {
                root.enterSearch(event.text)
                event.accepted = true
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Lattice.space3
        spacing: Lattice.space3

        Item {
            id: navPane
            Layout.fillHeight: true
            Layout.preferredWidth: root.navExpanded ? Lattice.s(240) : Lattice.s(56)
            clip: true

            Behavior on Layout.preferredWidth {
                animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.slow : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.arrive }
            }


            ColumnLayout {
                id: paneColumn
                anchors {
                    fill: parent
                    topMargin: Lattice.space3
                    bottomMargin: Lattice.space3
                    leftMargin: Lattice.space2
                    rightMargin: Lattice.space2
                }
                spacing: Looks.dp(4)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Lattice.s(60)
                    Layout.leftMargin: Lattice.space2
                    Layout.rightMargin: Lattice.space2
                    spacing: Lattice.space3
                    WUserAvatar {
                        sourceSize: Qt.size(Lattice.s(40), Lattice.s(40))
                    }
                    ColumnLayout {
                        visible: root.navExpanded
                        Layout.fillWidth: true
                        spacing: Lattice.space1
                        LText {
                            Layout.fillWidth: true
                            kind: "bodyStrong"
                            text: SystemInfo.displayName || SystemInfo.username
                        }
                        LText {
                            Layout.fillWidth: true
                            kind: "caption"
                            color: Lattice.textSecondary
                            text: Translation.tr("Settings")
                        }
                    }
                }
                Flickable {
                    id: navFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: Lattice.space3
                    contentHeight: navColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    activeFocusOnTab: true
                    Accessible.role: Accessible.List
                    Keys.onUpPressed: if (root.activeCategory > 0) root.openCategory(root.activeCategory - 1)
                    Keys.onDownPressed: if (root.activeCategory < root.categories.length - 1) root.openCategory(root.activeCategory + 1)

                    Item {
                        id: navColumn
                        width: navFlick.width
                        implicitHeight: navList.implicitHeight

                        ColumnLayout {
                            id: navList
                            width: parent.width
                            spacing: Lattice.space1

                            Repeater {
                                model: root.categories

                                ColumnLayout {
                                    id: group
                                    required property int index
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 0
                                    visible: group.modelData.apart !== true

                                    NavEntry {
                                        id: navEntry
                                        category: group.index
                                        selected: root.activeCategory === group.index
                                        ownPlate: true
                                        FluentIcon {
                                            icon: group.modelData.icon
                                            filled: navEntry.selected
                                            implicitSize: Lattice.s(18)
                                            color: navEntry.selected ? Lattice.accent : Lattice.textSecondary
                                        }
                                        LText {
                                            visible: root.navExpanded
                                            Layout.fillWidth: true
                                            text: group.modelData.name
                                            strong: navEntry.selected
                                        }
                                        LIcon {
                                            visible: root.navExpanded && group.modelData.pages.length > 1
                                            name: navEntry.selected ? "chevron-down" : "chevron-right"
                                            size: Lattice.s(12)
                                            color: Lattice.textTertiary
                                        }
                                    }
                                    Repeater {
                                        model: root.navExpanded && navEntry.selected && group.modelData.pages.length > 1 ? group.modelData.pages : []
                                        delegate: Item {
                                            id: child
                                            required property int modelData
                                            Layout.fillWidth: true
                                            implicitHeight: Lattice.s(32)
                                            readonly property bool selected: root.landingCategory < 0 && root.currentPage === child.modelData
                                            activeFocusOnTab: visible
                                            Accessible.role: Accessible.Link
                                            Accessible.name: root.pages[child.modelData]?.name ?? ""
                                            Keys.onReturnPressed: root.openPage(child.modelData)
                                            Keys.onEnterPressed: root.openPage(child.modelData)
                                            Keys.onSpacePressed: root.openPage(child.modelData)
                                            Rectangle {
                                                anchors.fill: parent
                                                anchors.leftMargin: Lattice.s(24)
                                                radius: Lattice.radiusControl
                                                color: child.selected ? Lattice.selected : childPointer.pressed ? Lattice.subtlePressed : childPointer.hovered ? Lattice.subtleHover : "transparent"
                                            }
                                            LText {
                                                anchors.left: parent.left
                                                anchors.leftMargin: Lattice.s(44)
                                                anchors.right: parent.right
                                                anchors.rightMargin: Lattice.space2
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.pages[child.modelData]?.name ?? ""
                                                color: child.selected ? Lattice.text : Lattice.textSecondary
                                                strong: child.selected
                                                kind: "caption"
                                            }
                                            LPointer {
                                                id: childPointer
                                                anchors.fill: parent
                                                onClicked: root.openPage(child.modelData)
                                                cursorShape: Qt.PointingHandCursor
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                NavEntry {
                    id: person
                    visible: root.aboutCategory >= 0
                    category: root.aboutCategory
                    selected: root.activeCategory === root.aboutCategory
                    ownPlate: true
                    implicitHeight: Lattice.s(36)
                    LIcon {
                        name: "info"
                        size: Lattice.s(18)
                        color: person.selected ? Lattice.accent : Lattice.textSecondary
                    }
                    LText {
                        visible: root.navExpanded
                        Layout.fillWidth: true
                        text: Translation.tr("About")
                        strong: person.selected
                    }
                }

                WBorderlessButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Looks.settings.navItemHeight
                    Accessible.name: root.navExpanded ? Translation.tr("Collapse") : Translation.tr("Expand")
                    contentItem: RowLayout {
                        spacing: Looks.dp(14)
                        FluentIcon {
                            Layout.leftMargin: Looks.dp(14)
                            icon: root.navExpanded ? "panel-left-contract" : "panel-left-expand"
                            implicitSize: Looks.dp(16)
                            color: Looks.colors.subfg
                        }
                        WText {
                            visible: root.navExpanded
                            Layout.fillWidth: true
                            text: Translation.tr("Collapse")
                            font.pixelSize: Looks.settings.body
                            color: Looks.colors.subfg
                        }
                    }
                    onClicked: root.navExpanded = !root.navExpanded
                }
            }
        }

        Item {
            id: contentLayer
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property int sidePadding: width < Lattice.s(640) ? Lattice.space5 : Lattice.space8
            readonly property int columnWidth: Math.max(0, Math.min(width - sidePadding * 2, Lattice.s(1000)))
            readonly property real pageScroll: {
                if (root.landingCategory >= 0)
                    return landing.contentY
                pageRepeater.count
                const loader = pageRepeater.itemAt(root.currentPage)
                return loader && loader.item && loader.item.contentY !== undefined ? loader.item.contentY : 0
            }

            Item {
                id: header
                z: 2
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: homeCommands.visible ? homeCommands.y + homeCommands.height + Looks.dp(12)
                    : titleColumn.y + titleColumn.implicitHeight + Looks.dp(14)

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Looks.settings.cardStroke
                    opacity: contentLayer.pageScroll > 2 ? 1 : 0
                    Behavior on opacity {
                        animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.medium : 0 }
                    }
                }

                Rectangle {
                    id: addressBar
                    readonly property var cat: root.categories[root.activeCategory] ?? null
                    readonly property bool nested: addressBar.cat !== null && addressBar.cat.pages.length > 1 && root.landingCategory < 0
                    x: contentLayer.sidePadding
                    y: Looks.dp(16)
                    width: contentLayer.columnWidth
                    height: Looks.settings.addressBar
                    radius: Looks.settings.radiusMedium
                    color: "transparent"
                    border.width: 0
                    Behavior on color {
                        animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromeHover : 0 }
                    }
                    Behavior on border.color {
                        animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromePress : 0 }
                    }
                    HoverHandler { id: barHover; cursorShape: root.searching ? Qt.IBeamCursor : Qt.ArrowCursor }


                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Looks.dp(4)
                        anchors.rightMargin: Looks.dp(4)
                        spacing: Looks.dp(4)

                        WBorderlessButton {
                            implicitWidth: Looks.dp(32)
                            implicitHeight: Looks.dp(32)
                            radius: Looks.settings.radiusSmall
                            enabled: root.history.length > 0
                            Accessible.name: Translation.tr("Back")
                            onClicked: root.goBack()
                            contentItem: FluentIcon {
                                anchors.centerIn: parent
                                icon: "arrow-left"
                                implicitSize: Looks.dp(16)
                                color: Looks.colors.fg
                                opacity: parent.enabled ? 1 : 0.35
                            }
                            WToolTip {
                                visible: parent.hovered && parent.enabled
                                text: Translation.tr("Back")
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Looks.dp(20)
                            Layout.rightMargin: Looks.dp(6)
                            color: Looks.settings.stroke
                        }

                        FluentIcon {
                            visible: !root.searching && contentLayer.width > Lattice.s(480)
                            icon: addressBar.cat?.icon ?? "settings"
                            implicitSize: Looks.dp(16)
                            color: Looks.colors.subfg
                        }

                        RowLayout {
                            id: path
                            visible: !root.searching
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: Lattice.space2
                            spacing: Lattice.space2
                            Crumb {
                                visible: addressBar.nested
                                text: addressBar.cat?.name ?? ""
                                onClicked: {
                                    root.remember()
                                    root.landingCategory = root.activeCategory
                                }
                            }
                            FluentIcon {
                                visible: addressBar.nested
                                icon: "chevron-right"
                                implicitSize: Looks.dp(16)
                                color: Looks.colors.subfg
                            }
                            Crumb {
                                last: true
                                text: root.landingCategory >= 0 || !addressBar.nested ? (addressBar.cat?.name ?? "") : (root.pages[root.currentPage]?.name ?? "")
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                        }

                        Item {
                            visible: root.searching
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: Looks.dp(4)
                            Rectangle {
                                anchors.fill: parent
                                radius: Lattice.radiusControl
                                color: Lattice.input
                                border.width: 1
                                border.color: Lattice.strokeControl
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: searchInput.activeFocus ? 2 : 1
                                    color: searchInput.activeFocus ? Lattice.accent : Lattice.strong
                                }
                            }
                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                anchors.leftMargin: Lattice.space3
                                anchors.rightMargin: Lattice.space3
                                verticalAlignment: Text.AlignVCenter
                                cursorDelegate: TextCursor { accent: Looks.colors.accent }
                                color: Looks.colors.fg
                                selectionColor: Looks.colors.accent
                                selectedTextColor: Looks.colors.accentFg
                                font.family: Looks.font.family.ui
                                font.pixelSize: Looks.settings.body
                                clip: true
                                Accessible.name: Translation.tr("Find a setting")
                                onActiveFocusChanged: if (!activeFocus && text.length === 0) root.searching = false
                                onTextChanged: {
                                    root.searchText = text
                                    root.recomputeSearchResults()
                                    searchResultsList.currentIndex = root.searchResults.length > 0 ? 0 : -1
                                }
                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Down && root.searchResults.length > 0) {
                                        searchResultsList.currentIndex = Math.min(searchResultsList.currentIndex + 1, searchResultsList.count - 1)
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Up && root.searchResults.length > 0) {
                                        searchResultsList.currentIndex = Math.max(searchResultsList.currentIndex - 1, 0)
                                        event.accepted = true
                                    } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && root.searchResults.length > 0) {
                                        root.openSearchResult(root.searchResults[Math.max(0, searchResultsList.currentIndex)])
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Escape) {
                                        if (text.length > 0)
                                            text = ""
                                        else
                                            root.leaveSearch()
                                        event.accepted = true
                                    }
                                }
                            }
                            WText {
                                anchors.left: parent.left
                                anchors.leftMargin: Lattice.space3
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: Translation.tr("Find a setting")
                                font.pixelSize: Looks.settings.body
                                color: Looks.colors.subfg
                            }
                        }

                        Rectangle {
                            visible: !root.searching
                            Layout.preferredWidth: Math.min(Lattice.s(240), addressBar.width * 0.45)
                            Layout.preferredHeight: Lattice.controlHeight
                            radius: Lattice.radiusControl
                            color: searchPlate.hovered ? Lattice.fillHover : Lattice.input
                            border.width: 1
                            border.color: Lattice.strokeControl
                            LIcon {
                                x: Lattice.space3
                                anchors.verticalCenter: parent.verticalCenter
                                name: "search"
                                size: Lattice.iconSize
                                color: Lattice.textSecondary
                            }
                            LText {
                                anchors.left: parent.left
                                anchors.leftMargin: Lattice.s(32)
                                anchors.right: parent.right
                                anchors.rightMargin: Lattice.space3
                                anchors.verticalCenter: parent.verticalCenter
                                text: Translation.tr("Find a setting")
                                color: Lattice.textSecondary
                            }
                            LPointer {
                                id: searchPlate
                                anchors.fill: parent
                                onClicked: root.enterSearch("")
                            }
                        }

                        WBorderlessButton {
                            visible: root.searching
                            implicitWidth: Looks.dp(32)
                            implicitHeight: Looks.dp(32)
                            radius: Looks.settings.radiusSmall
                            Accessible.name: root.searching ? Translation.tr("Clear") : Translation.tr("Find a setting")
                            onClicked: root.searching ? root.leaveSearch() : root.enterSearch("")
                            contentItem: FluentIcon {
                                anchors.centerIn: parent
                                icon: root.searching ? "dismiss" : "search"
                                implicitSize: Looks.dp(16)
                                color: root.searching ? Looks.colors.subfg : Looks.colors.fg
                            }
                        }
                        LButton {
                            kind: "subtle"
                            icon: "dismiss"
                            tip: Translation.tr("Close")
                            onClicked: root.closeRequested()
                        }
                    }
                }

                ColumnLayout {
                    id: titleColumn
                    x: contentLayer.sidePadding
                    y: addressBar.y + addressBar.height + Lattice.space5
                    width: contentLayer.columnWidth
                    spacing: Looks.dp(2)
                    transform: Translate { id: titleShift }

                    ParallelAnimation {
                        id: titleIn
                        NumberAnimation { target: titleColumn; property: "opacity"; from: 0.2; to: 1; duration: Looks.transition.enabled ? Looks.transition.duration.page - 160 : 0; easing.type: Easing.OutCubic }
                        NumberAnimation { target: titleShift; property: "x"; from: Looks.dp(-10); to: 0; duration: Looks.transition.enabled ? Looks.transition.duration.page : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.arrive }
                    }

                    WText {
                        Layout.fillWidth: true
                        text: root.landingCategory >= 0 ? (addressBar.cat?.name ?? "") : (root.pages[root.currentPage]?.name ?? "")
                        font.pixelSize: Looks.settings.title
                        font.weight: Looks.font.weight.strong
                        elide: Text.ElideRight
                        Accessible.role: Accessible.Heading
                    }
                    WText {
                        Layout.fillWidth: true
                        text: root.landingCategory >= 0 ? (addressBar.cat?.desc ?? "") : (root.pages[root.currentPage]?.desc ?? "")
                        visible: text.length > 0
                        font.pixelSize: Looks.settings.body
                        color: Looks.colors.subfg
                        elide: Text.ElideRight
                    }
                }
                RowLayout {
                    id: homeCommands
                    visible: false
                    x: contentLayer.sidePadding
                    y: titleColumn.y + titleColumn.implicitHeight + Looks.dp(16)
                    width: contentLayer.columnWidth
                    height: Looks.dp(108)
                    spacing: Looks.dp(8)
                    PageTile { page: 3; Layout.fillHeight: true }
                    PageTile { page: 22; Layout.fillHeight: true }
                    PageTile { page: 8; Layout.fillHeight: true }
                }
            }

            Rectangle {
                id: searchResultsDropdown
                readonly property bool shown: root.searching && root.searchText.length > 0
                x: addressBar.x
                y: addressBar.y + addressBar.height + Looks.dp(6)
                z: 10
                width: addressBar.width
                height: Math.min(root.searchResults.length > 0 ? searchResultsList.contentHeight + Looks.dp(12) : noResultsCol.implicitHeight + Looks.dp(32),
                    contentLayer.height - y - Looks.dp(24))
                radius: Looks.settings.radiusLarge
                color: Lattice.sheet
                border.width: 1
                border.color: Lattice.strokeSurface
                visible: opacity > 0
                opacity: shown ? 1 : 0
                transform: Translate {
                    y: searchResultsDropdown.shown ? 0 : Looks.dp(-6)
                    Behavior on y {
                        animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.chromePanel : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.arrive }
                    }
                }
                Behavior on opacity {
                    animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.normal : 0; easing.type: Easing.OutCubic }
                }

                ListView {
                    id: searchResultsList
                    anchors.fill: parent
                    anchors.margins: Looks.dp(6)
                    visible: root.searchResults.length > 0
                    spacing: Looks.dp(2)
                    model: root.searchResults
                    clip: true
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: WScrollBar {}

                    delegate: Rectangle {
                        id: resultDelegate
                        required property var modelData
                        required property int index
                        readonly property bool current: resultDelegate.ListView.isCurrentItem
                        readonly property var cat: root.categories[root.categoryOf(resultDelegate.modelData.pageIndex)] ?? null
                        width: searchResultsList.width
                        height: Looks.dp(50)
                        radius: Looks.settings.radiusMedium
                        color: resultMouse.pressed ? Looks.settings.tilePressed
                            : resultDelegate.current ? Looks.colors.accentWash
                            : resultMouse.containsMouse ? Looks.settings.tile : "transparent"
                        Behavior on color {
                            animation: ColorAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.ultraFast : 0 }
                        }
                        MouseArea {
                            id: resultMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: searchResultsList.currentIndex = resultDelegate.index
                            onClicked: root.openSearchResult(resultDelegate.modelData)
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Looks.dp(14)
                            anchors.rightMargin: Looks.dp(14)
                            spacing: Looks.dp(14)
                            FluentIcon {
                                icon: root.pages[resultDelegate.modelData.pageIndex]?.icon || "settings"
                                implicitSize: Looks.dp(16)
                                color: resultDelegate.current ? Looks.colors.accent : Looks.colors.subfg
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: resultDelegate.modelData.labelHighlighted || resultDelegate.modelData.label || ""
                                    textFormat: Text.StyledText
                                    font.family: Looks.font.family.ui
                                    font.pixelSize: Looks.settings.body
                                    color: Looks.colors.fg
                                    elide: Text.ElideRight
                                }
                                WText {
                                    Layout.fillWidth: true
                                    text: [resultDelegate.cat && resultDelegate.cat.pages.length > 1 ? resultDelegate.cat.name : "",
                                        resultDelegate.modelData.pageName, resultDelegate.modelData.section].filter(t => t).join(" › ")
                                    font.pixelSize: Looks.settings.caption
                                    color: Looks.colors.subfg
                                    elide: Text.ElideRight
                                }
                            }
                            FluentIcon {
                                icon: "arrow-enter-left"
                                implicitSize: Looks.dp(16)
                                color: Looks.colors.subfg
                                opacity: resultDelegate.current ? 1 : 0
                            }
                        }
                    }
                }

                ColumnLayout {
                    id: noResultsCol
                    visible: root.searchResults.length === 0
                    anchors.centerIn: parent
                    width: parent.width - Looks.dp(24)
                    spacing: Looks.dp(6)
                    MascotImage {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Looks.dp(84)
                        Layout.preferredHeight: Looks.dp(84)
                        pose: "settings-judging"
                        surface: "emptyStates"
                    }
                    WText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Voice.miss(Translation.tr("No results"), root.searchText)
                        font.pixelSize: Looks.settings.caption
                        color: Looks.colors.subfg
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Item {
                id: pageStack
                anchors.fill: parent
                anchors.topMargin: header.height
                visible: root.landingCategory < 0
                property int keepRadius: 0

                Repeater {
                    id: pageRepeater
                    model: root.pages.length

                    Loader {
                        id: pageLoader
                        required property int index
                        anchors.fill: parent
                        active: root.loadEnabled && root.landingCategory < 0 && Math.abs(index - root.currentPage) <= pageStack.keepRadius
                        asynchronous: index !== root.currentPage
                        source: root.pages[index].component
                        visible: index === root.currentPage && status === Loader.Ready
                        enabled: visible
                        onLoaded: if (item && item.hasOwnProperty("showHeader")) {
                            item.showHeader = false
                            item.sidePadding = Qt.binding(() => contentLayer.sidePadding)
                        }

                        Connections {
                            target: pageLoader.item
                            ignoreUnknownSignals: true
                            function onNavigateRequested(pageIndex) {
                                if (pageIndex < 0 || pageIndex >= root.pages.length)
                                    return
                                root.openPage(pageIndex)
                            }
                        }
                    }
                }
            }

            Flickable {
                id: landing
                anchors.fill: parent
                anchors.topMargin: header.height
                visible: root.landingCategory >= 0
                clip: true
                contentHeight: landingColumn.implicitHeight + Looks.dp(40)
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: WScrollBar {}

                ColumnLayout {
                    id: landingColumn
                    x: contentLayer.sidePadding
                    y: Looks.dp(4)
                    width: contentLayer.columnWidth
                    spacing: Looks.dp(20)
                    transform: Translate { id: landingShift }

                    ParallelAnimation {
                        id: landingIn
                        NumberAnimation { target: landingColumn; property: "opacity"; from: 0; to: 1; duration: Looks.transition.enabled ? Looks.transition.duration.page - 160 : 0; easing.type: Easing.OutCubic }
                        NumberAnimation { target: landingShift; property: "y"; from: Looks.dp(18); to: 0; duration: Looks.transition.enabled ? Looks.transition.duration.page : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.arrive }
                    }

                    Rectangle {
                        id: hero
                        readonly property string kind: root.landingCategory >= 0 ? (root.categories[root.landingCategory].hero ?? "") : ""
                        visible: hero.kind !== ""
                        Layout.fillWidth: true
                        implicitHeight: heroRow.implicitHeight + Looks.settings.cardPadding * 2
                        radius: Looks.settings.radiusXLarge
                        color: Looks.settings.card
                        border.width: 1
                        border.color: Looks.settings.cardStroke

                        RowLayout {
                            id: heroRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Looks.settings.cardPadding
                            spacing: Looks.dp(24)

                            Rectangle {
                                readonly property real span: landingColumn.width > Looks.dp(820) ? Looks.dp(256) : Looks.dp(192)
                                visible: hero.kind === "desktop"
                                Layout.preferredWidth: span
                                Layout.preferredHeight: Math.round(span * 9 / 16)
                                radius: Looks.settings.radiusMedium
                                color: String(Wallpapers.effectiveWallpaperUrl) === "" ? Looks.settings.wallpaperStandIn : Looks.colors.bg0Opaque
                                clip: true
                                StyledImage {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    source: hero.visible && hero.kind === "desktop" ? Wallpapers.effectiveWallpaperUrl : ""
                                    sourceSize.width: 512
                                    asynchronous: true
                                    cache: false
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Looks.settings.cardStroke
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Looks.dp(4)

                                WText {
                                    Layout.fillWidth: true
                                    text: hero.kind === "system" ? (SystemInfo.hostname || SystemInfo.distroName) : Translation.tr("Your desktop")
                                    font.pixelSize: Looks.settings.subtitle
                                    font.weight: Looks.font.weight.strong
                                    elide: Text.ElideRight
                                }
                                WText {
                                    Layout.fillWidth: true
                                    text: hero.kind === "system"
                                        ? [SystemInfo.distroName, SystemInfo.windowingSystem].filter(t => t && t !== "Unknown").join(" · ")
                                        : decodeURIComponent(String(Wallpapers.effectiveWallpaperUrl).split("/").pop() || "")
                                    font.pixelSize: Looks.settings.body
                                    color: Looks.colors.subfg
                                    elide: Text.ElideMiddle
                                }
                                Flow {
                                    visible: hero.kind === "system"
                                    Layout.fillWidth: true
                                    Layout.topMargin: Looks.dp(8)
                                    spacing: Looks.dp(6)
                                    Repeater {
                                        model: hero.kind === "system" ? Array.from(Quickshell.screens) : []
                                        Rectangle {
                                            id: screenChip
                                            required property var modelData
                                            implicitWidth: chipRow.implicitWidth + Looks.dp(20)
                                            implicitHeight: Looks.dp(28)
                                            radius: height / 2
                                            color: Looks.settings.tile
                                            border.width: 1
                                            border.color: Looks.settings.cardStroke
                                            RowLayout {
                                                id: chipRow
                                                anchors.centerIn: parent
                                                spacing: Looks.dp(6)
                                                FluentIcon { icon: "desktop"; implicitSize: Looks.dp(16); color: Looks.colors.subfg }
                                                WText {
                                                    text: (screenChip.modelData?.name ?? "") + "  " + (screenChip.modelData?.width ?? 0) + "×" + (screenChip.modelData?.height ?? 0)
                                                    font.pixelSize: Looks.settings.caption
                                                }
                                            }
                                        }
                                    }
                                }
                                Flow {
                                    visible: hero.kind === "desktop"
                                    Layout.fillWidth: true
                                    Layout.topMargin: Looks.dp(12)
                                    spacing: Looks.dp(8)
                                    PillButton {
                                        accent: true
                                        icon: "image"
                                        text: Translation.tr("Change wallpaper")
                                        onClicked: ShellExec.ipc("wallpaperSelector", "toggle")
                                    }
                                    Rectangle {
                                        implicitWidth: modeRow.implicitWidth + Looks.dp(8)
                                        implicitHeight: Looks.dp(34)
                                        radius: height / 2
                                        color: Looks.settings.tile
                                        border.width: 1
                                        border.color: Looks.settings.cardStroke
                                        Rectangle {
                                            x: Looks.dp(4) + (Looks.dark ? lightHalf.width : 0)
                                            y: Looks.dp(4)
                                            width: Looks.dark ? darkHalf.width : lightHalf.width
                                            height: parent.height - Looks.dp(8)
                                            radius: height / 2
                                            color: Looks.colors.accent
                                            Behavior on x {
                                                animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.slow : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.arrive }
                                            }
                                        }
                                        Row {
                                            id: modeRow
                                            anchors.centerIn: parent
                                            ModeHalf {
                                                id: lightHalf
                                                dark: false
                                                icon: "weather-sunny"
                                                label: Translation.tr("Light mode")
                                            }
                                            ModeHalf {
                                                id: darkHalf
                                                dark: true
                                                icon: "weather-moon"
                                                label: Translation.tr("Dark mode")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 1
                        columnSpacing: Looks.dp(8)
                        rowSpacing: Looks.dp(8)
                        Repeater {
                            model: root.landingCategory >= 0 ? root.categories[root.landingCategory].pages : []
                            PageTile {
                                required property int modelData
                                page: modelData
                            }
                        }
                    }
                }
            }
        }
    }

    Shortcut {
        sequences: [StandardKey.Find, "Ctrl+L"]
        onActivated: root.enterSearch(searchInput.text)
    }
    Shortcut {
        sequence: "Alt+Left"
        onActivated: root.goBack()
    }
}
