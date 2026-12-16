pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Item {
    id: root

    readonly property var qp: ArawatoStyle.cfg?.quickPanel
    readonly property bool showConnections: qp?.showConnections ?? true
    readonly property bool showEnergy: qp?.showEnergy ?? true
    readonly property bool showToggles: qp?.showToggles ?? true
    readonly property bool showUtilities: qp?.showUtilities ?? true
    readonly property bool showAudio: qp?.showAudio ?? true
    readonly property bool showBrightness: qp?.showBrightness ?? true
    readonly property bool showNotifications: qp?.showNotifications ?? true

    implicitWidth: 368
    implicitHeight: Math.min(540, scrollView.contentHeight + 4)

    Flickable {
        id: scrollView
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: mainCol
            width: scrollView.width
            spacing: 9

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 6
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: "@ " + (SystemInfo.username || Quickshell.env("USER") || "user")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }

                    MainMenuBtn {
                        label: Translation.tr("[⏻ POWER]")
                        accent: true
                        onClicked: {
                            ArawatoState.closePopups()
                            GlobalStates.sessionOpen = true
                        }
                    }
                }
            }

            Rectangle {
                visible: Privacy.anyActive
                Layout.fillWidth: true
                implicitHeight: privCol.implicitHeight + 12
                color: ArawatoStyle.graphiteActive
                border.width: 1
                border.color: ArawatoStyle.crimson

                ColumnLayout {
                    id: privCol
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 3
                    Text {
                        text: "┤ " + Translation.tr("PRIVACY MONITOR") + " ├"
                        color: ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }
                    Text {
                        visible: Privacy.micActive
                        Layout.fillWidth: true
                        text: "● MIC: " + (Privacy.micApps.join(", ") || "ACTIVE")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: Privacy.cameraActive
                        Layout.fillWidth: true
                        text: "● CAM: " + (Privacy.cameraApps.join(", ") || "ACTIVE")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: Privacy.screenSharing
                        Layout.fillWidth: true
                        text: "● CAST: " + (Privacy.castApps.join(", ") || "SCREEN")
                        color: ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        elide: Text.ElideRight
                    }
                }
            }

            MainMenuConnSection {
                Layout.fillWidth: true
                showConnections: root.showConnections
                showEnergy: root.showEnergy
            }

            Rectangle {
                visible: root.showToggles
                Layout.fillWidth: true
                implicitHeight: togCol.implicitHeight + 14
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                ColumnLayout {
                    id: togCol
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 6

                    Text {
                        text: "┤ " + Translation.tr("QUICK TOGGLES") + " ├"
                        color: ArawatoStyle.crimson
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 6
                        rowSpacing: 6

                        MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("GAMEMODE") + ": " + (GameMode.active ? "[ON]" : "[OFF]"); active: GameMode.active; onClicked: GameMode.toggle() }
                        MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("DND") + ": " + (Notifications.silent ? "[ON]" : "[OFF]"); active: Notifications.silent; onClicked: Notifications.toggleSilent() }
                        MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("NIGHT LIGHT") + ": " + (Hyprsunset.active ? "[ON]" : "[OFF]"); active: Hyprsunset.active; onClicked: Hyprsunset.toggle() }
                        MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("KEEP AWAKE") + ": " + (Idle.inhibit ? "[ON]" : "[OFF]"); active: Idle.inhibit; onClicked: Idle.toggleInhibit() }
                        MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("WALLPAPERS: [TUI PICKER]"); onClicked: { ArawatoState.closePopups(); GlobalStates.wallpaperSelectorOpen = true } }
                        MainMenuBtn {
                            Layout.fillWidth: true
                            readonly property bool wOn: ArawatoStyle.cfg?.widgets?.enabled ?? true
                            label: Translation.tr("WIDGETS") + ": " + (wOn ? "[ON]" : "[OFF]")
                            active: wOn
                            onClicked: ArawatoStyle.setConfigValue("widgets.enabled", !wOn)
                        }
                        MainMenuBtn {
                            Layout.fillWidth: true
                            readonly property bool wGrp: ArawatoStyle.cfg?.widgets?.grouped ?? false
                            label: Translation.tr("HUD MODE") + ": " + (wGrp ? Translation.tr("[GROUPED]") : Translation.tr("[FREE]"))
                            active: wGrp
                            onClicked: ArawatoStyle.setConfigValue("widgets.grouped", !wGrp)
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            MainMenuBtn { Layout.fillWidth: true; readonly property bool on: ArawatoStyle.cfg?.widgets?.showClock ?? true; label: Translation.tr("CLK"); active: on; onClicked: ArawatoStyle.setConfigValue("widgets.showClock", !on) }
                            MainMenuBtn { Layout.fillWidth: true; readonly property bool on: ArawatoStyle.cfg?.widgets?.showWeather ?? true; label: Translation.tr("WTH"); active: on; onClicked: ArawatoStyle.setConfigValue("widgets.showWeather", !on) }
                            MainMenuBtn { Layout.fillWidth: true; readonly property bool on: ArawatoStyle.cfg?.widgets?.showMedia ?? true; label: Translation.tr("MED"); active: on; onClicked: ArawatoStyle.setConfigValue("widgets.showMedia", !on) }
                        }
                        MainMenuBtn {
                            Layout.fillWidth: true
                            label: Translation.tr("WIDGETS POS: [RESET]")
                            onClicked: {
                                ArawatoStyle.setConfigValue("widgets.enabled", true)
                                ArawatoStyle.setConfigValue("widgets.showClock", true)
                                ArawatoStyle.setConfigValue("widgets.showWeather", true)
                                ArawatoStyle.setConfigValue("widgets.showMedia", true)
                                ArawatoStyle.setConfigValue("widgets.x", -1)
                                ArawatoStyle.setConfigValue("widgets.y", -1)
                                ArawatoStyle.setConfigValue("widgets.clockX", -1)
                                ArawatoStyle.setConfigValue("widgets.clockY", -1)
                                ArawatoStyle.setConfigValue("widgets.weatherX", -1)
                                ArawatoStyle.setConfigValue("widgets.weatherY", -1)
                                ArawatoStyle.setConfigValue("widgets.mediaX", -1)
                                ArawatoStyle.setConfigValue("widgets.mediaY", -1)
                            }
                        }
                    }
                }
            }

            MainMenuUtilsSection {
                visible: root.showUtilities
                Layout.fillWidth: true
            }

            MainMenuAudioSection {
                visible: root.showAudio
                Layout.fillWidth: true
            }

            Rectangle {
                visible: root.showBrightness && Brightness.monitors.length > 0
                Layout.fillWidth: true
                implicitHeight: briCol.implicitHeight + 14
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.dim

                ColumnLayout {
                    id: briCol
                    anchors.fill: parent
                    anchors.margins: 7
                    spacing: 5
                    Text { text: "┤ " + Translation.tr("DISPLAY BRIGHTNESS") + " ├"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }
                    Repeater {
                        model: Brightness.monitors
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 3
                            RowLayout {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; text: Translation.tr("Backlight") + " (" + (modelData?.screen?.name ?? "OUT") + "):"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                                Text { text: Number.isFinite(modelData?.brightness) ? Math.round(modelData.brightness * 100) + "%" : "N/A"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                            }
                            MainMenuSlider { Layout.fillWidth: true; value: Number.isFinite(modelData?.brightness) ? modelData.brightness : 0; maxVal: 1.0; onMoved: val => modelData?.setBrightness(Math.max(0.02, val)) }
                        }
                    }
                }
            }

            MainMenuNotifsSection {
                visible: root.showNotifications
                Layout.fillWidth: true
            }
        }
    }
}
