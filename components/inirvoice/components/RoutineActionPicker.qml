pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// Visual 5-category "+ Add Action" picker for RoutineEditor:
// iNiR Shell | Installed Apps (+ Detected PC Defaults) | Web/Video/BG Audio | Voice/Timer/Wait | Custom Shell.
VoicePlate {
    id: root

    property string draftName: ""
    property string pickerTab: "inir"     // inir | apps | web | extras | shell
    property string inirSubCat: "focus"   // focus | shell | media | tools
    property string webMode: "url"        // url | media_audio | media_video
    property string appQuery: ""
    signal actionAdded(var actionObj)

    readonly property var filteredApps: {
        const all = VoiceState.installedApps || []
        const q = root.appQuery.trim().toLowerCase()
        if (!q) return all.slice(0, 40)
        return all.filter(a =>
            String(a.name || "").toLowerCase().indexOf(q) >= 0 ||
            String(a.exec || "").toLowerCase().indexOf(q) >= 0 ||
            String(a.category || "").toLowerCase().indexOf(q) >= 0
        ).slice(0, 40)
    }

    readonly property var filteredShellActions: {
        return (VoiceState.availableShellActions || []).filter(a => a.cat === root.inirSubCat)
    }

    implicitHeight: pickerCol.implicitHeight + 22
    radius: VoiceStyle.radiusCard
    color: VoiceStyle.fill

    ColumnLayout {
        id: pickerCol
        anchors.fill: parent
        anchors.margins: 11
        spacing: 9

        RowLayout {
            Layout.fillWidth: true
            spacing: 7
            Rectangle {
                implicitWidth: 20; implicitHeight: 20
                radius: VoiceStyle.pillRadius(height)
                color: VoiceStyle.tintFill(VoiceStyle.accent)
                Text { anchors.centerIn: parent; text: "3"; color: VoiceStyle.accent; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeMicro; font.weight: Font.Bold }
            }
            StyledText {
                text: VoiceStyle.say(VoiceState.tr("routines.addActionTitle"))
                color: VoiceStyle.text
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: VoiceStyle.typeMeta
                font.weight: VoiceStyle.weight(Font.Bold)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5
            Repeater {
                model: [
                    { id: "inir",   icon: "tune",          key: "routines.cat.inir" },
                    { id: "apps",   icon: "apps",          key: "routines.cat.apps" },
                    { id: "web",    icon: "smart_display", key: "routines.cat.web" },
                    { id: "extras", icon: "auto_awesome",  key: "routines.cat.extras" },
                    { id: "shell",  icon: "terminal",      key: "routines.cat.shell" }
                ]
                delegate: VoiceButton {
                    id: catTab
                    required property var modelData
                    Layout.fillWidth: true
                    compact: true
                    glyph: catTab.modelData.icon
                    text: VoiceState.tr(catTab.modelData.key)
                    selected: root.pickerTab === catTab.modelData.id
                    onClicked: {
                        root.pickerTab = catTab.modelData.id
                        if (catTab.modelData.id === "apps" && !VoiceState.appsLoaded) VoiceState.refreshApps()
                    }
                }
            }
        }

        // TAB A: iNiR Shell & System Actions
        ColumnLayout {
            visible: root.pickerTab === "inir"
            Layout.fillWidth: true
            spacing: 8

            Flow {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: [
                        { id: "focus", key: "routines.inir.focus" },
                        { id: "shell", key: "routines.inir.shell" },
                        { id: "media", key: "routines.inir.media" },
                        { id: "tools", key: "routines.inir.tools" }
                    ]
                    delegate: VoiceButton {
                        id: subBtn
                        required property var modelData
                        compact: true
                        text: VoiceState.tr(subBtn.modelData.key)
                        selected: root.inirSubCat === subBtn.modelData.id
                        onClicked: root.inirSubCat = subBtn.modelData.id
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: root.filteredShellActions
                    delegate: VoiceButton {
                        id: shAct
                        required property var modelData
                        compact: true
                        glyph: shAct.modelData.icon
                        text: `${VoiceState.useSpanish ? shAct.modelData.es : shAct.modelData.en} +`
                        onClicked: root.actionAdded({ type: "shell_action", actionId: shAct.modelData.id })
                    }
                }
            }
        }

        // TAB B: Installed Desktop App Picker (+ Detected Defaults Strip)
        ColumnLayout {
            visible: root.pickerTab === "apps"
            Layout.fillWidth: true
            spacing: 7

            Flow {
                visible: (VoiceState.detectedDefaultChips?.length ?? 0) > 0 && root.appQuery.trim().length === 0
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: VoiceState.detectedDefaultChips
                    delegate: VoiceButton {
                        id: defChip
                        required property var modelData
                        compact: true
                        glyph: defChip.modelData.icon
                        text: `${defChip.modelData.name} +`
                        onClicked: root.actionAdded({
                            type: "app",
                            name: defChip.modelData.name,
                            exec: defChip.modelData.exec,
                            desktopId: defChip.modelData.desktopId || "",
                            terminal: Boolean(defChip.modelData.terminal)
                        })
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: VoiceStyle.radiusButton
                    color: VoiceStyle.formPlate
                    border.width: 1
                    border.color: appSearchInput.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        spacing: 6
                        MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "search"; iconSize: 15; color: VoiceStyle.muted }
                        TextInput {
                            id: appSearchInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            color: VoiceStyle.text
                            font.pixelSize: VoiceStyle.typeCaption
                            clip: true
                            text: root.appQuery
                            onTextChanged: root.appQuery = text
                            Text {
                                visible: !appSearchInput.text
                                anchors.verticalCenter: parent.verticalCenter
                                text: VoiceState.tr("routines.searchApps")
                                color: VoiceStyle.muted
                                font.pixelSize: VoiceStyle.typeCaption
                            }
                        }
                    }
                }
                VoiceIconButton {
                    materialIcon: "refresh"
                    onClicked: VoiceState.refreshApps()
                }
            }

            ListView {
                Layout.fillWidth: true
                implicitHeight: 156
                clip: true
                spacing: 4
                model: root.filteredApps
                delegate: MouseArea {
                    id: appItem
                    required property var modelData
                    width: ListView.view.width
                    height: 30
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.actionAdded({
                        type: "app",
                        name: appItem.modelData.name,
                        exec: appItem.modelData.exec,
                        desktopId: appItem.modelData.desktopId || "",
                        terminal: Boolean(appItem.modelData.terminal)
                    })
                    Rectangle {
                        anchors.fill: parent
                        radius: VoiceStyle.radiusButton
                        color: appItem.containsMouse ? VoiceStyle.tintFill(VoiceStyle.accent) : VoiceStyle.formPlate
                        border.width: VoiceStyle.isIris && !appItem.containsMouse ? 0 : 1
                        border.color: appItem.containsMouse ? VoiceStyle.accent : VoiceStyle.plateEdge
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        spacing: 8
                        MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "apps"; iconSize: 14; color: VoiceStyle.accent }
                        Text {
                            Layout.fillWidth: true
                            text: appItem.modelData.name
                            textFormat: Text.PlainText
                            color: VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeCaption
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            renderType: Text.NativeRendering
                        }
                        Text {
                            text: appItem.modelData.category || ""
                            textFormat: Text.PlainText
                            color: VoiceStyle.muted
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeMicro
                            renderType: Text.NativeRendering
                        }
                        Text { text: "+ " + VoiceState.tr("action.add"); color: VoiceStyle.accent; font.pixelSize: VoiceStyle.typeCaption; font.weight: Font.Bold }
                    }
                }
            }
        }

        // TAB C: Web, Video & Background Audio
        ColumnLayout {
            visible: root.pickerTab === "web"
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { id: "url",         icon: "public",        key: "routines.webMode.browser" },
                        { id: "media_audio", icon: "headphones",    key: "routines.webMode.bgAudio" },
                        { id: "media_video", icon: "smart_display", key: "routines.webMode.video" }
                    ]
                    delegate: VoiceButton {
                        id: wmBtn
                        required property var modelData
                        Layout.fillWidth: true
                        compact: true
                        glyph: wmBtn.modelData.icon
                        text: VoiceState.tr(wmBtn.modelData.key)
                        selected: root.webMode === wmBtn.modelData.id
                        onClicked: root.webMode = wmBtn.modelData.id
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    Layout.preferredWidth: 120; implicitHeight: 30; radius: VoiceStyle.radiusButton
                    color: VoiceStyle.formPlate; border.width: 1; border.color: webTitleIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                    TextInput {
                        id: webTitleIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                        Text { visible: !webTitleIn.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.webTitlePh"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                    color: VoiceStyle.formPlate; border.width: 1; border.color: webUrlIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                    TextInput {
                        id: webUrlIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption; clip: true
                        Text { visible: !webUrlIn.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.webUrlPh"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                    }
                }
                VoiceButton {
                    compact: true
                    emphasized: true
                    text: "+ " + VoiceState.tr("action.add")
                    onClicked: {
                        const u = webUrlIn.text.trim()
                        if (!u) return
                        root.actionAdded({ type: root.webMode, title: webTitleIn.text.trim() || u, url: u })
                        webTitleIn.text = ""
                        webUrlIn.text = ""
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: VoiceState.webPresets
                    delegate: VoiceButton {
                        id: wpBtn
                        required property var modelData
                        compact: true
                        glyph: wpBtn.modelData.icon
                        text: wpBtn.modelData.title
                        onClicked: root.actionAdded({ type: root.webMode, title: wpBtn.modelData.title, url: wpBtn.modelData.url })
                    }
                }
            }
        }

        // TAB D: Extras (TTS, Notification, Timer, Wait)
        ColumnLayout {
            visible: root.pickerTab === "extras"
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                    color: VoiceStyle.formPlate; border.width: 1; border.color: speakActIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                    TextInput {
                        id: speakActIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                        Text { visible: !speakActIn.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.speakPh"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                    }
                }
                VoiceButton {
                    compact: true; emphasized: true; text: "+ TTS"
                    onClicked: {
                        if (!speakActIn.text.trim()) return
                        root.actionAdded({ type: "speak", text: speakActIn.text.trim() })
                        speakActIn.text = ""
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                    color: VoiceStyle.formPlate; border.width: 1; border.color: notifActIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                    TextInput {
                        id: notifActIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text; font.pixelSize: VoiceStyle.typeCaption; clip: true
                        Text { visible: !notifActIn.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("routines.notifyPh"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                    }
                }
                VoiceButton {
                    compact: true; selected: true; text: "+ " + VoiceState.tr("routines.notifyBtn")
                    onClicked: {
                        if (!notifActIn.text.trim()) return
                        root.actionAdded({ type: "notify", title: root.draftName.trim() || "iNiRVoice", text: notifActIn.text.trim() })
                        notifActIn.text = ""
                    }
                }
            }

            Flow {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: [5, 15, 25, 45, 60]
                    delegate: VoiceButton {
                        id: tmChip
                        required property int modelData
                        compact: true
                        text: `+ ${tmChip.modelData}m Timer`
                        onClicked: root.actionAdded({ type: "timer", minutes: tmChip.modelData })
                    }
                }
                Repeater {
                    model: [1, 2, 3, 5]
                    delegate: VoiceButton {
                        id: wtChip
                        required property int modelData
                        compact: true
                        text: `+ Wait ${wtChip.modelData}s`
                        onClicked: root.actionAdded({ type: "wait", seconds: wtChip.modelData })
                    }
                }
            }
        }

        // TAB E: Custom Shell Command
        RowLayout {
            visible: root.pickerTab === "shell"
            Layout.fillWidth: true; spacing: 6
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 30; radius: VoiceStyle.radiusButton
                color: VoiceStyle.formPlate; border.width: 1; border.color: rawShIn.activeFocus ? VoiceStyle.accent : VoiceStyle.plateEdge
                TextInput {
                    id: rawShIn; anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter; color: VoiceStyle.text; font.family: VoiceStyle.fontMono; font.pixelSize: VoiceStyle.typeCaption; clip: true
                    Text { visible: !rawShIn.text; anchors.verticalCenter: parent.verticalCenter; text: VoiceState.tr("commands.shellPlaceholder"); color: VoiceStyle.muted; font.pixelSize: VoiceStyle.typeCaption }
                }
            }
            VoiceButton {
                compact: true; emphasized: true; text: "+ " + VoiceState.tr("action.add")
                onClicked: {
                    if (!rawShIn.text.trim()) return
                    root.actionAdded({ type: "shell", command: rawShIn.text.trim() })
                    rawShIn.text = ""
                }
            }
        }
    }
}
