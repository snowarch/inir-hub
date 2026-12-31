pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// Offline Whisper Model Manager tab for SettingsView:
// 1-click local runtime install banner + Q5/Full GGML model cards with live MB/speed bar,
// cancel button, active model switcher, and delete action.
ColumnLayout {
    id: root
    spacing: Math.round(10 * VoiceStyle.density)

    readonly property int installedCount: (VoiceState.probeInfo.localModels || []).length
    readonly property real installedMb: {
        const list = VoiceState.probeInfo.localModels || []
        let sum = 0
        for (let i = 0; i < list.length; i++) sum += Number(list[i].sizeMb || 0)
        return sum
    }

    function fmtSpeed(kbs: int): string {
        if (kbs <= 0) return ""
        if (kbs >= 1024) return `${(kbs / 1024).toFixed(1)} MB/s`
        return `${kbs} KB/s`
    }

    VoicePlate {
        visible: !Boolean(VoiceState.probeInfo.localEngineInstalled) || (VoiceState.probeInfo.ttsEngines || []).length === 0
        Layout.fillWidth: true
        implicitHeight: rtRow.implicitHeight + 18
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.tintFill(VoiceStyle.accent)
        lit: true

        RowLayout {
            id: rtRow
            anchors.fill: parent
            anchors.margins: 9
            spacing: 8
            MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "bolt"; iconSize: 18; color: VoiceStyle.accent }
            StyledText {
                Layout.fillWidth: true
                text: VoiceStyle.say(VoiceState.tr("settings.localEngineHint"))
                color: VoiceStyle.text
                font.pixelSize: VoiceStyle.typeCaption
                font.weight: VoiceStyle.weight(Font.DemiBold)
                wrapMode: Text.WordWrap
            }
            VoiceButton {
                compact: true
                emphasized: true
                enabled: !VoiceState.isDownloading
                text: VoiceState.isDownloading && !VoiceState.downloadingModelId ? "..." : VoiceState.tr("action.install")
                onClicked: VoiceState.installLocalRuntime()
            }
        }
    }

    VoicePlate {
        Layout.fillWidth: true
        implicitHeight: modelsCol.implicitHeight + Math.round(22 * VoiceStyle.density)
        radius: VoiceStyle.radiusCard
        color: VoiceStyle.fill

        ColumnLayout {
            id: modelsCol
            anchors.fill: parent
            anchors.margins: Math.round(11 * VoiceStyle.density)
            spacing: Math.round(8 * VoiceStyle.density)

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "download"; iconSize: Math.round(16 * VoiceStyle.density); color: VoiceStyle.accent }
                StyledText {
                    Layout.fillWidth: true
                    text: VoiceStyle.say(VoiceState.tr("settings.localModels"))
                    color: VoiceStyle.text
                    font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                    font.pixelSize: VoiceStyle.typeMeta
                    font.weight: VoiceStyle.weight(Font.Bold)
                }
                Rectangle {
                    implicitWidth: sumBadge.implicitWidth + 10
                    implicitHeight: 19
                    radius: VoiceStyle.pillRadius(height)
                    color: VoiceStyle.formPlate
                    border.width: VoiceStyle.isIris ? 0 : 1
                    border.color: VoiceStyle.plateEdge
                    Text {
                        id: sumBadge
                        anchors.centerIn: parent
                        text: VoiceStyle.say(root.installedCount > 0
                            ? `${VoiceState.effectiveLocalModel || "—"} · ${Math.round(root.installedMb)} MB`
                            : VoiceState.tr("settings.noModels"))
                        textFormat: Text.PlainText
                        color: VoiceStyle.accent
                        font.family: VoiceStyle.fontMono
                        font.pixelSize: VoiceStyle.typeMicro
                        font.weight: Font.Bold
                        renderType: Text.NativeRendering
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: VoiceStyle.say(VoiceState.tr("settings.modelsHint"))
                color: VoiceStyle.muted
                font.pixelSize: VoiceStyle.typeCaption
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: VoiceState.probeInfo.modelCatalog || []
                delegate: VoicePlate {
                    id: modelCard
                    required property var modelData
                    readonly property bool isDl: VoiceState.downloadingModelId === modelData.id
                    readonly property bool isActive: Boolean(modelData.installed) && VoiceState.effectiveLocalModel === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: mCol.implicitHeight + 16
                    radius: VoiceStyle.radiusTile
                    color: modelCard.isActive ? VoiceStyle.tintFill(VoiceStyle.success)
                        : (modelCard.isDl ? VoiceStyle.tintFill(VoiceStyle.accent) : VoiceStyle.formPlate)
                    lit: modelCard.isActive || modelCard.isDl

                    ColumnLayout {
                        id: mCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    StyledText {
                                        Layout.fillWidth: true
                                        text: VoiceStyle.say(modelCard.modelData.label || modelCard.modelData.id)
                                        color: VoiceStyle.text
                                        font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                        font.pixelSize: VoiceStyle.typeCaption
                                        font.weight: modelCard.isActive || modelCard.modelData.recommended ? VoiceStyle.weight(Font.Bold) : VoiceStyle.weight(Font.Medium)
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        visible: Boolean(modelCard.modelData.badge)
                                        implicitWidth: mbdgLbl.implicitWidth + 8
                                        implicitHeight: 16
                                        radius: VoiceStyle.isAnsi ? 0 : 4
                                        color: modelCard.modelData.recommended ? VoiceStyle.tintFill(VoiceStyle.accent) : VoiceStyle.fill
                                        Text {
                                            id: mbdgLbl
                                            anchors.centerIn: parent
                                            text: VoiceStyle.say(String(modelCard.modelData.badge || ""))
                                            color: modelCard.modelData.recommended ? VoiceStyle.accent : VoiceStyle.muted
                                            font.family: VoiceStyle.fontMono
                                            font.pixelSize: VoiceStyle.typeMicro
                                            font.weight: Font.Bold
                                        }
                                    }
                                    Text {
                                        text: `${modelCard.modelData.sizeMb} MB`
                                        color: VoiceStyle.muted
                                        font.family: VoiceStyle.fontMono
                                        font.pixelSize: VoiceStyle.typeMicro
                                    }
                                }

                                Text {
                                    visible: modelCard.isDl
                                    Layout.fillWidth: true
                                    text: {
                                        if (VoiceState.downloadStage === "connecting" && VoiceState.downloadMb <= 0)
                                            return VoiceStyle.say(VoiceState.tr("settings.connecting"))
                                        const spd = root.fmtSpeed(VoiceState.downloadSpeedKbs)
                                        const tot = VoiceState.downloadTotalMb > 0 ? VoiceState.downloadTotalMb : modelCard.modelData.sizeMb
                                        return `${VoiceState.downloadMb.toFixed(1)} / ${Number(tot).toFixed(1)} MB${spd ? "  ·  " + spd : ""}  ·  ${VoiceState.downloadPct}%`
                                    }
                                    textFormat: Text.PlainText
                                    color: VoiceStyle.accent
                                    font.family: VoiceStyle.fontMono
                                    font.pixelSize: VoiceStyle.typeMicro
                                    renderType: Text.NativeRendering
                                }
                            }

                            VoiceButton {
                                visible: Boolean(modelCard.modelData.installed)
                                compact: true
                                emphasized: modelCard.isActive
                                enabled: !modelCard.isActive
                                text: modelCard.isActive ? VoiceState.tr("settings.activeModel") : VoiceState.tr("settings.useModel")
                                onClicked: VoiceState.selectLocalModel(modelCard.modelData.id)
                            }

                            VoiceIconButton {
                                visible: Boolean(modelCard.modelData.installed) && !VoiceState.isDownloading
                                materialIcon: "delete"
                                onClicked: VoiceState.deleteModel(modelCard.modelData.id)
                            }

                            VoiceButton {
                                visible: modelCard.isDl
                                compact: true
                                destructive: true
                                text: VoiceState.tr("action.cancel")
                                onClicked: VoiceState.cancelDownload()
                            }

                            VoiceButton {
                                visible: !Boolean(modelCard.modelData.installed) && !modelCard.isDl
                                compact: true
                                emphasized: true
                                enabled: !VoiceState.isDownloading
                                text: VoiceState.tr("action.download")
                                onClicked: VoiceState.downloadModel(modelCard.modelData.id)
                            }
                        }

                        Rectangle {
                            visible: modelCard.isDl
                            Layout.fillWidth: true
                            implicitHeight: 5
                            radius: VoiceStyle.isAnsi ? 0 : 3
                            color: VoiceStyle.fill
                            clip: true

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(8, Math.round(parent.width * Math.min(1.0, Math.max(0.02, VoiceState.downloadPct / 100.0))))
                                radius: parent.radius
                                color: VoiceStyle.accent
                                Behavior on width { enabled: VoiceStyle.motionEnabled; NumberAnimation { duration: 180 } }
                            }
                        }
                    }
                }
            }
        }
    }
}
