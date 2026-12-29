pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

// Active Stage 2: Browser / QR LAN Smart TV cast with Mirror | Extend segmented switch,
// clean monospace VKMS command chip, balanced QR + URL + primary CTA, and preset strip.
ColumnLayout {
    id: stage

    readonly property real d: CastStyle.density
    readonly property var caps: CastState.capabilities
    readonly property bool browserLive: CastState.casting && CastState.activeBackend === "browser"
    readonly property bool extendReady: Boolean(stage.caps.wirelessExtend?.ready)
    readonly property string displayUrl: CastState.castUrl.length > 0
        ? CastState.castUrl
        : (CastState.lanIp.length > 0 ? `http://${CastState.lanIp}:${CastState.lanPort}` : Translation.tr("No LAN connection detected"))

    spacing: Math.round(10 * stage.d)

    // Stage header + segmented Mirror | Extend wirelessly switch
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * stage.d)

        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("Browser / QR Cast")
            color: CastStyle.textStrong
            font.family: CastStyle.fontTitle
            font.pixelSize: CastStyle.typeLabel
            font.weight: CastStyle.weight(Font.DemiBold)
        }

        // Segmented switch container
        Rectangle {
            implicitWidth: segRow.implicitWidth + Math.round(6 * stage.d)
            implicitHeight: Math.round(32 * stage.d)
            radius: CastStyle.radiusRow
            color: CastStyle.surface
            border.width: 1
            border.color: CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border

            RowLayout {
                id: segRow
                anchors.centerIn: parent
                spacing: Math.round(4 * stage.d)

                CastButton {
                    implicitHeight: Math.round(26 * stage.d)
                    text: Translation.tr("Mirror")
                    activeChoice: !CastState.wirelessExtend
                    enabledBtn: !CastState.transitioning
                    onClicked: {
                        CastState.wirelessExtend = false
                        if (stage.browserLive)
                            CastState.startCast("browser")
                    }
                }

                CastButton {
                    implicitHeight: Math.round(26 * stage.d)
                    text: Translation.tr("Extend wirelessly")
                    activeChoice: CastState.wirelessExtend
                    enabledBtn: !CastState.transitioning
                    onClicked: {
                        CastState.wirelessExtend = true
                        if (stage.browserLive && stage.extendReady)
                            CastState.startCast("browser")
                    }
                }
            }
        }
    }

    // Clean virtual monitor notice with monospace command chip (no literal backticks)
    Rectangle {
        Layout.fillWidth: true
        visible: CastState.wirelessExtend && !stage.extendReady
        implicitHeight: vkmsCol.implicitHeight + Math.round(16 * stage.d)
        radius: CastStyle.radiusRow
        color: CastStyle.surface
        border.width: 1
        border.color: CastStyle.border

        ColumnLayout {
            id: vkmsCol
            x: Math.round(10 * stage.d)
            y: Math.round(8 * stage.d)
            width: parent.width - Math.round(20 * stage.d)
            spacing: Math.round(6 * stage.d)

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("No virtual output detected on %1. Enable a kernel virtual monitor with the command below, then refresh:").arg(CastState.compositorLabel())
                color: CastStyle.subtext
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * stage.d)

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * stage.d)
                    radius: CastStyle.radiusChip
                    color: CastStyle.fillQuiet
                    border.width: 1
                    border.color: CastStyle.border

                    StyledText {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * stage.d)
                        anchors.rightMargin: Math.round(10 * stage.d)
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: CastState.vkmsCommandText
                        color: CastStyle.textStrong
                        font.family: CastStyle.fontNumbers
                        font.pixelSize: CastStyle.typeFootnote
                    }
                }

                CastButton {
                    implicitHeight: Math.round(30 * stage.d)
                    glyph: CastState.vkmsCopied ? "check" : "content_copy"
                    text: CastState.vkmsCopied ? Translation.tr("Copied") : Translation.tr("Copy")
                    activeChoice: CastState.vkmsCopied
                    onClicked: CastState.copyVkmsCommand()
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: CastState.wirelessExtend && stage.extendReady
        wrapMode: Text.WordWrap
        text: stage.caps.wirelessExtend.strategy === "existingVirtual"
            ? Translation.tr("Extending onto virtual output %1.").arg(stage.caps.wirelessExtend.outputName)
            : Translation.tr("Will create virtual display %1 on %2 and remove it when stopped.").arg(stage.caps.wirelessExtend.outputName).arg(CastState.compositorLabel())
        color: CastStyle.success
        font.family: CastStyle.fontMain
        font.pixelSize: CastStyle.typeFootnote
    }

    // Balanced main area: QR card on left + URL & large primary button on right
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(14 * stage.d)

        Rectangle {
            id: qrFrame
            readonly property bool hasQr: stage.browserLive && CastState.qrPath.length > 0
            Layout.alignment: Qt.AlignTop
            width: Math.round(136 * stage.d)
            height: width
            radius: CastStyle.radiusTile
            color: hasQr ? "#FFFFFF" : CastStyle.surface // literal: QR scanner requires high-contrast white backdrop
            border.width: 1
            border.color: (qrFrame.hasQr && CastStyle.isAnsi) ? CastStyle.accent : CastStyle.border

            Image {
                anchors.centerIn: parent
                visible: parent.hasQr
                width: parent.width - Math.round(14 * stage.d)
                height: width
                fillMode: Image.PreserveAspectFit
                cache: false
                source: parent.hasQr ? `file://${CastState.qrPath}?v=${CastState.qrStamp}` : ""
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - Math.round(16 * stage.d)
                visible: !parent.hasQr
                spacing: Math.round(6 * stage.d)

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: stage.caps.browser.qrAvailable ? "qr_code_2" : "link"
                    iconSize: Math.round(CastStyle.typeTitle * 1.5)
                    color: CastStyle.subtext
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: stage.browserLive
                        ? Translation.tr("Install qrencode for QR")
                        : Translation.tr("Start cast for QR")
                    color: CastStyle.subtext
                    font.family: CastStyle.fontMain
                    font.pixelSize: CastStyle.typeFootnote
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: Math.round(200 * stage.d)
            spacing: Math.round(8 * stage.d)

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("Trusted Wi-Fi only. Anyone with this link can watch until you stop. HTTP is not encrypted.")
                color: CastStyle.textSecondary
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * stage.d)

                Rectangle {
                    Layout.fillWidth: true
                    Layout.minimumWidth: Math.round(140 * stage.d)
                    implicitHeight: Math.round(34 * stage.d)
                    radius: CastStyle.radiusRow
                    color: CastStyle.surface
                    border.width: 1
                    border.color: stage.browserLive ? CastStyle.accent : CastStyle.border

                    StyledText {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(10 * stage.d)
                        anchors.rightMargin: Math.round(10 * stage.d)
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        text: stage.displayUrl
                        color: CastStyle.textStrong
                        font.family: CastStyle.fontNumbers
                        font.pixelSize: CastStyle.typeMeta
                    }
                }

                CastButton {
                    glyph: CastState.urlCopied ? "check" : "content_copy"
                    accessibleLabel: Translation.tr("Copy URL")
                    activeChoice: CastState.urlCopied
                    enabledBtn: stage.browserLive && CastState.castUrl.length > 0
                    onClicked: CastState.copyUrl()
                }
            }

            CastButton {
                Layout.fillWidth: true
                implicitHeight: Math.round(38 * stage.d)
                glyph: stage.browserLive ? "stop_circle" : "play_arrow"
                text: stage.browserLive ? Translation.tr("Stop TV Cast") : Translation.tr("Start TV Cast")
                primary: !stage.browserLive
                dangerTone: stage.browserLive
                enabledBtn: !CastState.transitioning && stage.caps.browser.available && (!CastState.wirelessExtend || stage.extendReady)
                onClicked: CastState.toggleCast("browser")
            }

            // Ephemeral 6-digit PIN chip for any Smart TV browser without 1-click push
            Rectangle {
                Layout.fillWidth: true
                visible: stage.browserLive && CastState.castPin.length > 0
                implicitHeight: Math.round(30 * stage.d)
                radius: CastStyle.radiusRow
                color: CastStyle.surface
                border.width: 1
                border.color: CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * stage.d)
                    anchors.rightMargin: Math.round(10 * stage.d)
                    spacing: Math.round(8 * stage.d)

                    StyledText {
                        text: Translation.tr("Session PIN:")
                        color: CastStyle.subtext
                        font.family: CastStyle.fontMain
                        font.pixelSize: CastStyle.typeFootnote
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: CastState.castPin
                        color: CastStyle.textStrong
                        font.family: CastStyle.fontNumbers
                        font.pixelSize: CastStyle.typeMeta
                        font.weight: CastStyle.weight(Font.DemiBold)
                    }

                    StyledText {
                        text: CastState.lanIp.length > 0 ? `http://${CastState.lanIp}:${CastState.lanPort}` : ""
                        color: CastStyle.muted
                        font.family: CastStyle.fontNumbers
                        font.pixelSize: CastStyle.typeFootnote
                    }
                }
            }

            // One-click Smart TV push buttons (paired or discovered webOS / Tizen / DLNA / Cast)
            Flow {
                Layout.fillWidth: true
                visible: CastState.pushableTvs.length > 0
                spacing: Math.round(6 * stage.d)

                Repeater {
                    model: CastState.pushableTvs

                    CastButton {
                        required property var modelData
                        implicitHeight: Math.round(32 * stage.d)
                        glyph: CastState.openingOnTv ? "sync" : "tv"
                        text: stage.browserLive
                            ? Translation.tr("Open on %1").arg(String(modelData.name || modelData.ip))
                            : Translation.tr("Cast to %1").arg(String(modelData.name || modelData.ip))
                        enabledBtn: !CastState.transitioning && !CastState.openingOnTv && stage.caps.browser.available && (!CastState.wirelessExtend || stage.extendReady)
                        onClicked: CastState.castToTv(modelData)
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: CastState.tvStatus.length > 0 || CastState.tvError.length > 0
                wrapMode: Text.WordWrap
                text: CastState.tvError.length > 0 ? CastState.tvError : CastState.tvStatus
                color: CastState.tvError.length > 0 ? CastStyle.danger : CastStyle.success
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: !stage.caps.browser.available
                    ? Translation.tr("Missing capture tool: install wf-recorder (recommended) or grim.")
                    : stage.browserLive
                        ? Translation.tr("Streaming live · %1 viewer(s) connected").arg(CastState.connectedClients)
                        : (stage.caps.browser.hardwareAccelerated
                            ? Translation.tr("Hardware VA-API ready for low CPU power usage")
                            : Translation.tr("Software MJPEG ready"))
                color: !stage.caps.browser.available ? CastStyle.danger : CastStyle.subtext
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }
        }
    }

    // Quality & FPS preset strip
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * stage.d)

        Repeater {
            model: [
                { id: "eco", label: Translation.tr("15 FPS") },
                { id: "balanced", label: Translation.tr("720p · 30") },
                { id: "sharp", label: Translation.tr("1080p · 30") },
                { id: "native", label: Translation.tr("Native") }
            ]

            CastButton {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.label
                activeChoice: CastState.qualityPreset === modelData.id
                onClicked: {
                    CastState.qualityPreset = modelData.id
                    if (stage.browserLive)
                        CastState.startCast("browser")
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: CastState.castError.length > 0
        wrapMode: Text.WordWrap
        text: Translation.tr("Stream error: %1").arg(CastState.castError)
        color: CastStyle.danger
        font.family: CastStyle.fontMain
        font.pixelSize: CastStyle.typeFootnote
    }
}
