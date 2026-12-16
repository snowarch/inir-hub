pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.silknir.core

// Utilities & Tools section for SiLKNiR Quick Panel.
// Screenshot, OSK, Clipboard, Cheatsheet, Settings and Lock Screen.
Rectangle {
    id: root

    implicitHeight: toolsCol.implicitHeight + 16
    radius: SilkStyle.radiusRow
    color: SilkStyle.fillQuiet
    border.width: 1
    border.color: SilkStyle.colorThread

    ColumnLayout {
        id: toolsCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        Text {
            text: Translation.tr("UTILITIES & TOOLS")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMicro
            font.weight: Font.DemiBold
            font.letterSpacing: 1.0
            color: SilkStyle.colorAmber
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 6
            rowSpacing: 6

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "screenshot_region"
                label: Translation.tr("Screenshot")
                onTriggered: {
                    SilkState.closeAll()
                    GlobalStates.regionSelectorOpen = true
                }
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "keyboard"
                label: Translation.tr("Keyboard OSK")
                active: GlobalStates.oskOpen
                onTriggered: {
                    const next = !GlobalStates.oskOpen
                    SilkState.closeAll()
                    GlobalStates.oskOpen = next
                }
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "content_paste"
                label: Translation.tr("Clipboard")
                active: GlobalStates.clipboardOpen
                onTriggered: {
                    const next = !GlobalStates.clipboardOpen
                    SilkState.closeAll()
                    GlobalStates.clipboardOpen = next
                }
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "help"
                label: Translation.tr("Cheatsheet")
                active: GlobalStates.cheatsheetOpen
                onTriggered: {
                    const next = !GlobalStates.cheatsheetOpen
                    SilkState.closeAll()
                    GlobalStates.cheatsheetOpen = next
                }
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "tune"
                label: Translation.tr("Settings")
                active: SilkState.settingsOpen
                onTriggered: SilkState.open("settings")
            }

            SilkQuickButton {
                Layout.fillWidth: true
                iconName: "lock"
                label: Translation.tr("Lock Screen")
                danger: true
                onTriggered: {
                    SilkState.closeAll()
                    GlobalStates.screenLocked = true
                }
            }
        }
    }
}
