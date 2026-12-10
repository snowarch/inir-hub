pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: ovWin
        required property ShellScreen modelData

        readonly property bool isOpen: GlobalStates.overviewOpen
        readonly property int panelWidth: Math.min(620, Math.max(480, Math.round((screen?.width ?? 1366) * 0.42)))

        screen: modelData
        visible: isOpen || drawer.x > -panelWidth
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:arawato-overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onIsOpenChanged: {
            if (isOpen) {
                ArawatoState.closePopups()
                searchInput.text = GlobalStates.overviewSearchPrefix ?? ""
                selectedIndex = 0
                searchInput.forceActiveFocus()
            }
        }

        property int selectedIndex: 0
        function terminalCommandArgs(cmd: string): var {
            const configured = String(Config.options?.apps?.terminal ?? "kitty").trim() || "kitty"
            const term = /^[A-Za-z0-9._+-]+$/.test(configured) ? configured : "kitty"
            const shellBin = String(Quickshell.env("SHELL") ?? "").split("/").pop() || "fish"
            if (term === "wezterm") return [term, "start", "--", shellBin, "-lc", cmd]
            return [term, "-e", shellBin, "-lc", cmd]
        }
        readonly property var results: {
            const raw = searchInput.text.trim()
            const hasTermPrefix = raw.startsWith("$") || raw.startsWith(">")
            const hasBgPrefix = raw.startsWith("!")
            const q = (hasTermPrefix || hasBgPrefix) ? raw.slice(1).trim() : raw
            const appList = q.length > 0 ? AppSearch.fuzzyQuery(q) : AppSearch.list.map(e => AppSearch._decorateEntry(e))
            const base = Array.isArray(appList) ? appList.slice(0, 17) : []
            if (q.length === 0) return base
            const termItem = { isCommand: true, silent: hasBgPrefix, name: (hasBgPrefix ? "EXEC: " : "TERM: ") + q, comment: hasBgPrefix ? "Run background shell command" : "Run command in terminal", execString: q, icon: "utilities-terminal", id: "terminal-cmd" }
            if (hasTermPrefix || hasBgPrefix || base.length === 0) return [termItem].concat(base)
            return base.concat([termItem])
        }
        readonly property var selectedEntry: results[selectedIndex] ?? null

        function isEntryRunning(entry): bool {
            if (!entry) return false
            const idLow = String(entry.id ?? "").toLowerCase().replace(/\.desktop$/, "")
            const nameLow = String(entry.name ?? "").toLowerCase()
            const wins = ArawatoState.windows
            for (let j = 0; j < wins.length; j++) {
                const w = wins[j]
                const appId = String(w?.appId ?? "").toLowerCase()
                if (appId.length > 0 && (appId === idLow || appId.includes(idLow) || (nameLow.length > 2 && appId.includes(nameLow))))
                    return true
            }
            return false
        }

        function launchSelected(): void {
            const entry = results[selectedIndex]
            if (!entry) return
            if (entry.isCommand) {
                const cmd = String(entry.execString ?? "").trim()
                if (cmd.length > 0) {
                    if (entry.silent) Quickshell.execDetached(["bash", "-c", cmd])
                    else Quickshell.execDetached(ovWin.terminalCommandArgs(cmd))
                }
                GlobalStates.overviewOpen = false
                return
            }
            entry.execute()
            GlobalStates.overviewOpen = false
        }

        function asciiBar(ratio: real, len: int): string {
            const r = Math.max(0, Math.min(1, Number.isFinite(ratio) ? ratio : 0))
            const filled = Math.round(r * len)
            return "[" + "|".repeat(filled) + ".".repeat(Math.max(0, len - filled)) + "]"
        }

        MouseArea {
            anchors.fill: parent
            enabled: ovWin.isOpen
            onClicked: GlobalStates.overviewOpen = false
        }

        Rectangle {
            id: drawer
            width: ovWin.panelWidth
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2
            anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2
            x: ovWin.isOpen ? ArawatoStyle.barMargin : -ovWin.panelWidth
            color: ArawatoStyle.panelSurface
            border.width: ArawatoStyle.borderWidth
            border.color: ArawatoStyle.crimson

            Rectangle {
                visible: ArawatoStyle.glowEnabled
                anchors.fill: parent
                anchors.margins: -2
                color: "transparent"
                border.width: 3
                border.color: ArawatoStyle.neonGlowStrong
            }

            Behavior on x {
                enabled: ArawatoStyle.animationsEnabled
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            MouseArea { anchors.fill: parent }

            // Cabecera principal
            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: -9
                anchors.left: parent.left
                anchors.leftMargin: 12
                width: ovHeader.implicitWidth + 10
                height: 18
                color: ArawatoStyle.carbon
                Text {
                    id: ovHeader
                    anchors.centerIn: parent
                    text: "┤ " + Translation.tr("OVERVIEW: LAUNCHER & TELEMETRY") + " ├"
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                anchors.topMargin: 16
                spacing: 10

                // BARRA SUPERIOR DE BÚSQUEDA O COMANDO
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    color: ArawatoStyle.carbon
                    border.width: 1
                    border.color: ArawatoStyle.crimson

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: "[>]"
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textUi
                            font.bold: true
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: Translation.tr("SEARCH APPS OR COMMANDS_ ($ terminal, ! exec)")
                                color: ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textUi
                                clip: true
                                onTextChanged: ovWin.selectedIndex = 0
                                Keys.onEscapePressed: GlobalStates.overviewOpen = false
                                Keys.onDownPressed: ovWin.selectedIndex = Math.min(Math.max(0, ovWin.results.length - 1), ovWin.selectedIndex + 1)
                                Keys.onUpPressed: ovWin.selectedIndex = Math.max(0, ovWin.selectedIndex - 1)
                                Keys.onReturnPressed: ovWin.launchSelected()
                            }
                        }
                    }
                }

                // CUERPO EN DOS COLUMNAS
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    // COLUMNA IZQUIERDA: APPS & COMMANDS
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        color: ArawatoStyle.carbon
                        border.width: 1
                        border.color: ArawatoStyle.dim

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            Text {
                                text: "┤ " + Translation.tr("APPS & COMMANDS") + " ├"
                                color: ArawatoStyle.crimson
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                                font.bold: true
                            }

                            ListView {
                                id: appList
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 4
                                model: ovWin.results

                                delegate: Rectangle {
                                    required property var modelData
                                    required property int index
                                    readonly property bool isSel: index === ovWin.selectedIndex
                                    readonly property string iconSrc: AppSearch.getIconSource(modelData?.icon || modelData?.id, "application-x-executable")
                                    readonly property string numTag: "[" + String(index + 1).padStart(2, "0") + "]"

                                    width: appList.width
                                    height: 30
                                    color: isSel ? ArawatoStyle.graphiteActive : (itemMa.containsMouse ? ArawatoStyle.graphiteHover : "transparent")
                                    border.width: isSel ? 1 : 0
                                    border.color: ArawatoStyle.crimson

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 6
                                        anchors.rightMargin: 6
                                        spacing: 6

                                        Text {
                                            text: (isSel ? "▸ " : "  ") + numTag
                                            color: isSel ? ArawatoStyle.crimson : ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                        }

                                        Image {
                                            visible: iconSrc.length > 0 && status !== Image.Error
                                            Layout.preferredWidth: 16
                                            Layout.preferredHeight: 16
                                            source: iconSrc
                                            sourceSize.width: 32
                                            sourceSize.height: 32
                                            asynchronous: true
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: AppSearch.cleanAppName(modelData?.name ?? "")
                                            color: ArawatoStyle.bone
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                            font.bold: isSel
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: itemMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: ovWin.selectedIndex = index
                                        onClicked: {
                                            ovWin.selectedIndex = index
                                            ovWin.launchSelected()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // COLUMNA DERECHA: APP PREVIEW & INFO + SYSTEM TELEMETRY
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        spacing: 10

                        // BLOQUE SUPERIOR: APP PREVIEW & INFO
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: ArawatoStyle.carbon
                            border.width: 1
                            border.color: ArawatoStyle.dim

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                Text {
                                    text: "┤ " + Translation.tr("APP PREVIEW & INFO") + " ├"
                                    color: ArawatoStyle.crimson
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                    font.bold: true
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        width: 34
                                        height: 34
                                        color: ArawatoStyle.graphite
                                        border.width: 1
                                        border.color: ArawatoStyle.crimsonDim

                                        readonly property string prevIcon: AppSearch.getIconSource(
                                            ovWin.selectedEntry?.icon || ovWin.selectedEntry?.id,
                                            "application-x-executable"
                                        )

                                        Image {
                                            anchors.centerIn: parent
                                            width: 22
                                            height: 22
                                            source: parent.prevIcon
                                            sourceSize.width: 44
                                            sourceSize.height: 44
                                            asynchronous: true
                                            visible: parent.prevIcon.length > 0 && status !== Image.Error
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            Layout.fillWidth: true
                                            text: AppSearch.cleanAppName(ovWin.selectedEntry?.name ?? "NO SELECTION")
                                            color: ArawatoStyle.bone
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textUi
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: String(ovWin.selectedEntry?.comment || ovWin.selectedEntry?.genericName || "Desktop application")
                                            color: ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textSmall
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: Translation.tr("Exec") + ":  " + String(ovWin.selectedEntry?.execString || ovWin.selectedEntry?.id || "---")
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    readonly property bool runningNow: ovWin.isEntryRunning(ovWin.selectedEntry)
                                    text: Translation.tr("State") + ": " + (runningNow ? Translation.tr("[RUNNING]") : Translation.tr("[READY]"))
                                    color: runningNow ? ArawatoStyle.ok : ArawatoStyle.mute
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }

                                // Caja mini-terminal de vista previa
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: 42
                                    color: ArawatoStyle.graphite
                                    border.width: 1
                                    border.color: ArawatoStyle.dim

                                    Text {
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        text: "> " + String(ovWin.selectedEntry?.execString || ovWin.selectedEntry?.id || "idle")
                                        color: ArawatoStyle.crimson
                                        font.family: ArawatoStyle.fontUi
                                        font.pixelSize: ArawatoStyle.textSmall
                                        wrapMode: Text.WrapAnywhere
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // BLOQUE INFERIOR: SYSTEM TELEMETRY + ACCIONES PORTABLES
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: teleCol.implicitHeight + 16
                            color: ArawatoStyle.carbon
                            border.width: 1
                            border.color: ArawatoStyle.dim

                            ColumnLayout {
                                id: teleCol
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 5

                                Text {
                                    text: "┤ " + Translation.tr("SYSTEM TELEMETRY") + " ├"
                                    color: ArawatoStyle.crimson
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                    font.bold: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    readonly property real val: ResourceUsage.cpuUsage ?? 0
                                    text: "CPU " + ovWin.asciiBar(val, 14) + " " + Math.round(val * 100) + "%"
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }

                                Text {
                                    Layout.fillWidth: true
                                    readonly property real val: ResourceUsage.memoryUsedPercentage ?? 0
                                    text: "RAM " + ovWin.asciiBar(val, 14) + " " + Math.round(val * 100) + "%"
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }

                                Text {
                                    visible: Battery.available
                                    Layout.fillWidth: true
                                    readonly property real val: Battery.percentage ?? 0
                                    text: (Battery.isCharging ? "BT+ " : "BAT ") + ovWin.asciiBar(val, 14) + " " + Math.round(val * 100) + "%"
                                    color: ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi
                                    font.pixelSize: ArawatoStyle.textSmall
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 2
                                    spacing: 4

                                    Repeater {
                                        model: [
                                            { label: Translation.tr("[TERM]"), cmd: ["inir", "terminal"] },
                                            { label: Translation.tr("[CONF]"), action: "settings" },
                                            { label: Translation.tr("[EXIT]"), cmd: ["inir", "ipc", "call", "session", "toggle"] }
                                        ]
                                        delegate: Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 22
                                            color: qMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphite
                                            border.width: 1
                                            border.color: qMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: ArawatoStyle.bone
                                                font.family: ArawatoStyle.fontUi
                                                font.pixelSize: ArawatoStyle.textSmall
                                            }

                                            MouseArea {
                                                id: qMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    GlobalStates.overviewOpen = false
                                                    if (modelData.action === "settings") {
                                                        if (Config.options?.arawato?.settings?.overlay ?? true) GlobalStates.settingsOverlayOpen = true
                                                        else Quickshell.execDetached(["inir", "settings-window"])
                                                    } else {
                                                        Quickshell.execDetached(modelData.cmd)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
