pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded AI Chat capsule body backed by iNiR's shared Ai service (lazy initialized only when opened).
Item {
    id: root
    property var targetScreen: null

    property int _msgRev: 0

    readonly property var availableModels: {
        const run = Ai.runnableModelList ?? []
        return run.length > 0 ? run : (Ai.modelList ?? [])
    }
    readonly property string currentModelName: {
        const m = Ai.models?.[Ai.currentModelId]
        return String(m?.name || Ai.currentModelId || Translation.tr("No model"))
    }
    readonly property var visibleIds: {
        void root._msgRev
        const ids = Array.isArray(Ai.messageIDs) ? Ai.messageIDs : []
        return ids.filter(id => (Ai.messageByID?.[id]?.visibleToUser ?? true) !== false)
    }

    function cycleModel(delta: int): void {
        const list = root.availableModels
        if (list.length <= 1) return
        const idx = Math.max(0, list.indexOf(Ai.currentModelId))
        Ai.setModel(list[(idx + delta + list.length) % list.length], false, true)
    }

    function sendPrompt(): void {
        const txt = promptInput.text.trim()
        if (txt.length === 0) return
        Ai.ensureInitialized()
        promptInput.text = ""
        Ai.sendUserMessage(txt)
    }

    Component.onCompleted: Ai.ensureInitialized()

    Timer {
        id: syncMsgTimer
        interval: 0
        repeat: false
        onTriggered: {
            root._msgRev++
            scrollEndTimer.restart()
        }
    }

    Connections {
        target: Ai
        function onMessageIDsChanged(): void { syncMsgTimer.restart() }
        function onResponseFinished(): void { syncMsgTimer.restart() }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Model selector & clear bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: prevMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "chevron_left"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorBone }
                MouseArea { id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleModel(-1) }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: Ai.currentModelReady ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.52) : SilkStyle.colorThread

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: root.currentModelName
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: Ai.currentModelReady ? SilkStyle.colorSilk : SilkStyle.colorMute
                }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: nextMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "chevron_right"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorBone }
                MouseArea { id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleModel(1) }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: clrMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "delete_sweep"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorMute }
                MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Ai.clearMessages() }
            }
        }

        // Message stream
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            radius: SilkStyle.radiusRow
            color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.62)
            border.width: 1
            border.color: SilkStyle.colorThread

            Text {
                visible: root.visibleIds.length === 0
                anchors.centerIn: parent
                width: parent.width - 24
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: Ai.currentModelReady
                    ? Translation.tr("Type a prompt below and press Enter.")
                    : Translation.tr("Configure an API key or local Ollama/OpenCode model in iNiR.")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            ListView {
                id: msgList
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: root.visibleIds
                onCountChanged: scrollEndTimer.restart()
                onContentHeightChanged: if (atYEnd || Ai._pendingRequest) scrollEndTimer.restart()

                Timer {
                    id: scrollEndTimer
                    interval: 0
                    onTriggered: msgList.positionViewAtEnd()
                }

                delegate: Rectangle {
                    id: msgBox
                    required property var modelData
                    readonly property var msg: {
                        void root._msgRev
                        return Ai.messageByID?.[msgBox.modelData] ?? null
                    }
                    readonly property bool isUser: msgBox.msg?.role === "user"
                    readonly property string body: String(msgBox.msg?.content || msgBox.msg?.rawContent || "").trim()

                    width: msgList.width
                    height: msgCol.implicitHeight + 12
                    radius: SilkStyle.radiusChip
                    color: msgBox.isUser ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: msgBox.msg?.requestFailed
                        ? SilkStyle.colorCrimson
                        : (msgBox.isUser ? SilkStyle.colorAmber : SilkStyle.colorThread)

                    ColumnLayout {
                        id: msgCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 6
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: msgBox.isUser ? Translation.tr("You") : String(msgBox.msg?.model || "AI")
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                font.weight: Font.DemiBold
                                color: msgBox.isUser ? SilkStyle.colorAmber : SilkStyle.colorMoss
                            }
                            Text {
                                visible: !msgBox.isUser && msgBox.body.length > 0
                                text: "content_copy"
                                font.family: SilkStyle.fontIcon
                                font.pixelSize: SilkStyle.typeFootnote
                                color: cpMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorMute
                                MouseArea {
                                    id: cpMa
                                    anchors.fill: parent
                                    anchors.margins: -3
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.clipboardText = msgBox.body
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: msgBox.body.length > 0
                                ? msgBox.body
                                : (msgBox.msg?.thinking ? Translation.tr("Thinking...") : "...")
                            wrapMode: Text.Wrap
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorSilk
                        }
                    }
                }
            }
        }

        // Prompt input
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: SilkStyle.radiusChip
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: promptInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 6
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: promptInput.text.length === 0
                        text: Translation.tr("Ask AI...")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }

                    TextInput {
                        id: promptInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: SilkStyle.colorSilk
                        selectionColor: SilkStyle.fillActive
                        selectedTextColor: SilkStyle.colorSilk
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        clip: true
                        selectByMouse: true
                        Keys.onReturnPressed: root.sendPrompt()
                        Keys.onEnterPressed: root.sendPrompt()
                    }
                }

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 22
                    radius: SilkStyle.radiusChip
                    color: sendMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillHover
                    border.width: 1
                    border.color: SilkStyle.colorAmber

                    Text {
                        anchors.centerIn: parent
                        text: Ai._pendingRequest ? "hourglass_top" : "send"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorSilk
                    }

                    MouseArea {
                        id: sendMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sendPrompt()
                    }
                }
            }
        }
    }
}
