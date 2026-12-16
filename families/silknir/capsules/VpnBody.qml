pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded VPN & Tailscale capsule body. Holds Vpn.keepAlive() ONLY while mounted.
Item {
    id: root
    property var targetScreen: null

    Component.onCompleted: Vpn.keepAlive()
    Component.onDestruction: Vpn.releaseKeepAlive()

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: Vpn.connected ? Translation.tr("Connected") : Translation.tr("Disconnected")
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeMeta
                color: Vpn.connected ? SilkStyle.colorMoss : SilkStyle.colorMute
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: refMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: Vpn.busy ? "hourglass_top" : "refresh"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorAmber }
                MouseArea { id: refMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Vpn.refresh() }
            }
        }

        Text {
            visible: !Vpn.available
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("No VPN profiles or Tailscale detected.")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorMute
        }

        // Tailscale row
        Rectangle {
            visible: Vpn.tailscaleInstalled
            Layout.fillWidth: true
            implicitHeight: 38
            radius: SilkStyle.radiusRow
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: Vpn.tailscaleUp ? SilkStyle.colorMoss : SilkStyle.colorThread

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: "Tailscale · " + (Vpn.tailscaleUp ? (Vpn.tailscaleAddress || "Up") : (Vpn.tailscaleState || "Down"))
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeFootnote
                    color: Vpn.tailscaleUp ? SilkStyle.colorSilk : SilkStyle.colorBone
                }

                Rectangle {
                    implicitWidth: tsLbl.implicitWidth + 14
                    implicitHeight: 24
                    radius: SilkStyle.radiusChip
                    color: Vpn.tailscaleUp ? SilkStyle.fillActive : SilkStyle.fillHover
                    border.width: 1
                    border.color: Vpn.tailscaleUp ? SilkStyle.colorMoss : SilkStyle.colorAmber
                    Text {
                        id: tsLbl
                        anchors.centerIn: parent
                        text: Vpn.tailscaleUp ? Translation.tr("Off") : Translation.tr("On")
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorSilk
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Vpn.toggleTailscale() }
                }
            }
        }

        // NetworkManager VPN profiles
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            ListView {
                id: profList
                anchors.fill: parent
                clip: true
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds
                model: Array.isArray(Vpn.profiles) ? Vpn.profiles.slice(0, 10) : []

                delegate: Rectangle {
                    id: pRow
                    required property var modelData
                    readonly property bool active: Boolean(pRow.modelData?.active)

                    width: profList.width
                    height: 34
                    radius: SilkStyle.radiusChip
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: pRow.active ? SilkStyle.colorMoss : SilkStyle.colorThread

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: String(pRow.modelData?.name ?? "VPN")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: pRow.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                        }

                        Rectangle {
                            implicitWidth: pLbl.implicitWidth + 14
                            implicitHeight: 22
                            radius: SilkStyle.radiusChip
                            color: pRow.active ? SilkStyle.fillActive : SilkStyle.fillHover
                            border.width: 1
                            border.color: pRow.active ? SilkStyle.colorMoss : SilkStyle.colorThread
                            Text {
                                id: pLbl
                                anchors.centerIn: parent
                                text: pRow.active ? Translation.tr("Disconnect") : Translation.tr("Connect")
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                color: SilkStyle.colorSilk
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (pRow.modelData?.uuid) Vpn.toggleProfile(pRow.modelData.uuid)
                            }
                        }
                    }
                }
            }
        }

        Text {
            visible: String(Vpn.errorText ?? "").length > 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: String(Vpn.errorText)
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            color: SilkStyle.colorCrimson
        }
    }
}
