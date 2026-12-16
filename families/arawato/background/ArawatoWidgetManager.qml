pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.arawato.style

// Live Edit Mode overlay for aRaWaTo: desktop widgets (native + 3.2.1 shared + Hub) + live bar segments,
// with session undo snapshot and persistent save via ArawatoConfig & DesktopWidgetLayout.
Item {
    id: root

    required property string screenName
    property bool managerOpen: GlobalStates.widgetEditMode
    property string editTab: "widgets" // "widgets" | "bars"
    property var _sessionSnapshot: null

    readonly property int safeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 8
    readonly property int safeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 8
    readonly property var wCfg: {
        void ArawatoConfig.revision
        return ArawatoStyle.cfg?.widgets
    }

    function _captureSnapshot(): void {
        const w = ArawatoConfig.options.widgets
        const b = ArawatoConfig.options.bars
        root._sessionSnapshot = {
            "widgets.enabled": Boolean(w.enabled),
            "widgets.grouped": Boolean(w.grouped),
            "widgets.showClock": Boolean(w.showClock),
            "widgets.showWeather": Boolean(w.showWeather),
            "widgets.showMedia": Boolean(w.showMedia),
            "widgets.showVisualizer": Boolean(w.showVisualizer),
            "widgets.screenLayoutsJson": String(w.screenLayoutsJson || "{}"),
            "widgets.x": Number(w.x), "widgets.y": Number(w.y), "widgets.width": Number(w.width), "widgets.height": Number(w.height),
            "widgets.clockX": Number(w.clockX), "widgets.clockY": Number(w.clockY), "widgets.clockW": Number(w.clockW), "widgets.clockH": Number(w.clockH),
            "widgets.weatherX": Number(w.weatherX), "widgets.weatherY": Number(w.weatherY), "widgets.weatherW": Number(w.weatherW), "widgets.weatherH": Number(w.weatherH),
            "widgets.mediaX": Number(w.mediaX), "widgets.mediaY": Number(w.mediaY), "widgets.mediaW": Number(w.mediaW), "widgets.mediaH": Number(w.mediaH),
            "bars.top.enabled": Boolean(b.top.enabled),
            "bars.top.edge": String(b.top.edge),
            "bars.top.align": String(b.top.align),
            "bars.top.segments": Array.from(b.top.segments ?? []),
            "bars.bottom.enabled": Boolean(b.bottom.enabled),
            "bars.bottom.edge": String(b.bottom.edge),
            "bars.bottom.align": String(b.bottom.align),
            "bars.bottom.segments": Array.from(b.bottom.segments ?? []),
            "bars.collapsedSegments": Array.from(b.collapsedSegments ?? [])
        }
    }

    function undoSession(): void {
        if (root._sessionSnapshot)
            ArawatoConfig.setValues(root._sessionSnapshot)
    }

    function resetTab(): void {
        if (root.editTab === "bars") {
            ArawatoConfig.setValues({
                "bars.top.enabled": true,
                "bars.top.edge": "top",
                "bars.top.align": "end",
                "bars.top.segments": ["appsStuff", "workspaces", "mainMenu"],
                "bars.bottom.enabled": true,
                "bars.bottom.edge": "bottom",
                "bars.bottom.align": "start",
                "bars.bottom.segments": ["bat", "ram", "music", "notes", "hour", "dock"],
                "bars.collapsedSegments": ["notes", "hour", "cpu", "net", "weather", "ai", "anime", "focus", "shelf", "updates", "vpn"]
            })
        } else {
            ArawatoConfig.resetWidgetLayouts()
        }
    }

    readonly property bool isOpen: GlobalStates.widgetEditMode
    property real reveal: 0.0
    NumberAnimation {
        id: openAnim
        target: root
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }

    visible: isOpen
    onIsOpenChanged: {
        openAnim.stop()
        if (isOpen) {
            managerOpen = true
            root._captureSnapshot()
            if (ArawatoStyle.panelTransitionsEnabled) {
                reveal = 0.0
                openAnim.start()
            } else {
                reveal = 1.0
            }
        } else {
            reveal = 0.0
            ArawatoConfig.flushWrites()
        }
    }
    anchors.fill: parent
    z: 950

    Rectangle {
        id: editBanner
        anchors.top: parent.top
        anchors.topMargin: root.safeTop
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 24, bannerRow.implicitWidth + 24)
        height: 34
        color: ArawatoStyle.panelSurface
        border.width: ArawatoStyle.borderWidth
        border.color: ArawatoStyle.crimson
        opacity: root.reveal
        transform: Translate {
            y: (1.0 - root.reveal) * -7
        }

        RowLayout {
            id: bannerRow
            anchors.centerIn: parent
            spacing: 8

            Text {
                text: "┤ " + Translation.tr("LIVE EDIT MODE") + " ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }

            WidgetMiniChip {
                label: root.managerOpen ? Translation.tr("- PANEL") : Translation.tr("+ PANEL")
                active: root.managerOpen
                onClicked: root.managerOpen = !root.managerOpen
            }

            WidgetMiniChip {
                label: Translation.tr("↶ DESHACER")
                onClicked: root.undoSession()
            }

            WidgetMiniChip {
                label: Translation.tr("↺ RESET")
                danger: true
                onClicked: root.resetTab()
            }

            Rectangle {
                implicitWidth: doneBtnTxt.implicitWidth + 14
                implicitHeight: 22
                color: doneMa.containsMouse ? ArawatoStyle.ok : ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.ok
                Text {
                    id: doneBtnTxt
                    anchors.centerIn: parent
                    text: Translation.tr("[✓ LISTO]")
                    color: doneMa.containsMouse ? ArawatoStyle.carbon : ArawatoStyle.ok
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textMicro
                    font.bold: true
                }
                MouseArea {
                    id: doneMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ArawatoConfig.flushWrites()
                        GlobalStates.widgetSearchOpen = false
                        GlobalStates.setWidgetEditMode(false)
                    }
                }
            }
        }
    }

    Rectangle {
        id: drawer
        readonly property bool shown: root.isOpen && root.managerOpen
        property real drawerReveal: 0.0
        NumberAnimation {
            id: drawerAnim
            target: drawer
            property: "drawerReveal"
            from: 0.0
            to: 1.0
            duration: ArawatoStyle.panelTransitionDuration
            easing.type: Easing.OutCubic
        }
        onShownChanged: {
            drawerAnim.stop()
            if (!shown) {
                drawerReveal = 0.0
            } else if (ArawatoStyle.panelTransitionsEnabled) {
                drawerReveal = 0.0
                drawerAnim.start()
            } else {
                drawerReveal = 1.0
            }
        }
        visible: shown
        width: Math.min(400, Math.max(310, Math.round(root.width * 0.30)))
        anchors.top: editBanner.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.safeBottom
        anchors.left: parent.left
        anchors.leftMargin: 12
        color: ArawatoStyle.panelSurface
        border.width: ArawatoStyle.borderWidth
        border.color: ArawatoStyle.crimson
        opacity: drawerReveal
        transform: Translate {
            x: (1.0 - drawer.drawerReveal) * -8
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            // Mode switch: Widgets vs Bars
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: [{ id: "widgets", label: Translation.tr("WIDGETS") }, { id: "bars", label: Translation.tr("BARRAS") }]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool sel: root.editTab === modelData.id
                        Layout.fillWidth: true
                        implicitHeight: 24
                        color: sel ? ArawatoStyle.crimson : ArawatoStyle.carbon
                        border.width: 1
                        border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                        Text {
                            anchors.centerIn: parent
                            text: "[" + modelData.label + "]"
                            color: sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                            font.bold: sel
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.editTab = modelData.id }
                    }
                }
            }

            // Live bar editor tab
            ArawatoBarEditor {
                visible: root.editTab === "bars"
                Layout.fillWidth: true
                Layout.fillHeight: true
            }

            // Widgets catalog tab
            ColumnLayout {
                id: widgetsTabCol
                visible: root.editTab === "widgets"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "┤ " + Translation.tr("WIDGET CATALOG") + " (" + root.screenName + ") ├"
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        text: String(catalogList.count)
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textMicro
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 26
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.dim

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 4
                        Text { text: ">"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: filterInput.text.length === 0
                                text: Translation.tr("Filtrar widgets...")
                                color: ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                            }
                            TextInput {
                                id: filterInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                                clip: true
                            }
                        }
                    }
                }

                readonly property var allCatalogItems: {
                    void Config.revision
                    void ArawatoConfig.revision
                    const q = filterInput.text.trim().toLowerCase()
                    const list = []
                    const masterOn = Boolean(root.wCfg?.enabled ?? true)

                    const nativeItems = [
                        { kind: "native", key: "enabled", name: "Master: Native aRaWaTo Widgets", group: "ARAWATO NATIVE", active: masterOn },
                        { kind: "native", key: "showClock", name: "TUI Clock & Date", group: "ARAWATO NATIVE", active: masterOn && Boolean(root.wCfg?.showClock ?? true) },
                        { kind: "native", key: "showWeather", name: "TUI Weather Telemetry", group: "ARAWATO NATIVE", active: masterOn && Boolean(root.wCfg?.showWeather ?? true) },
                        { kind: "native", key: "showMedia", name: "TUI Media Player", group: "ARAWATO NATIVE", active: masterOn && Boolean(root.wCfg?.showMedia ?? true) },
                        { kind: "native", key: "grouped", name: "TUI Grouped HUD Mode", group: "ARAWATO NATIVE", active: Boolean(root.wCfg?.grouped ?? false) },
                        { kind: "native", key: "showVisualizer", name: "Cava Audio Spectrum", group: "ARAWATO NATIVE", active: Boolean(root.wCfg?.showVisualizer ?? true) }
                    ]
                    for (const item of nativeItems) {
                        if (q.length === 0 || item.name.toLowerCase().includes(q) || item.group.toLowerCase().includes(q))
                            list.push(item)
                    }

                    for (const entry of DesktopWidgetRegistry.entries) {
                        if (!DesktopWidgetRegistry.offered(entry.key, "arawato")) continue
                        const label = Translation.tr(String(entry.name ?? entry.key))
                        const grp = String(entry.group ?? "SHELL").toUpperCase()
                        if (q.length > 0 && !label.toLowerCase().includes(q) && !entry.key.toLowerCase().includes(q) && !grp.toLowerCase().includes(q))
                            continue
                        const isOn = DesktopWidgetLayout.enabled(root.screenName, entry.key, Boolean(entry.defaultConfig?.enable ?? false))
                        list.push({ kind: "builtin", key: entry.key, name: label, group: "SHELL · " + grp, active: isOn })
                    }

                    if (CustomWidgets.ready) {
                        for (const cw of CustomWidgets.widgets) {
                            const cKey = "custom." + cw.id
                            const label = String(cw.name ?? cw.id)
                            if (q.length > 0 && !label.toLowerCase().includes(q) && !cKey.toLowerCase().includes(q))
                                continue
                            const isOn = DesktopWidgetLayout.enabled(root.screenName, cKey, Boolean(Config.getNestedValue("background.widgets.custom." + cw.id + ".enable", false)))
                            list.push({ kind: "custom", key: cKey, name: label, group: "INIR HUB", active: isOn })
                        }
                    }

                    return list
                }

                ListView {
                    id: catalogList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: widgetsTabCol.allCatalogItems

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isOn: Boolean(modelData.active)

                        width: catalogList.width
                        height: 36
                        color: isOn ? ArawatoStyle.graphiteActive : (wMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                        border.width: 1
                        border.color: isOn ? ArawatoStyle.crimson : ArawatoStyle.dim

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                    font.bold: isOn
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.group
                                    color: ArawatoStyle.mute
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: Math.max(9, ArawatoStyle.textMicro - 1)
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                implicitWidth: 44
                                implicitHeight: 20
                                color: isOn ? ArawatoStyle.crimson : ArawatoStyle.graphite
                                border.width: 1
                                border.color: isOn ? ArawatoStyle.crimson : ArawatoStyle.dim

                                Text {
                                    anchors.centerIn: parent
                                    text: isOn ? "[ON]" : "[OFF]"
                                    color: isOn ? ArawatoStyle.inkOnAccent : ArawatoStyle.mute
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textMicro
                                    font.bold: true
                                }
                            }
                        }

                        MouseArea {
                            id: wMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !isOn
                                if (modelData.kind === "native") {
                                    const batch = {}
                                    if (modelData.key !== "enabled" && next && !(ArawatoConfig.options?.widgets?.enabled ?? true))
                                        batch["widgets.enabled"] = true
                                    batch["widgets." + modelData.key] = next
                                    ArawatoConfig.setValues(batch)
                                } else {
                                    if (root.screenName.length > 0) DesktopWidgetLayout.setEnabledOn(root.screenName, modelData.key, next)
                                    else DesktopWidgetLayout.setGloballyEnabled(modelData.key, next)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
