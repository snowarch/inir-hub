pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

Rectangle {
    id: root

    implicitHeight: utilCol.implicitHeight + 14
    color: ArawatoStyle.carbon
    border.width: 1
    border.color: ArawatoStyle.dim

    ColumnLayout {
        id: utilCol
        anchors.fill: parent
        anchors.margins: 7
        spacing: 6

        Text {
            text: "┤ " + Translation.tr("UTILITIES & TOOLS") + " ├"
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

            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[SCREENSHOT]")
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.regionSelectorOpen = true
                }
            }
            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[KEYBOARD OSK]")
                active: GlobalStates.oskOpen
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.oskOpen = !GlobalStates.oskOpen
                }
            }
            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[CLIPBOARD]")
                active: GlobalStates.clipboardOpen
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.clipboardOpen = !GlobalStates.clipboardOpen
                }
            }
            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[CHEATSHEET]")
                active: GlobalStates.cheatsheetOpen
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.cheatsheetOpen = !GlobalStates.cheatsheetOpen
                }
            }
            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[SETTINGS]")
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.openSettings()
                }
            }
            MainMenuBtn {
                Layout.fillWidth: true
                label: Translation.tr("[LOCK SCREEN]")
                accent: true
                onClicked: {
                    ArawatoState.closePopups()
                    GlobalStates.screenLocked = true
                }
            }
        }
    }
}
