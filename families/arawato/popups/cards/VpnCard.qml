pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.arawato.style

ColumnLayout {
    id: root
    spacing: 7

    Component.onCompleted: Vpn.keepAlive()
    Component.onDestruction: Vpn.releaseKeepAlive()

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: vCol.implicitHeight + 14
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: Vpn.connected ? ArawatoStyle.ok : ArawatoStyle.dim

        ColumnLayout {
            id: vCol
            anchors.fill: parent
            anchors.margins: 7
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "┤ " + Translation.tr("VPN & TAILSCALE") + " ├"
                    color: ArawatoStyle.crimson
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    font.bold: true
                }
                MainMenuBtn { label: Vpn.busy ? "[..]" : "[↻]"; onClicked: Vpn.refresh() }
            }

            Text {
                visible: !Vpn.available
                Layout.fillWidth: true
                text: Translation.tr("No VPN profiles or Tailscale detected.")
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                wrapMode: Text.WordWrap
            }

            RowLayout {
                visible: Vpn.tailscaleInstalled
                Layout.fillWidth: true
                spacing: 6
                Text {
                    Layout.fillWidth: true
                    text: "TAILSCALE: " + (Vpn.tailscaleUp ? ("UP (" + (Vpn.tailscaleAddress || "OK") + ")") : (Vpn.tailscaleState || "DOWN"))
                    color: Vpn.tailscaleUp ? ArawatoStyle.ok : ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    elide: Text.ElideRight
                }
                MainMenuBtn {
                    label: Vpn.tailscaleUp ? "[OFF]" : "[ON]"
                    active: Vpn.tailscaleUp
                    accent: true
                    onClicked: Vpn.toggleTailscale()
                }
            }

            Repeater {
                model: Array.isArray(Vpn.profiles) ? Vpn.profiles.slice(0, 8) : []
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6
                    Text {
                        Layout.fillWidth: true
                        text: (modelData?.active ? "● " : "○ ") + String(modelData?.name ?? "VPN")
                        color: modelData?.active ? ArawatoStyle.ok : ArawatoStyle.bone
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        elide: Text.ElideRight
                    }
                    MainMenuBtn {
                        label: modelData?.active ? "[DISC]" : "[CONN]"
                        active: Boolean(modelData?.active)
                        onClicked: if (modelData?.uuid) Vpn.toggleProfile(modelData.uuid)
                    }
                }
            }

            Text {
                visible: String(Vpn.errorText ?? "").length > 0
                Layout.fillWidth: true
                text: "ERR: " + String(Vpn.errorText)
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                wrapMode: Text.WordWrap
            }
        }
    }
}
