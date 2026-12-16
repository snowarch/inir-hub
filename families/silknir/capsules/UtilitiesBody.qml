pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core
import qs.modules.silknir.capsules.quick

// Lazy-loaded scrollable Quick Panel body for SiLKNiR (mounted strictly while open).
// Parity with arawato MAINMENU in native Silksong dark-glass aesthetics, zero GPU effects.
Item {
    id: root

    property var targetScreen: null

    readonly property string userHandle: "@" + (SystemInfo.username || Quickshell.env("USER") || "user")

    clip: true

    Flickable {
        id: quickFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight + 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: mainCol
            width: quickFlick.width
            spacing: 8

            // Header: @user + direct Power button (opens SilkSession)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: SilkStyle.radiusRow
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 8

                    Text {
                        text: "account_circle"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeTitle
                        color: SilkStyle.colorAmber
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.userHandle
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }

                    SilkQuickButton {
                        iconName: "power_settings_new"
                        label: Translation.tr("Power")
                        active: GlobalStates.sessionOpen
                        danger: true
                        onTriggered: {
                            SilkState.closeAll()
                            GlobalStates.sessionOpen = true
                        }
                    }
                }
            }

            // Active privacy indicator (visible only when mic/camera/screen share is active)
            Rectangle {
                visible: Privacy.anyActive && SilkConfig.quickShowPrivacy
                Layout.fillWidth: true
                implicitHeight: privCol.implicitHeight + 12
                radius: SilkStyle.radiusRow
                color: ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.16)
                border.width: 1
                border.color: SilkStyle.colorCrimson

                ColumnLayout {
                    id: privCol
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 2

                    Text {
                        text: Translation.tr("PRIVACY ACTIVE")
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeMicro
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorCrimson
                    }

                    Text {
                        visible: Privacy.micActive
                        Layout.fillWidth: true
                        text: Translation.tr("Mic") + ": " + ((Privacy.micApps ?? []).join(", ") || Translation.tr("Active"))
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorSilk
                    }

                    Text {
                        visible: Privacy.cameraActive
                        Layout.fillWidth: true
                        text: Translation.tr("Camera") + ": " + ((Privacy.cameraApps ?? []).join(", ") || Translation.tr("Active"))
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorSilk
                    }

                    Text {
                        visible: Privacy.screenSharing
                        Layout.fillWidth: true
                        text: Translation.tr("Screen") + ": " + ((Privacy.castApps ?? []).join(", ") || Translation.tr("Active"))
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorSilk
                    }
                }
            }

            SilkQuickConnections {
                visible: SilkConfig.quickShowConnections
                Layout.fillWidth: true
            }

            SilkQuickToggles {
                visible: SilkConfig.quickShowToggles
                Layout.fillWidth: true
                targetScreen: root.targetScreen
            }

            SilkQuickTools {
                visible: SilkConfig.quickShowTools
                Layout.fillWidth: true
            }

            SilkQuickAudio {
                visible: SilkConfig.quickShowAudio || SilkConfig.quickShowBrightness
                Layout.fillWidth: true
                targetScreen: root.targetScreen
            }
        }
    }
}
