pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/plan.js" as Plan

// Routing console header: identity + live state badge + 4 essential controls + live Source -> Destination strip.
ColumnLayout {
    id: header

    readonly property real d: CastStyle.density
    readonly property string sourceLabel: {
        if (CastState.casting && CastState.activeCaptureOutput.length > 0)
            return CastState.activeCaptureOutput
        if (!CastState.primaryOutput)
            return Translation.tr("No display")
        const name = Plan.displayTitle(CastState.primaryOutput)
        const res = Plan.displayResolution(CastState.primaryOutput)
        return res.length > 0 ? `${name} · ${res}` : name
    }

    readonly property string destinationLabel: {
        if (CastState.casting) {
            if (CastState.activeBackend === "browser")
                return CastState.wirelessExtend
                    ? Translation.tr("Browser TV · Extend")
                    : Translation.tr("Browser TV · %1").arg(CastState.castUrl || "LAN")
            if (CastState.activeBackend === "miracast")
                return Translation.tr("Miracast TV")
            if (CastState.activeBackend === "vnc")
                return Translation.tr("VNC · %1").arg(CastState.castUrl || "5900")
        }
        if (CastState.selectedTarget) {
            const name = Plan.displayTitle(CastState.selectedTarget)
            const res = Plan.displayResolution(CastState.selectedTarget)
            return res.length > 0 ? `${name} · ${res}` : name
        }
        return Translation.tr("No destination")
    }

    readonly property string statusBadgeText: {
        if (CastState.casting) {
            const enc = CastState.activeEncoder === "vaapi" ? "VA-API"
                : (CastState.activeBackend === "miracast" ? "P2P"
                : (CastState.activeBackend === "vnc" ? "VNC" : "LAN"))
            return Translation.tr("LIVE · %1").arg(enc)
        }
        return Translation.tr("Idle · %1").arg(CastState.compositorLabel())
    }

    spacing: Math.round(8 * header.d)

    // Row 1: Title + live state pill + 4 essential controls
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * header.d)

        MaterialSymbol {
            text: CastState.casting ? "cast_connected" : "cast"
            iconSize: CastStyle.typeTitle
            color: CastState.casting ? CastStyle.success : CastStyle.accent
        }

        StyledText {
            text: Translation.tr("iNiR Cast")
            color: CastStyle.textStrong
            font.family: CastStyle.fontTitle
            font.pixelSize: CastStyle.typeTitle
            font.weight: CastStyle.weight(Font.DemiBold)
        }

        Rectangle {
            implicitWidth: badgeRow.implicitWidth + Math.round(14 * header.d)
            implicitHeight: Math.round(22 * header.d)
            radius: CastStyle.pillRadius(height)
            color: CastState.casting ? CastStyle.tintFill(CastStyle.success) : CastStyle.fill
            border.width: 1
            border.color: CastState.casting ? CastStyle.tintBorder(CastStyle.success) : (CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border)

            RowLayout {
                id: badgeRow
                anchors.centerIn: parent
                spacing: Math.round(5 * header.d)

                Rectangle {
                    width: Math.round(6 * header.d)
                    height: width
                    radius: CastStyle.pillRadius(width)
                    color: CastState.casting ? CastStyle.success : CastStyle.muted
                }

                StyledText {
                    text: header.statusBadgeText
                    color: CastState.casting ? CastStyle.success : CastStyle.subtext
                    font.family: CastStyle.fontMain
                    font.pixelSize: CastStyle.typeFootnote
                    font.weight: CastStyle.weight(CastState.casting ? Font.DemiBold : Font.Medium)
                }
            }
        }

        Item { Layout.fillWidth: true }

        CastButton {
            glyph: CastState.windowed ? "layers" : "open_in_new"
            accessibleLabel: Translation.tr("Toggle window mode")
            activeChoice: CastState.windowed
            onClicked: CastState.toggleWindowed()
        }

        CastButton {
            visible: !CastState.windowed
            glyph: "keep"
            accessibleLabel: Translation.tr("Pin panel")
            activeChoice: CastState.pinned
            onClicked: CastState.togglePinned()
        }

        CastButton {
            glyph: "tune"
            accessibleLabel: Translation.tr("Cast settings")
            activeChoice: CastState.settingsOpen
            onClicked: CastState.toggleSheet("settings")
        }

        CastButton {
            glyph: "close"
            accessibleLabel: Translation.tr("Close")
            onClicked: CastState.hide()
        }
    }

    // Row 2: Thin live routing diagram ([Source] --> [Destination] + LAN IP)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.round(32 * header.d)
        radius: CastStyle.radiusRow
        color: CastStyle.fill
        border.width: 1
        border.color: CastState.casting ? CastStyle.tintBorder(CastStyle.success) : (CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(10 * header.d)
            anchors.rightMargin: Math.round(10 * header.d)
            spacing: Math.round(8 * header.d)

            MaterialSymbol {
                text: "laptop_mac"
                iconSize: CastStyle.typeLabel
                color: CastStyle.accent
            }

            StyledText {
                elide: Text.ElideRight
                text: header.sourceLabel
                color: CastStyle.textStrong
                font.family: CastStyle.fontNumbers
                font.pixelSize: CastStyle.typeFootnote
                font.weight: CastStyle.weight(Font.Medium)
            }

            MaterialSymbol {
                text: "arrow_right_alt"
                iconSize: CastStyle.typeLabel
                color: (CastState.casting || CastState.selectedTarget) ? CastStyle.accent : CastStyle.muted
            }

            MaterialSymbol {
                text: CastState.casting ? "cast_connected" : (CastState.selectedTarget ? "connected_tv" : "tv")
                iconSize: CastStyle.typeLabel
                color: CastState.casting ? CastStyle.success : (CastState.selectedTarget ? CastStyle.accent : CastStyle.muted)
            }

            StyledText {
                Layout.fillWidth: true
                Layout.minimumWidth: Math.round(90 * header.d)
                elide: Text.ElideRight
                text: header.destinationLabel
                color: CastState.casting ? CastStyle.success : (CastState.selectedTarget ? CastStyle.textStrong : CastStyle.subtext)
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
                font.weight: CastStyle.weight((CastState.casting || CastState.selectedTarget) ? Font.DemiBold : Font.Normal)
            }

            StyledText {
                visible: CastState.lanIp.length > 0
                text: CastState.lanIp
                color: CastStyle.muted
                font.family: CastStyle.fontNumbers
                font.pixelSize: CastStyle.typeFootnote
            }
        }
    }
}
