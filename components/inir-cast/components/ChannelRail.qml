pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

// 5-channel navigation rail (vertical sidebar in wide mode, compact pill row in narrow mode).
CastPlate {
    id: rail

    property bool horizontal: false
    readonly property real d: CastStyle.density
    readonly property var caps: CastState.capabilities

    readonly property var channels: [
        {
            id: "wired",
            icon: "desktop_windows",
            label: Translation.tr("Wired Displays"),
            badge: CastState.secondaryOutputs.length > 0
                ? String(CastState.secondaryOutputs.length + 1)
                : "1",
            live: CastState.secondaryOutputs.length > 0
        },
        {
            id: "browser",
            icon: "qr_code_2",
            label: Translation.tr("Browser / QR"),
            badge: (CastState.casting && CastState.activeBackend === "browser")
                ? Translation.tr("LIVE")
                : (rail.caps.browser.hardwareAccelerated ? "VA-API" : ""),
            live: CastState.casting && CastState.activeBackend === "browser"
        },
        {
            id: "miracast",
            icon: "cast_connected",
            label: Translation.tr("Miracast"),
            badge: (CastState.casting && CastState.activeBackend === "miracast")
                ? Translation.tr("LIVE")
                : (rail.caps.miracast.available ? "" : "—"),
            live: CastState.casting && CastState.activeBackend === "miracast"
        },
        {
            id: "vnc",
            icon: "devices",
            label: Translation.tr("VNC / Virtual"),
            badge: (CastState.casting && CastState.activeBackend === "vnc")
                ? Translation.tr("LIVE")
                : (rail.caps.vnc.available ? "" : "—"),
            live: CastState.casting && CastState.activeBackend === "vnc"
        },
        {
            id: "network",
            icon: "radar",
            label: Translation.tr("LAN Network"),
            badge: CastState.discoveredDevices.length > 0 ? String(CastState.discoveredDevices.length) : "",
            live: CastState.scanningDevices
        }
    ]

    implicitWidth: rail.horizontal ? rowFlow.implicitWidth + Math.round(12 * rail.d) : Math.round(174 * rail.d)
    implicitHeight: (rail.horizontal ? rowFlow.implicitHeight : colList.implicitHeight) + Math.round(12 * rail.d)

    // Vertical sidebar layout
    ColumnLayout {
        id: colList
        visible: !rail.horizontal
        x: Math.round(6 * rail.d)
        y: Math.round(6 * rail.d)
        width: parent.width - Math.round(12 * rail.d)
        spacing: Math.round(4 * rail.d)

        Repeater {
            model: rail.channels

            Rectangle {
                id: itemBtn
                required property var modelData
                readonly property bool selected: CastState.activeChannel === itemBtn.modelData.id
                Layout.fillWidth: true
                implicitHeight: Math.round(38 * rail.d)
                radius: CastStyle.radiusRow
                color: itemBtn.selected ? CastStyle.tintFill(CastStyle.accent)
                    : itemMouse.pressed ? CastStyle.fillActive
                    : itemMouse.containsMouse ? CastStyle.fillHover
                    : "transparent"
                border.width: itemBtn.selected ? 1 : 0
                border.color: CastStyle.accent

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * rail.d)
                    anchors.rightMargin: Math.round(8 * rail.d)
                    spacing: Math.round(8 * rail.d)

                    MaterialSymbol {
                        text: itemBtn.modelData.icon
                        iconSize: CastStyle.typeLabel
                        color: itemBtn.modelData.live ? CastStyle.success
                            : itemBtn.selected ? CastStyle.accent
                            : CastStyle.subtext
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: itemBtn.modelData.label
                        color: itemBtn.selected ? CastStyle.textStrong : CastStyle.text
                        font.family: CastStyle.fontMain
                        font.pixelSize: CastStyle.typeMeta
                        font.weight: CastStyle.weight(itemBtn.selected ? Font.DemiBold : Font.Medium)
                    }

                    StyledText {
                        visible: itemBtn.modelData.badge.length > 0
                        text: itemBtn.modelData.badge
                        color: itemBtn.modelData.live ? CastStyle.success : CastStyle.muted
                        font.family: CastStyle.fontNumbers
                        font.pixelSize: CastStyle.typeFootnote
                        font.weight: CastStyle.weight(itemBtn.modelData.live ? Font.DemiBold : Font.Normal)
                    }
                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CastState.selectChannel(itemBtn.modelData.id)
                }
            }
        }
    }

    // Compact horizontal tab bar when in narrow vertical mode
    Flow {
        id: rowFlow
        visible: rail.horizontal
        x: Math.round(6 * rail.d)
        y: Math.round(6 * rail.d)
        width: parent.width - Math.round(12 * rail.d)
        spacing: Math.round(6 * rail.d)

        Repeater {
            model: rail.channels

            CastButton {
                required property var modelData
                glyph: modelData.icon
                text: modelData.label
                activeChoice: CastState.activeChannel === modelData.id
                onClicked: CastState.selectChannel(modelData.id)
            }
        }
    }
}
