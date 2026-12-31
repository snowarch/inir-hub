pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// Custom Voice Routine card for CommandsView: icon badge, trigger phrase & aliases,
// elastic VoiceSwitch, Run/Edit/2-click Safe Delete controls, and visual action flow.
VoicePlate {
    id: rtnCard

    property var routineData: ({})
    property int routineIndex: 0
    property bool confirmDel: false
    signal editRequested()

    readonly property var norm: VoiceState.normalizeRoutine(rtnCard.routineData, rtnCard.routineIndex)

    implicitHeight: rtnCol.implicitHeight + 20
    radius: VoiceStyle.radiusCard
    color: VoiceStyle.fill
    opacity: rtnCard.norm.enabled ? 1.0 : 0.60

    Timer {
        id: rtnDelTimer
        interval: 3000
        repeat: false
        onTriggered: rtnCard.confirmDel = false
    }

    ColumnLayout {
        id: rtnCol
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                implicitWidth: 32; implicitHeight: 32
                radius: VoiceStyle.radiusButton
                color: VoiceStyle.tintFill(VoiceStyle.accent)
                border.width: VoiceStyle.isIris ? 0 : 1
                border.color: Qt.alpha(VoiceStyle.accent, 0.35)
                MaterialSymbol { visible: !VoiceStyle.isAnsi; anchors.centerIn: parent; text: rtnCard.norm.icon; iconSize: 17; color: VoiceStyle.accent }
                Text { visible: VoiceStyle.isAnsi; anchors.centerIn: parent; text: ">"; color: VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMeta; font.weight: Font.Bold }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    StyledText {
                        Layout.fillWidth: true
                        text: VoiceStyle.say(rtnCard.norm.name || rtnCard.norm.phrase)
                        color: VoiceStyle.text
                        font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                        font.pixelSize: VoiceStyle.typeLabel
                        font.weight: VoiceStyle.weight(Font.Bold)
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        implicitWidth: stepCntLbl.implicitWidth + 10
                        implicitHeight: 18
                        radius: VoiceStyle.pillRadius(height)
                        color: VoiceStyle.formPlate
                        border.width: VoiceStyle.isIris ? 0 : 1
                        border.color: VoiceStyle.plateEdge
                        Text {
                            id: stepCntLbl
                            anchors.centerIn: parent
                            text: VoiceState.tr("routines.stepCount", { n: rtnCard.norm.actions.length })
                            textFormat: Text.PlainText
                            color: VoiceStyle.muted
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeMicro
                            renderType: Text.NativeRendering
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: `"${rtnCard.norm.phrase}"${rtnCard.norm.aliases ? "  ·  " + rtnCard.norm.aliases : ""}`
                    textFormat: Text.PlainText
                    color: VoiceStyle.accent
                    font.family: VoiceStyle.fontMono
                    font.pixelSize: VoiceStyle.typeCaption
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
            }

            VoiceSwitch {
                checked: rtnCard.norm.enabled
                label: rtnCard.norm.name || rtnCard.norm.phrase
                onToggled: VoiceState.toggleRoutineEnabled(rtnCard.routineIndex)
            }

            VoiceIconButton {
                materialIcon: "play_arrow"
                selected: true
                onClicked: VoiceState.runRoutineById(rtnCard.norm.id)
            }

            VoiceIconButton {
                materialIcon: "edit"
                onClicked: rtnCard.editRequested()
            }

            VoiceButton {
                visible: rtnCard.confirmDel
                compact: true
                emphasized: true
                destructive: true
                text: VoiceState.tr("memos.confirmDelete")
                onClicked: {
                    rtnDelTimer.stop()
                    VoiceState.removeCustomCommand(rtnCard.routineIndex)
                }
            }

            VoiceIconButton {
                visible: !rtnCard.confirmDel
                materialIcon: "delete"
                onClicked: {
                    rtnCard.confirmDel = true
                    rtnDelTimer.restart()
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 5
            Repeater {
                model: rtnCard.norm.actions
                delegate: Row {
                    id: actStepWrap
                    required property var modelData
                    required property int index
                    spacing: 4

                    Rectangle {
                        implicitWidth: actPillRow.implicitWidth + 12
                        implicitHeight: 22
                        radius: VoiceStyle.pillRadius(height)
                        color: VoiceStyle.formPlate
                        border.width: VoiceStyle.isIris ? 0 : 1
                        border.color: VoiceStyle.plateEdge
                        RowLayout {
                            id: actPillRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                visible: !VoiceStyle.isAnsi
                                text: VoiceState.actionIcon(actStepWrap.modelData)
                                iconSize: 12
                                color: VoiceStyle.accent
                            }
                            Text {
                                text: VoiceState.actionSummary(actStepWrap.modelData)
                                textFormat: Text.PlainText
                                color: VoiceStyle.subtext
                                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                                font.pixelSize: VoiceStyle.typeMicro
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    Text {
                        visible: actStepWrap.index < rtnCard.norm.actions.length - 1
                        anchors.verticalCenter: parent.verticalCenter
                        text: "›"
                        color: VoiceStyle.muted
                        font.pixelSize: VoiceStyle.typeCaption
                    }
                }
            }
        }
    }
}
