pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

// Focused secondary stages: Miracast, VNC / Virtual, and LAN Network discovery.
Item {
    id: host

    readonly property real d: CastStyle.density
    readonly property var caps: CastState.capabilities
    readonly property bool miracastLive: CastState.casting && CastState.activeBackend === "miracast"
    readonly property bool vncLive: CastState.casting && CastState.activeBackend === "vnc"

    implicitHeight: CastState.activeChannel === "miracast" ? miracastCol.implicitHeight
        : CastState.activeChannel === "vnc" ? vncCol.implicitHeight
        : networkCol.implicitHeight

    function iconForKind(kind: string): string {
        if (kind === "tv") return "tv"
        if (kind === "cast") return "cast"
        if (kind === "computer") return "computer"
        return "devices"
    }

    // STAGE 3: Miracast
    ColumnLayout {
        id: miracastCol
        visible: CastState.activeChannel === "miracast"
        width: parent.width
        spacing: Math.round(10 * host.d)

        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("Miracast (Wi-Fi Direct)")
            color: CastStyle.textStrong
            font.family: CastStyle.fontTitle
            font.pixelSize: CastStyle.typeLabel
            font.weight: CastStyle.weight(Font.DemiBold)
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("Direct Wi-Fi P2P projection for Miracast Smart TVs and wireless HDMI dongles via gnome-network-displays.")
            color: CastStyle.textSecondary
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeMeta
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: miraHint.implicitHeight + Math.round(16 * host.d)
            radius: CastStyle.radiusRow
            color: CastStyle.surface
            border.width: 1
            border.color: host.caps.miracast.available ? CastStyle.border : CastStyle.tintBorder(CastStyle.danger)

            StyledText {
                id: miraHint
                x: Math.round(10 * host.d)
                y: Math.round(8 * host.d)
                width: parent.width - Math.round(20 * host.d)
                wrapMode: Text.WordWrap
                text: host.caps.miracast.reason === "noWifiP2p"
                    ? Translation.tr("Your Wi-Fi adapter does not support Wi-Fi Direct (P2P-client/P2P-GO), so Miracast cannot discover TVs. Use Browser / QR instead.")
                    : host.caps.miracast.available
                        ? Translation.tr("Requirement: NetworkManager + a Wi-Fi card supporting P2P (Wi-Fi Direct).")
                        : Translation.tr("Optional package gnome-network-displays is not installed on this system.")
                color: host.caps.miracast.available ? CastStyle.subtext : CastStyle.danger
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }
        }

        CastButton {
            visible: host.caps.miracast.p2pSupported !== false
            Layout.fillWidth: true
            implicitHeight: Math.round(38 * host.d)
            glyph: host.miracastLive ? "stop_circle" : "cast"
            text: host.miracastLive ? Translation.tr("Close Miracast") : Translation.tr("Open Miracast")
            primary: !host.miracastLive
            dangerTone: host.miracastLive
            enabledBtn: host.caps.miracast.available
            onClicked: CastState.toggleCast("miracast")
        }

        CastButton {
            visible: host.caps.miracast.reason === "noWifiP2p"
            Layout.fillWidth: true
            implicitHeight: Math.round(38 * host.d)
            glyph: "qr_code_2"
            text: Translation.tr("Use Browser / QR instead")
            primary: true
            onClicked: CastState.selectChannel("browser")
        }
    }

    // STAGE 4: VNC / Virtual Headless
    ColumnLayout {
        id: vncCol
        visible: CastState.activeChannel === "vnc"
        width: parent.width
        spacing: Math.round(10 * host.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * host.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("VNC / Virtual Display")
                color: CastStyle.textStrong
                font.family: CastStyle.fontTitle
                font.pixelSize: CastStyle.typeLabel
                font.weight: CastStyle.weight(Font.DemiBold)
            }

            StyledText {
                text: Translation.tr("Port 5900")
                color: CastStyle.muted
                font.family: CastStyle.fontNumbers
                font.pixelSize: CastStyle.typeFootnote
            }
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("View only on localhost. Use an SSH tunnel for another device.")
            color: CastStyle.textSecondary
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeMeta
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * host.d)

            CastButton {
                Layout.fillWidth: true
                glyph: "flip_to_front"
                text: Translation.tr("Mirror display")
                activeChoice: !CastState.vncVirtualExtend || !host.caps.vnc.virtualExtendSupported
                enabledBtn: !CastState.transitioning
                onClicked: {
                    CastState.vncVirtualExtend = false
                    if (host.vncLive)
                        CastState.startCast("vnc")
                }
            }

            CastButton {
                Layout.fillWidth: true
                glyph: "add_to_queue"
                text: Translation.tr("Virtual extend")
                activeChoice: CastState.vncVirtualExtend && host.caps.vnc.virtualExtendSupported
                enabledBtn: !CastState.transitioning && host.caps.vnc.virtualExtendSupported
                onClicked: {
                    CastState.vncVirtualExtend = true
                    if (host.vncLive)
                        CastState.startCast("vnc")
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: !host.caps.vnc.available
                ? Translation.tr("Optional package wayvnc is not installed on this system.")
                : !host.caps.vnc.virtualExtendSupported
                    ? Translation.tr("Virtual wireless extend requires headless outputs or vkms on %1.").arg(CastState.compositorLabel())
                    : Translation.tr("Virtual display ready on %1: removed automatically when VNC stops.").arg(CastState.compositorLabel())
            color: !host.caps.vnc.available ? CastStyle.danger : CastStyle.subtext
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeFootnote
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * host.d)

            CastButton {
                Layout.fillWidth: true
                implicitHeight: Math.round(38 * host.d)
                glyph: host.vncLive ? "stop_circle" : "play_arrow"
                text: host.vncLive ? Translation.tr("Stop VNC Server") : Translation.tr("Start VNC Server")
                primary: !host.vncLive
                dangerTone: host.vncLive
                enabledBtn: !CastState.transitioning && host.caps.vnc.available
                onClicked: CastState.toggleCast("vnc")
            }

            CastButton {
                visible: host.vncLive
                implicitHeight: Math.round(38 * host.d)
                glyph: CastState.urlCopied ? "check" : "content_copy"
                text: CastState.urlCopied ? Translation.tr("Copied") : CastState.castUrl
                onClicked: CastState.copyUrl()
            }
        }
    }

    // STAGE 5: LAN Network Discovery
    ColumnLayout {
        id: networkCol
        visible: CastState.activeChannel === "network"
        width: parent.width
        spacing: Math.round(10 * host.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * host.d)

            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Devices on your network")
                color: CastStyle.textStrong
                font.family: CastStyle.fontTitle
                font.pixelSize: CastStyle.typeLabel
                font.weight: CastStyle.weight(Font.DemiBold)
            }

            CastButton {
                glyph: CastState.scanningDevices ? "sync" : "radar"
                text: CastState.scanningDevices ? Translation.tr("Scanning network…") : Translation.tr("Scan network")
                primary: !CastState.scanningDevices && CastState.discoveredDevices.length === 0
                enabledBtn: !CastState.scanningDevices
                onClicked: CastState.scanDevices()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            visible: CastState.discoveredDevices.length === 0
            implicitHeight: emptyMsg.implicitHeight + Math.round(24 * host.d)
            radius: CastStyle.radiusRow
            color: CastStyle.surface
            border.width: 1
            border.color: CastStyle.border

            StyledText {
                id: emptyMsg
                x: Math.round(12 * host.d)
                y: Math.round(12 * host.d)
                width: parent.width - Math.round(24 * host.d)
                wrapMode: Text.WordWrap
                text: CastState.scanningDevices
                    ? Translation.tr("Looking for Smart TVs, Chromecast, AirPlay and VNC receivers on LAN…")
                    : Translation.tr("No Smart TVs detected automatically yet — you can still scan the QR code or open the URL in any TV browser.")
                color: CastStyle.subtext
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeMeta
            }
        }

        Repeater {
            model: CastState.discoveredDevices

            Rectangle {
                id: devCard
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: devRow.implicitHeight + Math.round(16 * host.d)
                radius: CastStyle.radiusRow
                color: devMouse.pressed ? CastStyle.fillActive
                    : devMouse.containsMouse ? CastStyle.fillHover
                    : CastStyle.surface
                border.width: 1
                border.color: CastState.selectedDeviceLabel === devCard.modelData.name ? CastStyle.accent : CastStyle.border

                RowLayout {
                    id: devRow
                    x: Math.round(10 * host.d)
                    y: Math.round(8 * host.d)
                    width: parent.width - Math.round(20 * host.d)
                    spacing: Math.round(10 * host.d)

                    MaterialSymbol {
                        text: host.iconForKind(String(devCard.modelData.kind ?? ""))
                        iconSize: CastStyle.typeTitle
                        color: CastStyle.accent
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(2 * host.d)

                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: String(devCard.modelData.name ?? devCard.modelData.ip ?? "")
                            color: CastStyle.textStrong
                            font.family: CastStyle.fontMain
                            font.pixelSize: CastStyle.typeMeta
                            font.weight: CastStyle.weight(Font.Medium)
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: Math.round(4 * host.d)

                            StyledText {
                                text: String(devCard.modelData.ip ?? "")
                                color: CastStyle.subtext
                                font.family: CastStyle.fontNumbers
                                font.pixelSize: CastStyle.typeFootnote
                            }

                            Repeater {
                                model: Array.isArray(devCard.modelData.protocols) ? devCard.modelData.protocols : []

                                Rectangle {
                                    required property string modelData
                                    implicitWidth: tagTxt.implicitWidth + Math.round(10 * host.d)
                                    implicitHeight: Math.round(16 * host.d)
                                    radius: CastStyle.pillRadius(height)
                                    color: CastStyle.tintFill(CastStyle.accent)
                                    border.width: CastStyle.isAnsi ? 1 : 0
                                    border.color: CastStyle.tintBorder(CastStyle.accent)

                                    StyledText {
                                        id: tagTxt
                                        anchors.centerIn: parent
                                        text: modelData
                                        color: CastStyle.accent
                                        font.family: CastStyle.fontMain
                                        font.pixelSize: CastStyle.typeFootnote
                                    }
                                }
                            }
                        }
                    }

                    MaterialSymbol {
                        text: "chevron_right"
                        iconSize: CastStyle.typeLabel
                        color: CastStyle.subtext
                    }
                }

                MouseArea {
                    id: devMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CastState.connectToDevice(devCard.modelData)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: Translation.tr("Tip: keep both devices on the same Wi-Fi network/band (2.4/5 GHz). If a TV cannot open the URL, allow port %1/tcp in your firewall.").arg(CastState.lanPort)
            color: CastStyle.muted
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeFootnote
        }
    }
}
