pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import "network_model.js" as NetworkModel

AbstractBackgroundWidget {
    id: root
    configEntryName: "custom.inir-scope-light"
    defaultConfig: ({ placementStrategy: "free", widgetScale: 100, widgetOpacity: 100,
        colorMode: "auto", showBackground: true, backgroundOpacity: 0.75,
        borderWidth: 1, borderOpacity: 0.2, cornerRadius: -1, useBlur: false, x: 240, y: 240 })
    needsColText: true
    widgetSurfaceEnabled: true
    resizableAxes: ({ uniform: "widgetScale" })
    resizeMinWidth: 370
    resizeMinHeight: 220
    implicitWidth: Math.round(460 * root.scaleFactor)
    implicitHeight: Math.round((260 + Math.max(1, Math.min(root.currentRows.length, root.maxRows)) * 70) * root.scaleFactor)

    component PrivacyMask: Item {
        width: 95 * root.scaleFactor
        height: 13 * root.scaleFactor
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4 * root.scaleFactor
            opacity: 0.3
            layer.enabled: visible
            layer.effect: MultiEffect { blurEnabled: true; blur: 0.35; blurMax: 8 }
            Repeater {
                model: [16, 10, 19, 12, 17]
                delegate: Rectangle {
                    required property int modelData
                    width: modelData * root.scaleFactor
                    height: 3 * root.scaleFactor
                    radius: height / 2
                    color: root.widgetInk
                }
            }
        }
    }
    property bool hideAddresses: false
    function displayAddress(value): string { return root.hideAddresses ? " " : String(value || "") }
    property string selectedTab: "network"
    property var rows: []
    property bool loaded: false
    property string error: ""
    property string requestedTab: ""
    property int page: 0
    property string query: ""
    property string networkFilter: "All"
    property bool sortActivity: false
    property var expandedGroups: ({})
    readonly property int maxRows: Math.max(3, Math.min(12, Number(CustomWidgets.getConfigValue("inir-scope-light", "maxRows", 6))))
    readonly property int refreshSeconds: Math.max(2, Math.min(60, Number(CustomWidgets.getConfigValue("inir-scope-light", "refreshSeconds", 5))))
    readonly property var currentRows: root.selectedTab === "network" ? NetworkModel.build(root.rows, root.query, root.networkFilter, root.sortActivity, root.expandedGroups) : root.rows.filter(row => (row.name + " " + row.description).toLowerCase().includes(root.query.trim().toLowerCase()))
    readonly property int pages: Math.max(1, Math.ceil(root.currentRows.length / root.maxRows))
    onCurrentRowsChanged: root.clampPage()
    onMaxRowsChanged: root.clampPage()
    property var previousCounters: ({})
    property double previousTime: 0
    readonly property string helperPath: decodeURIComponent(Qt.resolvedUrl("snapshot.py").toString().replace(/^file:\/\//, ""))
    readonly property int padding: Math.round(16 * root.scaleFactor)

    function clampPage(): void {
        const count = Math.max(1, Math.ceil(root.currentRows.length / Math.max(1, root.maxRows)))
        root.page = Math.max(0, Math.min(root.page, count - 1))
    }
    function toggleGroup(key): void {
        const next = Object.assign({}, root.expandedGroups)
        next[key] = !next[key]
        root.expandedGroups = next
    }
    function refresh(): void {
        if (!root.visible || probe.running) return
        root.requestedTab = root.selectedTab
        probe.command = ["python3", root.helperPath, root.requestedTab]
        probe.running = true
    }
    function serviceStatus(row): string {
        const startup = row.unit_state === "enabled" || row.unit_state === "enabled-runtime" ? Translation.tr("Enabled at startup") : Translation.tr("Startup state unavailable")
        const runtime = row.active === "active" && row.sub === "running" ? Translation.tr("Running") : Translation.tr("Runtime state unavailable")
        return runtime + " · " + startup
    }
    function speed(rate): string {
        if (rate === null || rate === undefined) return "—"
        return rate >= 1048576 ? (rate / 1048576).toFixed(1) + " MiB/s" : (rate / 1024).toFixed(1) + " KiB/s"
    }
    function withRates(entries): var {
        const now = Date.now()
        const elapsed = (now - root.previousTime) / 1000
        const next = ({})
        const result = entries.map(row => {
            row.rxRate = null; row.txRate = null
            const key = row.cookie ? row.cookie + "|" + row.local + "|" + row.remote + "|" + row.protocol : ""
            const old = key ? root.previousCounters[key] : null
            if (old && elapsed > 0 && elapsed < 120) {
                if (row.received !== null && old.received !== null && row.received >= old.received) row.rxRate = (row.received - old.received) / elapsed
                if (row.sent !== null && old.sent !== null && row.sent >= old.sent) row.txRate = (row.sent - old.sent) / elapsed
            }
            if (key) next[key] = { received: row.received, sent: row.sent }
            return row
        })
        root.previousCounters = next
        root.previousTime = now
        return result
    }
    onSelectedTabChanged: {
        root.rows = []
        root.page = 0
        searchField.text = ""
        root.query = ""
        root.loaded = false
        root.error = ""
        root.previousCounters = ({})
        root.previousTime = 0
        if (root.visible) refreshSoon.restart()
    }
    onVisibleChanged: if (!root.visible && probe.running) probe.running = false
    Timer {
        id: refreshSoon
        interval: 0
        onTriggered: root.refresh()
    }
    Timer {
        interval: root.refreshSeconds * 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && (root.motionActive || !root.loaded)
        onTriggered: root.refresh()
    }
    Process {
        id: probe
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: failure }
        onExited: (code, status) => {
            if (root.requestedTab !== root.selectedTab) {
                if (root.visible) refreshSoon.restart()
                return
            }
            root.loaded = true
            if (code !== 0) {
                root.error = failure.text.trim() || Translation.tr("Could not read the snapshot.")
                root.rows = []
                return
            }
            try {
                const snapshot = JSON.parse(output.text)
                root.rows = root.selectedTab === "network" ? root.withRates(snapshot.rows) : snapshot.rows
                root.error = ""
            } catch (e) {
                root.error = Translation.tr("Invalid response from the snapshot helper.")
                root.rows = []
            }
        }
    }

    WidgetSurface {
        anchors.fill: parent
        widget: root
        shown: root.backgroundOpacity > 0 || root.borderWidth > 0 || root.effectiveBlur
        surfaceColor: root.widgetInk
        surfaceAccent: root.widgetAccent3
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Math.round(7 * root.scaleFactor)
        RowLayout {
            Layout.fillWidth: true
            MaterialSymbol { text: "lan"; iconSize: Math.round(19 * root.scaleFactor); color: root.widgetAccentVisible }
            Text {
                Layout.fillWidth: true
                text: Translation.tr("iNiR Scope Light")
                color: root.widgetInk
                font.pixelSize: 15 * root.scaleFactor // literal: matches iNiR Scope
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                objectName: "privacyToggle"
                implicitWidth: 28 * root.scaleFactor; implicitHeight: 28 * root.scaleFactor; padding: 0
                Accessible.name: root.hideAddresses ? Translation.tr("Show IP addresses") : Translation.tr("Hide IP addresses")
                onClicked: root.hideAddresses = !root.hideAddresses
                background: Rectangle { radius: 8 * root.scaleFactor; color: root.hideAddresses ? ColorUtils.applyAlpha(root.widgetAccentVisible, 0.16) : "transparent" }
                contentItem: MaterialSymbol { text: root.hideAddresses ? "visibility_off" : "visibility"; iconSize: Math.round(18 * root.scaleFactor); color: root.hideAddresses ? root.widgetAccentVisible : root.widgetInkMuted; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            }
            Text {
                text: !root.loaded || root.error ? "—" : root.selectedTab === "network" ? Translation.tr("%1 connections").arg(root.rows.length) : Translation.tr("%1 services").arg(root.rows.length)
                color: root.widgetAccentVisible
                font.pixelSize: 11 * root.scaleFactor // literal: matches iNiR Scope
                font.weight: Font.DemiBold
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6 * root.scaleFactor
            Repeater {
                model: [{ key: "network", label: Translation.tr("Connections") }, { key: "user", label: Translation.tr("User") }, { key: "system", label: Translation.tr("System") }]
                delegate: Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                    id: tabButton
                    required property var modelData
                    implicitWidth: tabLabel.implicitWidth + 22 * root.scaleFactor
                    implicitHeight: 27 * root.scaleFactor
                    padding: 0
                    onClicked: root.selectedTab = modelData.key
                    background: Rectangle {
                        radius: 9 * root.scaleFactor
                        color: ColorUtils.applyAlpha(root.selectedTab === tabButton.modelData.key ? root.widgetAccentVisible : root.widgetInk, root.selectedTab === tabButton.modelData.key ? 0.2 : 0.05)
                    }
                    contentItem: Text {
                        id: tabLabel
                        text: tabButton.modelData.label
                        color: root.selectedTab === tabButton.modelData.key ? root.widgetAccentVisible : root.widgetInkMuted
                        font.pixelSize: 11 * root.scaleFactor // literal: matches iNiR Scope
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: root.selectedTab === "network" ? Translation.tr("Live · established TCP · connected UDP") : root.selectedTab === "user" ? Translation.tr("Enabled user services · read only") : Translation.tr("Enabled or running system services · read only")
            color: root.widgetInkMuted
            font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
            elide: Text.ElideRight
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6 * root.scaleFactor
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28 * root.scaleFactor
                radius: 8 * root.scaleFactor
                color: ColorUtils.applyAlpha(root.widgetInk, 0.07)
                TextInput {
                    id: searchField
                    objectName: "connectionSearch"
                    anchors.fill: parent
                    anchors.leftMargin: 9 * root.scaleFactor
                    anchors.rightMargin: 9 * root.scaleFactor
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.widgetInk
                    font.pixelSize: 11 * root.scaleFactor // literal: matches iNiR Scope
                    selectByMouse: true
                    echoMode: root.hideAddresses ? TextInput.Password : TextInput.Normal
                    clip: true
                    onTextChanged: { root.query = text; root.page = 0 }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !searchField.text.length && !searchField.activeFocus
                        text: root.selectedTab === "network" ? Translation.tr("Search name, PID or IP") : Translation.tr("Search service")
                        color: root.widgetInkMuted
                        font.pixelSize: 11 * root.scaleFactor // literal: matches iNiR Scope
                    }
                }
            }
            Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                id: filterButton
                visible: root.selectedTab === "network"
                implicitWidth: filterLabel.implicitWidth + 16 * root.scaleFactor
                implicitHeight: 28 * root.scaleFactor
                padding: 0
                onClicked: {
                    const order = ["All", "TCP", "UDP", "local", "external"]
                    root.networkFilter = order[(order.indexOf(root.networkFilter) + 1) % order.length]
                    root.page = 0
                }
                background: Rectangle { radius: 8 * root.scaleFactor; color: ColorUtils.applyAlpha(root.widgetAccentVisible, 0.14) }
                contentItem: Text {
                    id: filterLabel
                    text: root.networkFilter === "local" ? Translation.tr("Local") : root.networkFilter === "external" ? Translation.tr("External") : root.networkFilter === "All" ? Translation.tr("All") : root.networkFilter
                    color: root.widgetAccentVisible
                    font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
            }
            Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                visible: root.selectedTab === "network"
                implicitWidth: orderLabel.implicitWidth + 16 * root.scaleFactor
                implicitHeight: 28 * root.scaleFactor
                padding: 0
                onClicked: { root.sortActivity = !root.sortActivity; root.page = 0 }
                background: Rectangle { radius: 8 * root.scaleFactor; color: ColorUtils.applyAlpha(root.widgetInk, 0.07) }
                contentItem: Text {
                    id: orderLabel
                    text: root.sortActivity ? Translation.tr("Activity ↓") : Translation.tr("Name ↕")
                    color: root.widgetInkMuted
                    font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
            }
        }
        Text {
            Layout.fillWidth: true
            visible: !root.loaded || root.error.length > 0 || root.currentRows.length === 0
            text: !root.loaded ? Translation.tr("Loading…") : root.error || (root.rows.length ? Translation.tr("No items match the search or filter.") : Translation.tr("No items found."))
            color: root.widgetInkMuted
            wrapMode: Text.Wrap
            font.pixelSize: 12 * root.scaleFactor // literal: matches iNiR Scope
        }
        Repeater {
            model: root.currentRows.slice(root.page * root.maxRows, (root.page + 1) * root.maxRows)
            delegate: Rectangle {
                id: card
                objectName: "scopeRow"
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 63 * root.scaleFactor
                radius: 10 * root.scaleFactor
                color: ColorUtils.applyAlpha(root.widgetInk, 0.055)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10 * root.scaleFactor
                    anchors.rightMargin: 7 * root.scaleFactor
                    spacing: 8 * root.scaleFactor
                    Rectangle { width: 5 * root.scaleFactor; height: width; radius: width / 2; color: root.widgetAccentVisible }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: root.selectedTab !== "network" ? card.modelData.name : card.modelData.kind === "group" ? Translation.tr("%1 · %2 connections").arg(card.modelData.name).arg(card.modelData.count) : (card.modelData.grouped ? "↳ " : "") + (card.modelData.process === "Unknown process" ? Translation.tr("Unknown process") : card.modelData.process) + (card.modelData.pid ? "  ·  " + card.modelData.pid : "")
                            color: root.widgetInk
                            font.pixelSize: 12 * root.scaleFactor // literal: matches iNiR Scope
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Text {
                            Layout.fillWidth: true
                            objectName: "addressLabel"
                            text: root.selectedTab !== "network" ? (card.modelData.description || Translation.tr("Unit file path unavailable")) : card.modelData.kind === "group" ? Translation.tr("Same observed name · click to expand") : root.hideAddresses ? " " : root.displayAddress(card.modelData.local) + "  →  " + root.displayAddress(card.modelData.remote)
                            color: root.widgetInkMuted
                            font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                            elide: Text.ElideMiddle
                            textFormat: Text.PlainText
                            Row {
                                objectName: "addressMask"
                                visible: root.hideAddresses && root.selectedTab === "network" && card.modelData.kind === "connection"
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5 * root.scaleFactor
                                PrivacyMask {}
                                PrivacyMask {}
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.selectedTab !== "network" ? root.serviceStatus(card.modelData) : card.modelData.kind === "group" ? (card.modelData.measured ? (card.modelData.incomplete ? Translation.tr("Partial activity: ") : Translation.tr("Measured activity: ")) + root.speed(card.modelData.activity) : Translation.tr("Activity unavailable")) : card.modelData.protocol === "UDP" ? Translation.tr("UDP traffic unavailable") : "↓ " + root.speed(card.modelData.rxRate) + "   ↑ " + root.speed(card.modelData.txRate)
                            color: root.widgetAccentVisible
                            font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }
                    Text {
                        text: root.selectedTab !== "network" ? Translation.tr("Service") : card.modelData.kind === "group" ? (card.modelData.expanded ? "⌃" : "⌄") : card.modelData.protocol || ""
                        color: root.widgetAccentVisible
                        font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                        font.weight: Font.Bold
                    }
                }
                MouseArea {
                    objectName: "connectionGroup"
                    anchors.fill: parent
                    visible: root.selectedTab === "network" && card.modelData.kind === "group"
                    enabled: visible
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleGroup(card.modelData.key)
                    Accessible.role: Accessible.Button
                    Accessible.name: Translation.tr("Expand or collapse connection group")
                }
            }
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: root.selectedTab === "network" ? Translation.tr("Read only · owners may be hidden") : root.selectedTab === "user" ? Translation.tr("Session startup applications are not listed") : Translation.tr("Read only · enabled or running services")
                color: root.widgetInkMuted
                font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
                elide: Text.ElideRight
            }
            Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                visible: root.pages > 1
                enabled: root.page > 0
                implicitWidth: 20 * root.scaleFactor
                implicitHeight: 24 * root.scaleFactor
                padding: 0
                background: Item {}
                contentItem: Text { text: "‹"; color: root.page > 0 ? root.widgetInk : root.widgetInkSubtle; font.pixelSize: 19 * root.scaleFactor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } // literal: matches iNiR Scope
                onClicked: root.page--
                Accessible.name: Translation.tr("Previous page")
            }
            Text {
                visible: root.pages > 1
                text: (root.page + 1) + " / " + root.pages
                color: root.widgetInkMuted
                font.pixelSize: 10 * root.scaleFactor // literal: matches iNiR Scope
            }
            Button {
                HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: parent.enabled }
                visible: root.pages > 1
                enabled: root.page < root.pages - 1
                implicitWidth: 20 * root.scaleFactor
                implicitHeight: 24 * root.scaleFactor
                padding: 0
                background: Item {}
                contentItem: Text { text: "›"; color: root.page < root.pages - 1 ? root.widgetInk : root.widgetInkSubtle; font.pixelSize: 19 * root.scaleFactor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } // literal: matches iNiR Scope
                onClicked: root.page++
                Accessible.name: Translation.tr("Next page")
            }
        }
    }
}
