pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.arawato.style

Item {
    id: root

    property int _msgRev: 0

    readonly property var availableModels: {
        const run = Ai.runnableModelList ?? []
        if (run.length > 0) return run
        return Ai.modelList ?? []
    }
    readonly property string currentModelName: {
        const m = Ai.models?.[Ai.currentModelId]
        return String(m?.name || Ai.currentModelId || "NO MODEL")
    }
    readonly property var visibleIds: {
        const _r = root._msgRev
        const ids = Array.isArray(Ai.messageIDs) ? Ai.messageIDs : []
        return ids.filter(id => {
            const msg = Ai.messageByID?.[id]
            return (msg?.visibleToUser ?? true) !== false
        })
    }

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

    function cycleModel(delta: int): void {
        const list = root.availableModels
        if (list.length <= 1) return
        const idx = Math.max(0, list.indexOf(Ai.currentModelId))
        const next = list[(idx + delta + list.length) % list.length]
        Ai.setModel(next, false, true)
    }

    function sendPrompt(): void {
        const txt = promptInput.text.trim()
        if (txt.length === 0) return
        Ai.ensureInitialized()
        promptInput.text = ""
        Ai.sendUserMessage(txt)
    }

    Component.onCompleted: Ai.ensureInitialized()

    implicitWidth: 360
    implicitHeight: Math.min(440, col.implicitHeight + 4)

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            MainMenuBtn { label: "◀"; onClicked: root.cycleModel(-1) }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 22
                color: ArawatoStyle.carbon
                border.width: 1
                border.color: Ai.currentModelReady ? ArawatoStyle.crimsonDim : ArawatoStyle.dim
                Text {
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6
                    verticalAlignment: Text.AlignVCenter
                    text: root.currentModelName.toUpperCase()
                    color: Ai.currentModelReady ? ArawatoStyle.bone : ArawatoStyle.mute
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textMicro
                    font.bold: true
                    elide: Text.ElideRight
                }
            }
            MainMenuBtn { label: "▶"; onClicked: root.cycleModel(1) }
            MainMenuBtn { label: "[CLR]"; onClicked: Ai.clearMessages() }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 270
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.dim

            Text {
                visible: root.visibleIds.length === 0
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: Ai.currentModelReady
                    ? Translation.tr("┤ AI TERMINAL READY ├\nType a prompt below and press Enter.")
                    : Translation.tr("┤ NO READY AI MODEL ├\nConfigure an API key or local Ollama/OpenCode model in iNiR.")
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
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
                        const _r = root._msgRev
                        return Ai.messageByID?.[modelData] ?? null
                    }
                    readonly property bool isUser: msg?.role === "user"
                    readonly property string body: String(msg?.content || msg?.rawContent || "").trim()

                    width: msgList.width
                    height: msgCol.implicitHeight + 10
                    color: isUser ? ArawatoStyle.graphiteActive : ArawatoStyle.graphite
                    border.width: 1
                    border.color: msg?.requestFailed ? ArawatoStyle.crimson : (isUser ? ArawatoStyle.crimsonDim : ArawatoStyle.dim)

                    ColumnLayout {
                        id: msgCol
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 5
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                Layout.fillWidth: true
                                text: msgBox.isUser ? "▸ [YOU]" : ("◂ [" + String(msgBox.msg?.model || "AI").toUpperCase() + "]")
                                color: msgBox.isUser ? ArawatoStyle.crimson : ArawatoStyle.ok
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textMicro
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: !msgBox.isUser && msgBox.body.length > 0
                                text: "[CPY]"
                                color: cpyMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textMicro
                                MouseArea {
                                    id: cpyMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.clipboardText = msgBox.body
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: msgBox.body.length > 0
                                ? msgBox.body
                                : (msgBox.msg?.thinking ? Translation.tr("thinking...") : "...")
                            color: ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: promptInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 7
                anchors.rightMargin: 4
                spacing: 5

                Text { text: "[>]"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true }

                TextInput {
                    id: promptInput
                    Layout.fillWidth: true
                    verticalAlignment: TextInput.AlignVCenter
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    selectByMouse: true
                    clip: true
                    Keys.onReturnPressed: root.sendPrompt()
                    Keys.onEnterPressed: root.sendPrompt()
                    Text {
                        visible: promptInput.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("ASK AI...")
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }
                }

                MainMenuBtn {
                    label: Ai._pendingRequest ? "[...]" : "[SEND]"
                    accent: true
                    onClicked: root.sendPrompt()
                }
            }
        }
    }
}
